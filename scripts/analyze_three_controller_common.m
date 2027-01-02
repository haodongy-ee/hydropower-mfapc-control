function [paired, summary, metric_stats] = analyze_three_controller_common(n, seed, study)
%ANALYZE_THREE_CONTROLLER_COMMON Compare frozen MFAC, MFAPC, and MPC 2.3.
% All three use the exact same R2023a Monte Carlo design and metric code.
if nargin < 1, n = 50; end
if nargin < 2, seed = 2402; end
if nargin < 3, study='montecarlo'; end
assert(ismember(string(study),["montecarlo","independent"]));
if ~strcmp(version('-release'), '2023a')
    error('This analysis requires MATLAB R2023a.');
end
root = fileparts(fileparts(mfilename('fullpath')));
results_dir = fullfile(root, 'results');
figures_dir = fullfile(root, 'figures');
names = ["MFAC"; "MFAPC"; "MPC_2_3"];
prefixes = {'mfac_common', 'mfapc_common', 'mpc_23'};
records = cell(3, 1);
for k = 1:3
    file = fullfile(results_dir, sprintf( ...
        '%s_%s_n%d_seed%d_results.mat', prefixes{k}, study, n, seed));
    saved = load(file, 'results_table', 'cases');
    if ~isfield(saved, 'results_table') || ~isfield(saved, 'cases') ...
            || height(saved.results_table) ~= n || ...
            any(saved.results_table.Status == "")
        error('%s needs %d completed cases.', names(k), n);
    end
    if k > 1 && ~isequaln(saved.cases, design)
        error('Exact case design differs for %s.', names(k));
    end
    if k == 1
        design = saved.cases;
    end
    records{k} = saved.results_table;
end

paired = table(design.CaseID, design.Profile, ...
    'VariableNames', {'CaseID', 'Profile'});
metric_names = {'IAE','ITAE','MaximumOvershootPct','SteadyError', ...
    'SteadyFluctuation','SettlingTime35','ControlTotalVariation'};
Controller = names;
Attempted = n * ones(3, 1);
Successful = zeros(3, 1);
Failed = zeros(3, 1);
Passed = zeros(3, 1);
PassRate = zeros(3, 1);
BothStepPassed = zeros(3, 1);
BothStepPassRate = zeros(3, 1);
InputViolationCases = zeros(3, 1);
MoveViolationCases = zeros(3, 1);
Overshoot20ViolationCases = zeros(3, 1);
Overshoot35ViolationCases = zeros(3, 1);
SteadyErrorViolationCases = zeros(3, 1);
SteadyFluctuationViolationCases = zeros(3, 1);
MeanIAE = NaN(3, 1);
MeanITAE = NaN(3, 1);
MeanMaximumOvershootPct = NaN(3, 1);
MeanSteadyError = NaN(3, 1);
MeanSteadyFluctuation = NaN(3, 1);
MeanSettlingTime35 = NaN(3, 1);
MeanControlTotalVariation = NaN(3, 1);
means = {MeanIAE, MeanITAE, MeanMaximumOvershootPct, ...
    MeanSteadyError, MeanSteadyFluctuation, MeanSettlingTime35, ...
    MeanControlTotalVariation};
Metric = strings(21, 1);
MetricController = strings(21, 1);
N = zeros(21, 1);
Mean = NaN(21, 1);
Median = NaN(21, 1);
P95 = NaN(21, 1);
for k = 1:3
    current = records{k};
    ok = current.Status == "success";
    Successful(k) = sum(ok);
    Failed(k) = n - Successful(k);
    Passed(k) = sum(current.Pass & ok);
    PassRate(k) = Passed(k) / n;
    both_step_pass = current.Pass & ...
        current.DirectionalOvershoot20 < 5 & ok;
    BothStepPassed(k) = sum(both_step_pass);
    BothStepPassRate(k) = BothStepPassed(k) / n;
    InputViolationCases(k) = sum(ok & ...
        current.InputConstraintViolations > 0);
    MoveViolationCases(k) = sum(ok & ...
        current.MoveConstraintViolations > 0);
    Overshoot20ViolationCases(k) = sum(ok & ...
        current.DirectionalOvershoot20 >= 5);
    Overshoot35ViolationCases(k) = sum(ok & ...
        current.DirectionalOvershoot35 >= 5);
    SteadyErrorViolationCases(k) = sum(ok & ...
        current.SteadyError >= 0.001);
    SteadyFluctuationViolationCases(k) = sum(ok & ...
        current.SteadyFluctuation >= 0.008);
    paired.([char(names(k)) 'Status']) = current.Status;
    paired.([char(names(k)) 'Pass']) = current.Pass;
    paired.([char(names(k)) 'BothStepPass']) = both_step_pass;
    for m = 1:numel(metric_names)
        metric = metric_names{m};
        if strcmp(metric, 'MaximumOvershootPct')
            values = max(current.DirectionalOvershoot20, ...
                current.DirectionalOvershoot35);
        else
            values = current.(metric);
        end
        values(~ok) = NaN;
        paired.([char(names(k)) metric]) = values;
        row = (k-1) * numel(metric_names) + m;
        Metric(row) = string(metric);
        MetricController(row) = names(k);
        finite = values(isfinite(values));
        N(row) = numel(finite);
        if ~isempty(finite)
            Mean(row) = mean(finite);
            Median(row) = linear_percentile(finite, 0.5);
            P95(row) = linear_percentile(finite, 0.95);
            current_means = means{m};
            current_means(k) = Mean(row);
            means{m} = current_means;
        end
    end
end
MeanIAE = means{1};
MeanITAE = means{2};
MeanMaximumOvershootPct = means{3};
MeanSteadyError = means{4};
MeanSteadyFluctuation = means{5};
MeanSettlingTime35 = means{6};
MeanControlTotalVariation = means{7};
summary = table(Controller, Attempted, Successful, Failed, Passed, ...
    PassRate, BothStepPassed, BothStepPassRate, ...
    InputViolationCases, MoveViolationCases, ...
    Overshoot20ViolationCases, Overshoot35ViolationCases, ...
    SteadyErrorViolationCases, SteadyFluctuationViolationCases, ...
    MeanIAE, MeanITAE, ...
    MeanMaximumOvershootPct, MeanSteadyError, MeanSteadyFluctuation, ...
    MeanSettlingTime35, MeanControlTotalVariation);
metric_stats = table(MetricController, Metric, N, Mean, Median, P95, ...
    'VariableNames', {'Controller','Metric','N','Mean','Median','P95'});

if string(study)=="independent"
    stem=sprintf('three_controller_independent_n%d_seed%d',n,seed);
else
    stem = sprintf('three_controller_common_n%d_seed%d', n, seed);
end
writetable(paired, fullfile(results_dir, [stem '_paired.csv']));
writetable(summary, fullfile(results_dir, [stem '_summary.csv']));
writetable(metric_stats, fullfile(results_dir, [stem '_metric_stats.csv']));
save(fullfile(results_dir, [stem '.mat']), ...
    'paired', 'summary', 'metric_stats', 'design', 'n', 'seed');
plot_boxplots(paired, figures_dir, stem, n, seed);
plot_disturbance_response(results_dir, figures_dir, prefixes, ...
    n, seed, stem, study);
disp(summary);
end

function value = linear_percentile(values, p)
values = sort(values(:));
position = 1 + p * (numel(values)-1);
lo = floor(position);
hi = ceil(position);
value = values(lo) + (position-lo) * (values(hi)-values(lo));
end

function plot_boxplots(paired, directory, stem, n, seed)
names = {'MFAC','MFAPC','MPC_2_3'};
metrics = {'IAE','MaximumOvershootPct', ...
    'SteadyFluctuation','ControlTotalVariation'};
labels = {'IAE (pu s)','Maximum overshoot (%)', ...
    'Steady fluctuation (pu)','Control total variation'};
colors = [0.60 0.65 0.72; 0.28 0.58 0.81; 0.05 0.54 0.47];
f = figure('Visible', 'off', 'Color', 'white', ...
    'Position', [80 80 1050 760]);
layout = tiledlayout(f, 2, 2, 'Padding', 'compact', ...
    'TileSpacing', 'compact');
for m = 1:numel(metrics)
    ax = nexttile(layout); hold(ax, 'on'); grid(ax, 'on');
    for k = 1:3
        values = paired.([names{k} metrics{m}]);
        good = isfinite(values);
        if any(good)
            boxchart(ax, k * ones(sum(good), 1), values(good), ...
                'BoxFaceColor', colors(k,:));
        end
    end
    xlim(ax, [0.5 3.5]);
    xticks(ax, 1:3);
    xticklabels(ax, {'MFAC','MFAPC','MPC 2.3'});
    ylabel(ax, labels{m});
    if m == 2
        yline(ax, 5, '--', '5% limit', ...
            'Color', [0.40 0.43 0.46]);
    elseif m == 3
        yline(ax, 0.008, '--', '0.008 pu limit', ...
            'Color', [0.40 0.43 0.46]);
    end
end
title(layout, sprintf( ...
    'Three controllers on the same %d cases (seed %d)', n, seed));
exportgraphics(f, fullfile(directory, [stem '_boxplots.png']), ...
    'Resolution', 160);
close(f);
end

function plot_disturbance_response(results_dir, figures_dir, ...
        prefixes, n, seed, stem, study)
traces = cell(3, 1);
for k = 1:3
    file = fullfile(results_dir, sprintf( ...
        '%s_%s_n%d_seed%d_trace.mat', prefixes{k}, study, n, seed));
    if ~isfile(file)
        return;
    end
    saved = load(file, 'trace');
    traces{k} = saved.trace;
    if traces{k}.CaseID ~= "mc_001"
        return;
    end
end
colors = [0.60 0.65 0.72; 0.28 0.58 0.81; 0.05 0.54 0.47];
f = figure('Visible', 'off', 'Color', 'white', ...
    'Position', [80 80 1020 660]);
layout = tiledlayout(f, 2, 1, 'Padding', 'compact', ...
    'TileSpacing', 'compact');
limits = [20 50; 29 36];
for panel = 1:2
    ax = nexttile(layout); hold(ax, 'on'); grid(ax, 'on');
    for k = 1:3
        trace = traces{k};
        in_window = trace.t >= limits(panel,1) & ...
            trace.t <= limits(panel,2);
        plot(ax, trace.t(in_window), trace.y(in_window), ...
            'Color', colors(k,:), 'LineWidth', 1.0);
    end
    trace = traces{3};
    in_window = trace.t >= limits(panel,1) & ...
        trace.t <= limits(panel,2);
    plot(ax, trace.t(in_window), trace.reference(in_window), ...
        'k--', 'LineWidth', 1.0);
    xline(ax, 30, ':', 'Load event');
    xlim(ax, limits(panel,:));
    ylabel(ax, 'Active power (pu)');
    if panel == 1
        legend(ax, {'MFAC','MFAPC','MPC 2.3','Reference'}, ...
            'Location', 'best');
    end
end
xlabel(layout, 'Time (s)');
title(layout, 'Same-case load response: mc_001', ...
    'Interpreter', 'none');
exportgraphics(f, fullfile(figures_dir, ...
    [stem '_disturbance_response.png']), 'Resolution', 160);
close(f);
end
