function run_mpc_ablation(worker, fresh_run)
% Two optional worker groups; default runs the full fixed eight-case study.
if nargin < 1, worker = 0; end
if nargin < 2, fresh_run = false; end
assert(strcmp(version('-release'),'2023a'), 'Requires MATLAB R2023a.');
variants = {'abl_full','abl_no_offset','abl_no_filter','abl_no_soft','abl_no_aw'};
if worker == 1, variants = variants(1:3); end
if worker == 2, variants = variants(4:5); end
root = fileparts(fileparts(mfilename('fullpath')));
for k = 1:numel(variants)
    output = fullfile(root,'results',[variants{k} '_ablation_results.mat']);
    if isfile(output) && ~fresh_run
        saved = load(output,'results_table');
        if height(saved.results_table)==8 && all(saved.results_table.Status=="success")
            fprintf('Completed variant retained: %s\n',variants{k});
            continue;
        end
    end
    build_mpc_ablation_model(variants{k});
    run_mpc_robustness_tests('ablation',variants{k},100,2401,fresh_run);
end
end
