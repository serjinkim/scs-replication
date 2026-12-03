function estimate_anomaly_long()
% Coverage, inputs and SCS estimates for anomaly49 (from Nov 1973) and
% anomaly1323 (from Feb 1974). Needs outputs/anomaly-long/components_49.mat
% (build_anomaly_long(true)); writes coverage, inputs, models/ and estimates.csv there
base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
root=fullfile(base,'outputs','anomaly-long');
repo='.';
addpath(fullfile(repo,'code'));
cfg=scs_config();
raw=fullfile(repo,'data','raw');
ff5=scs_find_input(raw,cfg.file_names.ff5_daily);
mom=scs_find_input(raw,cfg.file_names.momentum_daily);
a=load(fullfile(root,'components_49.mat'),'out'); a=a.out;
coverage=table();
summary=table();
for n=[49,1323]
    if n==49
        values=a.baseReturns; share=a.baseShare; start=datetime(1973,11,1); folds=cfg.samples.anomaly50.kfold;
        variants=["baseline","combined","frozen"];
    else
        values=a.expandedReturns; share=a.expandedShare; start=datetime(1974,2,1); folds=cfg.samples.anomaly1375.kfold;
        variants="baseline";
    end
    id=sprintf('anomaly%d',n);
    before=a.dates<datetime(2018,1,1);
    eligible=a.dates>=start;
    pass=all(isfinite(a.market),2) & share<=.05+1e-12;
    assert(isequal(pass,all(isfinite(values),2)));
    for period=["baseline","extension","combined"]
        window=eligible;
        if period=="baseline", window=window & before; end
        if period=="extension", window=window & ~before; end
        date=a.dates(window & pass);
        coverage=[coverage;table(string(id),period,nnz(window),numel(date),100*numel(date)/nnz(window), ...
            string(date(1),'yyyy-MM-dd'),string(date(end),'yyyy-MM-dd'), ...
            'VariableNames',{'dataset','period','trading_dates','retained_dates','coverage_percent','first_date','last_date'})];
    end
    reason=repmat("At least one leg exceeds the 5 percent missing weight limit",numel(share),1);
    reason(isinf(share))="Undefined portfolio or leg";
    reason(~all(isfinite(a.market),2))="Market input unavailable";
    omit=eligible & ~pass;
    writetable(table(string(a.dates(omit),'yyyy-MM-dd'),repmat(string(id),nnz(omit),1),reason(omit),share(omit), ...
        'VariableNames',{'date','affected_series','reason','maximum_missing_leg_weight_share'}),fullfile(root,[id '_exclusions.csv']));
    writetable(coverage,fullfile(root,'coverage.csv'));
    for period=variants
        keep=eligible & pass;
        if period=="baseline", keep=keep & before; end
        x=values(keep,:);
        if period~="frozen"
            vol=std(x,0,1);
            assert(all(isfinite(vol) & vol>0));
            x=x.*(std(a.market(keep,1))./vol);
        end
        path=fullfile(root,id+"_"+period+"_input.csv");
        t=array2table([a.market(keep,:),x], ...
            'VariableNames',[{'rme','re_ew'},cellstr(string(a.names(1:n)))]);
        t=addvars(t,string(a.dates(keep),'MM/dd/yyyy'),'Before',1,'NewVariableNames','date');
        if ~isfile(path), writetable(t,path); end
        if period=="frozen"
            set=struct('id',id,'path',path,'kfold',folds,'factor_count',n, ...
                'paper_start',char(string(start,'yyyy-MM-dd')),'paper_end','','cache_version',cfg.cache_version);
            scs_evaluate_frozen_r2(repo,set,ff5,mom,'2017-12-31',root);
            fprintf('saved %s frozen\n',id);
            continue
        end
        for rotate=[false,true]
            basis="raw"; if rotate, basis="pc"; end
            name=id+"_"+period+"_"+basis;
            spec=struct('id',char(name),'cache_version',cfg.cache_version,'gridsize',100, ...
                'rotate_pc',rotate,'devol',false,'kfold',folds,'expected_assets',n);
            dest=fullfile(root,'models',name+".mat");
            fprintf('estimating %s\n',name);
            key=scs_cache_key({path,ff5,mom},spec);
            result=[];
            if isfile(dest)
                saved=load(dest,'result');
                if isequaln(saved.result.cache_key,key), result=saved.result; end
            end
            if isempty(result), result=scs_run_l1l2_case(repo,path,ff5,mom,spec,dest); end
            summary=[summary;table(string(id),period,basis,result.observations,string(result.first_date), ...
                string(result.last_date),result.model.l2.optimal.kappa,result.model.l2.optimal.objective, ...
                max(result.model.l1l2.cv_objective,[],'all'), ...
                'VariableNames',{'dataset','period','basis','observations','first_date','last_date','l2_kappa','l2_cv_r2','l1l2_max_cv_r2'})];
            writetable(summary,fullfile(root,'estimates.csv'));
            fprintf('saved %s\n',name);
        end
    end
end
end
