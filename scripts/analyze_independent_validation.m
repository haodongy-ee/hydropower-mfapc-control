function [effects,acceptance]=analyze_independent_validation()
[paired,summary]=analyze_three_controller_common(50,3501,'independent');
root=fileparts(fileparts(mfilename('fullpath')));
stream=RandStream('mt19937ar','Seed',93501);
effects=table();
metrics={'IAE','ITAE','MaximumOvershootPct','SteadyError', ...
    'SteadyFluctuation','SettlingTime35','ControlTotalVariation'};
for baseline=["MFAPC","MFAC"]
    for m=1:numel(metrics)
        metric=metrics{m};
        a=paired.(['MPC_2_3' metric]); b=paired.([char(baseline) metric]);
        d=a-b; d=d(isfinite(d)); n=numel(d);
        estimate=NaN; lower=NaN; upper=NaN; median_value=NaN;
        if n>0
            estimate=mean(d); median_value=median(d);
            samples=d(randi(stream,n,n,10000));
            boot=sort(mean(samples,1));
            lower=percentile(boot,.025); upper=percentile(boot,.975);
        end
        row=table("MPC_2_3 minus "+baseline,string(metric),n,estimate,median_value,lower,upper, ...
            'VariableNames',{'Comparison','Metric','PairedFiniteN','MeanDifference', ...
            'MedianDifference','Bootstrap95Lower','Bootstrap95Upper'});
        effects=[effects;row]; %#ok<AGROW>
    end
end
acceptance=summary(:,{'Controller','Attempted','Successful','Failed','BothStepPassed','BothStepPassRate'});
acceptance.Wilson95Lower=zeros(3,1); acceptance.Wilson95Upper=zeros(3,1);
acceptance.SuccessfulButUnsettled=zeros(3,1);
for k=1:3
    n=acceptance.Attempted(k); p=acceptance.BothStepPassRate(k); z=1.95996398454005;
    center=(p+z^2/(2*n))/(1+z^2/n);
    half=z*sqrt(p*(1-p)/n+z^2/(4*n^2))/(1+z^2/n);
    acceptance.Wilson95Lower(k)=max(0,center-half);
    acceptance.Wilson95Upper(k)=min(1,center+half);
    name=char(acceptance.Controller(k));
    acceptance.SuccessfulButUnsettled(k)=sum(paired.([name 'Status'])=="success" & ...
        ~isfinite(paired.([name 'SettlingTime35'])));
end
writetable(effects,fullfile(root,'results','independent_n50_seed3501_effects.csv'));
writetable(acceptance,fullfile(root,'results','independent_n50_seed3501_acceptance.csv'));
save(fullfile(root,'results','independent_n50_seed3501_statistics.mat'), ...
    'effects','acceptance');
f=figure('Visible','off','Color','white','Position',[60 60 1100 450]);
layout=tiledlayout(f,1,2,'Padding','compact');
nexttile; hold on; grid on;
errorbar(1:3,acceptance.BothStepPassRate, ...
    acceptance.BothStepPassRate-acceptance.Wilson95Lower, ...
    acceptance.Wilson95Upper-acceptance.BothStepPassRate,'o','LineWidth',1.5);
xticks(1:3); xticklabels({'MFAC','MFAPC','MPC 2.3'});
xlim([.5 3.5]); ylim([0 1.05]); ylabel('Both-step acceptance rate');
title('Wilson 95% intervals, 50 attempted cases');
nexttile; hold on; grid on;
e=effects(effects.Metric=="IAE",:);
errorbar(1:2,e.MeanDifference,e.MeanDifference-e.Bootstrap95Lower, ...
    e.Bootstrap95Upper-e.MeanDifference,'o','LineWidth',1.5);
yline(0,'k:'); xlim([.5 2.5]);
xticks(1:2); xticklabels({'MPC minus MFAPC','MPC minus MFAC'});
ylabel('Paired mean IAE difference (pu s)');
title('Bootstrap 95% intervals; negative favors MPC');
title(layout,'Independent IID validation: n=50, seed 3501');
exportgraphics(f,fullfile(root,'figures','independent_n50_seed3501_intervals.png'),'Resolution',170);
exportgraphics(f,fullfile(root,'figures','independent_n50_seed3501_intervals.pdf'),'ContentType','vector');
close(f);
disp(effects); disp(acceptance);
end

function v=percentile(sorted,p)
h=1+(numel(sorted)-1)*p; lo=floor(h); hi=ceil(h);
v=sorted(lo)+(h-lo)*(sorted(hi)-sorted(lo));
end
