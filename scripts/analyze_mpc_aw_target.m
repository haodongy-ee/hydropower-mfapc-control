function summary=analyze_mpc_aw_target()
assert(strcmp(version('-release'),'2023a'),'Requires R2023a.');
root=fileparts(fileparts(mfilename('fullpath'))); directory=fullfile(root,'results');
names=["awdiag_on","awdiag_off"]; summary=table(); trajectories=cell(6,2);
for k=1:2
    s=load(fullfile(directory,char(names(k)+"_awtarget_results.mat")));
    assert(all(s.results_table.Status=="success") && height(s.results_table)==6);
    if k==1, cases=s.results_table(:,1:14); design=cases; else
        assert(isequaln(cases,s.results_table(:,1:14)),'Case inputs differ.');
    end
    for j=1:6
        r=s.results_table(j,:);
        f=load(fullfile(directory,char(names(k)+"_awtarget_"+r.CaseID+"_trace.mat")));
        z=f.trace; td=z.d.Time(:); d=squeeze(z.d.Data);
        if size(d,1)~=numel(td), d=d.'; end
        assert(size(d,2)==8 && size(d,1)==numel(td));
        ix=td>=20 & td<35; post=z.t>=35 & z.t<=50;
        flags=d(:,4)>0; small=abs(d(:,3))<=z.parameters(13);
        active=trapz(td(ix),double(flags(ix)));
        small_active=trapz(td(ix),double(flags(ix)&small(ix)));
        max_trim=max(abs(d(ix,1))); last=find(td<35,1,'last');
        recovery=trapz(z.t(post),abs(z.y(post)-z.reference(post)));
        input_violations=sum(d(:,7)<z.parameters(9)-1e-9 | d(:,7)>z.parameters(10)+1e-9);
        row=table(names(k),r.CaseID,active,small_active,max_trim,d(last,1), ...
            recovery,r.IAE,r.SteadyError,r.ControlTotalVariation,input_violations, ...
            'VariableNames',{'Variant','CaseID','PushingDuration','SmallErrorPushingDuration', ...
            'MaxAbsTrimDuringRequest','TrimBeforeReturn','RecoveryIAE','IAE', ...
            'SteadyError','ControlVariation','ActualInputViolationSamples'});
        summary=[summary;row]; %#ok<AGROW>
        trajectories{j,k}=struct('trace',z,'td',td,'diagnostics',d);
    end
end
baseline=readtable(fullfile(directory,'mpc_23_screening_results.csv'),'TextType','string');
b=baseline(baseline.CaseID=="baseline",:);
for field={'IAE','SteadyError','ControlTotalVariation'}
    s=load(fullfile(directory,'awdiag_on_awtarget_results.mat'));
    assert(abs(s.results_table.(field{1})(1)-b.(field{1}))<1e-9, ...
        'Instrumentation changed the frozen baseline.');
end
writetable(summary,fullfile(directory,'mpc_aw_target_summary.csv'));
save(fullfile(directory,'mpc_aw_target.mat'),'summary','cases','design');
f=figure('Visible','off','Color','white','Position',[50 50 1200 950]);
layout=tiledlayout(f,3,2,'Padding','compact');
for row=1:3
    j=row+1;
    nexttile; hold on; grid on;
    for k=1:2
        z=trajectories{j,k}.trace; ix=z.t>=20;
        plot(z.t(ix),z.y(ix),'LineWidth',1);
    end
    plot(z.t(ix),z.reference(ix),'k--');
    xlim([20 50]); ylabel('Physical output (pu)');
    title(strrep(char(cases.CaseID(j)),'_',' '));
    if row==1, legend('AW on','AW off','Reference','Location','best'); end
    nexttile; hold on; grid on;
    for k=1:2
        z=trajectories{j,k}; ix=z.td>=20;
        plot(z.td(ix),z.diagnostics(ix,1),'LineWidth',1);
    end
    xlim([20 50]); ylabel('Integral target trim (pu)');
end
xlabel(layout,'Time (s)'); title(layout,'Targeted antiwindup verification: frozen controller, logged integrator');
exportgraphics(f,fullfile(root,'figures','mpc_aw_target.png'),'Resolution',170);
exportgraphics(f,fullfile(root,'figures','mpc_aw_target.pdf'),'ContentType','vector'); close(f);
disp(summary);
end
