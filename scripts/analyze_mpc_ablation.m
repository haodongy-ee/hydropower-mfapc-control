function [paired, summary] = analyze_mpc_ablation()
% Matched deterministic ablation; stress case is reported separately.
assert(strcmp(version('-release'),'2023a'), 'Requires MATLAB R2023a.');
root = fileparts(fileparts(mfilename('fullpath')));
directory = fullfile(root,'results');
variants = ["abl_full","abl_no_offset","abl_no_filter","abl_no_soft","abl_no_aw"];
records = cell(5,1);
for k=1:5
    s = load(fullfile(directory,char(variants(k)+"_ablation_results.mat")), ...
        'results_table');
    t = s.results_table;
    assert(height(t)==8 && all(t.Status~=""), 'Incomplete ablation run.');
    records{k}=t;
    if k==1, design=t(:,1:13); else
        assert(isequaln(t(:,1:13),design), 'Ablation case inputs differ.');
    end
end
% All-on intervention must reproduce the published frozen implementation.
old = readtable(fullfile(directory,'mpc_23_screening_results.csv'),'TextType','string');
metrics = {'IAE','ITAE','DirectionalOvershoot20','DirectionalOvershoot35', ...
    'SteadyError','SteadyFluctuation','ControlTotalVariation'};
for j=1:7
    row=find(old.CaseID==records{1}.CaseID(j));
    assert(isscalar(row), 'Published baseline case missing.');
    for m=1:numel(metrics)
        assert(abs(records{1}.(metrics{m})(j)-old.(metrics{m})(row))<1e-9, ...
            'All-on controller does not reproduce frozen screening.');
    end
end
paired=table();
for k=1:5
    t=records{k};
    n=height(t);
    t.Variant=repmat(variants(k),n,1);
    t.BothStepPass=t.Pass & t.DirectionalOvershoot20<5 & t.Status=="success";
    t.MaximumOvershootPct=max(t.DirectionalOvershoot20,t.DirectionalOvershoot35);
    t.SoftBoundPeak=NaN(n,1); t.SoftBoundDuration=NaN(n,1);
    t.PostReturnIAE=NaN(n,1); t.DeltaIAE=t.IAE-records{1}.IAE;
    t.DeltaControlVariation=t.ControlTotalVariation-records{1}.ControlTotalVariation;
    for j=1:n
        if t.Status(j)~="success", continue; end
        s=load(fullfile(directory,char(variants(k)+"_ablation_"+t.CaseID(j)+"_trace.mat")),'trace');
        z=s.trace;
        ix=z.t>=20 & z.t<=50;
        excess=max(z.y(ix)-1,0)+max(0.35-z.y(ix),0);
        t.SoftBoundPeak(j)=max(excess);
        t.SoftBoundDuration(j)=trapz(z.t(ix),double(excess>1e-9));
        ix=z.t>=35 & z.t<=50;
        t.PostReturnIAE(j)=trapz(z.t(ix),abs(z.y(ix)-z.reference(ix)));
    end
    paired=[paired;t]; %#ok<AGROW>
end
summary=table();
for k=1:5
    t=paired(paired.Variant==variants(k) & paired.Profile~="stress",:);
    z=paired(paired.Variant==variants(k) & paired.Profile=="stress",:);
    row=table(variants(k),sum(t.Status=="success"),sum(t.BothStepPass), ...
        mean(t.IAE,'omitnan'),mean(t.ControlTotalVariation,'omitnan'), ...
        mean(t.SteadyError,'omitnan'),mean(t.SteadyFluctuation,'omitnan'), ...
        z.Status,z.SoftBoundPeak,z.SoftBoundDuration,z.PostReturnIAE, ...
        z.SteadyError,z.ControlTotalVariation, ...
        sum(t.InputConstraintViolations>0)+sum(z.InputConstraintViolations>0), ...
        sum(t.MoveConstraintViolations>0)+sum(z.MoveConstraintViolations>0), ...
        'VariableNames',{'Variant','OrdinarySuccessful','OrdinaryBothStepPassed', ...
        'OrdinaryMeanIAE','OrdinaryMeanControlVariation','OrdinaryMeanSteadyError', ...
        'OrdinaryMeanFluctuation','StressStatus','StressSoftBoundPeak', ...
        'StressSoftBoundDuration','StressPostReturnIAE','StressSteadyError', ...
        'StressControlVariation','InputViolationCases','MoveViolationCases'});
    summary=[summary;row]; %#ok<AGROW>
end
writetable(paired,fullfile(directory,'mpc_ablation_paired.csv'));
writetable(summary,fullfile(directory,'mpc_ablation_summary.csv'));
save(fullfile(directory,'mpc_ablation.mat'),'paired','summary','design','variants');
f=figure('Visible','off','Color','white','Position',[60 60 1350 760]);
layout=tiledlayout(f,2,3,'Padding','compact');
labels={'Full','No offset','No filter','No soft','No antiwindup'};
nexttile; bar(summary.OrdinaryMeanIAE); ylabel('Mean IAE, 7 ordinary cases');
xticks(1:5); xticklabels(labels); xtickangle(20); grid on;
nexttile; bar(summary.OrdinaryMeanControlVariation); ylabel('Mean command total variation');
xticks(1:5); xticklabels(labels); xtickangle(20); grid on;
nexttile; bar(summary.OrdinaryMeanSteadyError); ylabel('Mean final steady error (pu)');
xticks(1:5); xticklabels(labels); xtickangle(20); grid on;
nexttile; hold on; grid on;
for k=1:5
    s=load(fullfile(directory,char(variants(k)+"_ablation_stress_recovery_trace.mat")),'trace');
    z=s.trace; ix=z.t>=20;
    plot(z.t(ix),z.y(ix),'LineWidth',1);
end
plot([20 35 35 50],[1.2 1.2 .6 .6],'k--'); yline(1,':','HandleVisibility','off');
xlim([20 50]); xlabel('Time (s)'); ylabel('Stress output (pu)');
legend([labels {'Reference'}],'Location','best','FontSize',7);
nexttile; bar(summary.StressPostReturnIAE); ylabel('Recovery IAE after 35 s');
xticks(1:5); xticklabels(labels); xtickangle(20); grid on;
nexttile; bar(summary.OrdinaryMeanFluctuation); ylabel('Mean final fluctuation (pu)');
xticks(1:5); xticklabels(labels); xtickangle(20); grid on;
title(layout,'MPC ablation: frozen parameters, identical eight cases');
exportgraphics(f,fullfile(root,'figures','mpc_ablation.png'),'Resolution',180);
exportgraphics(f,fullfile(root,'figures','mpc_ablation.pdf'),'ContentType','vector');
close(f); disp(summary);
end
