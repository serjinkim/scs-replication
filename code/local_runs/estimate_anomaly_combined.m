function estimate_anomaly_combined()
base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
repo='.';
addpath(fullfile(repo,'code'));
root=fullfile(base,'outputs','anomaly-extension');
cfg=scs_config();
raw=fullfile(repo,'data','raw');
ff5=scs_find_input(raw,cfg.file_names.ff5_daily);
mom=scs_find_input(raw,cfg.file_names.momentum_daily);
summary=table();
for n=[50,49]
    family=50;
    if n>50, family=1375; end
    familyCfg=cfg.samples.(sprintf('anomaly%d',family));
    path=fullfile(root,sprintf('anomaly%d_frozen_input.csv',n));
    t=scs_read_table(path,[]);
    assert(height(t)==6953);
    if n==50, commonDates=t.date; else, assert(isequal(commonDates,t.date)); end
    labels=setdiff(t.Properties.VariableNames,{'date','rme','re_ew'},'stable');
    x=t{:,labels};
    volatility=std(x,0,1);
    assert(all(isfinite(volatility) & volatility>0));
    t{:,labels}=x.*(std(t.rme)./volatility);
    path=fullfile(root,sprintf('anomaly%d_combined_input.csv',n));
    if ~isfile(path), writetable(t,path); end
    for rotate=[false,true]
        suffix='raw';
        if rotate, suffix='pc'; end
        id=sprintf('combined_anomaly%d_%s',n,suffix);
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
        fprintf('Estimating %s.\n',id);
        if isempty(result), result=scs_run_l1l2_case(repo,path,ff5,mom,spec,out); end
        resultRow=table(family,n,string(suffix),result.observations,string(result.first_date), ...
            string(result.last_date),result.model.l2.optimal.kappa,result.model.l2.optimal.objective, ...
            max(result.model.l1l2.cv_objective,[],'all'), ...
            'VariableNames',{'family','portfolios','basis','observations','first_date','last_date', ...
            'l2_kappa','l2_cv_r2','l1l2_max_cv_r2'});
        summary=[summary;resultRow];
        writetable(summary,fullfile(root,'combined_estimates.csv'));
        fprintf('Saved %s.\n',id);
    end
end
end
