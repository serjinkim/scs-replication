function audit_anomaly_frozen()
% Recompute the post-2017 frozen OOS R2 for anomaly50/49 from the saved models
% and check it against new_only_oos_r2.csv. Needs outputs/anomaly-extension/
% (finish_anomaly_extension); writes frozen_r2_diagnostics.csv there.
root=fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'outputs','anomaly-extension');
repo='.';
addpath(fullfile(repo,'code'),fullfile(repo,'scs-og-code'));
published=readtable(fullfile(root,'new_only_oos_r2.csv'),'TextType','string');
out=table();
for n=[50,49]
    id=sprintf('anomaly%d',n);
    [dates,r,m]=scs_load_managed(fullfile(root,[id '_frozen_input.csv']),[]);
    [r,train,test]=scs_prepare_oos_returns(dates,r,m,'2017-12-31');
    [rotation,~]=svd(regcov(r(train,:)));
    for basis=["raw","pc"]
        model=load(fullfile(root,'models',id+"_new_oos_"+basis+".mat"),'result');
        testReturns=r(test,:);
        if basis=="pc", testReturns=testReturns*rotation; end
        actual=mean(testReturns)';
        fitted=regcov(testReturns)*model.result.model.l2.optimal.coefficients;
        sse=sum((fitted-actual).^2);
        zeroSse=sum(actual.^2);
        score=1-sse/zeroSse;
        ref=published.new_only_oos_r2(published.dataset==id & published.model==basis);
        assert(isscalar(ref) && abs(score-ref)<1e-10);
        out=[out;table(string(id),basis,sse,zeroSse,sse/zeroSse,score, ...
            sqrt(mean(actual.^2))*1e4,sqrt(mean(fitted.^2))*1e4, ...
            'VariableNames',{'dataset','basis','model_sse','zero_benchmark_sse','error_ratio','oos_r2','actual_rms_daily_bp','fitted_rms_daily_bp'})];
    end
end
writetable(out,fullfile(root,'frozen_r2_diagnostics.csv'));
end
