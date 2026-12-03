function estimate_anomaly_match()
% SCS on the matched anomaly 50/49/1375/1323 inputs (build_anomaly_match).
% Writes outputs/anomaly-fscore/models/ and matched_estimates.csv
base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
repo='.';
addpath(fullfile(repo,'code'));
root=fullfile(base,'outputs','anomaly-fscore');
cfg=scs_config();
raw=fullfile(repo,'data','raw');
ff5=scs_find_input(raw,cfg.file_names.ff5_daily);
mom=scs_find_input(raw,cfg.file_names.momentum_daily);
summary=table();
for n=[50,49,1375,1323]
    family=50;
    if n>50, family=1375; end
    familyCfg=cfg.samples.(sprintf('anomaly%d',family));
    path=fullfile(root,'inputs',sprintf('anomaly%d.csv',n));
    for rotate=[false,true]
        suffix='raw';
        if rotate, suffix='pc'; end
        id=sprintf('matched_anomaly%d_%s',n,suffix);
        spec=struct('id',id,'cache_version',cfg.cache_version,'gridsize',100, ...
            'rotate_pc',rotate,'devol',false,'kfold',familyCfg.kfold, ...
            'expected_assets',n);
        out=fullfile(root,'models',[id '.mat']);
        key=scs_cache_key({path,ff5,mom},spec);
        result=[];
        if isfile(out)
            saved=load(out,'result');
            if isequaln(saved.result.cache_key,key), result=saved.result; end
        end
        fprintf('estimating %s\n',id);
        if isempty(result), result=scs_run_l1l2_case(repo,path,ff5,mom,spec,out); end
        resultRow=table(family,n,string(suffix),result.observations,string(result.first_date), ...
            string(result.last_date),result.model.l2.optimal.kappa,result.model.l2.optimal.objective, ...
            max(result.model.l1l2.cv_objective,[],'all'), ...
            'VariableNames',{'family','portfolios','basis','observations','first_date','last_date', ...
            'l2_kappa','l2_cv_r2','l1l2_max_cv_r2'});
        summary=[summary;resultRow];
        writetable(summary,fullfile(root,'matched_estimates.csv'));
        fprintf('saved %s\n',id);
    end
end
end
