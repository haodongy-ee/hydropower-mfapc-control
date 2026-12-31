function build_mpc_ablation_model(variant)
% Frozen leave-one-component-out interventions; no controller retuning.
assert(strcmp(version('-release'),'2023a'), 'Requires MATLAB R2023a.');
variants = ["abl_full","abl_no_offset","abl_no_filter","abl_no_soft","abl_no_aw"];
index = find(variants == string(variant));
assert(isscalar(index), 'Unknown ablation variant.');
root = fileparts(fileparts(mfilename('fullpath')));
source = fullfile(root,'models','HT_ctrl_MPC_23.slx');
target = fullfile(root,'models',['HT_ctrl_MPC_' char(variant) '.slx']);
copyfile(source,target,'f');
[~,model] = fileparts(target);
load_system(target);
cleanup = onCleanup(@() close_system(model,0)); %#ok<NASGU>
parameters = load(fullfile(root,'results','mpc_23_parameters.mat'),'mpc23_params');
p = parameters.mpc23_params;
flags = ones(1,4); % offset correction, filter, soft penalty, antiwindup
if index > 1, flags(index-1) = 0; end
if flags(1) == 0, p(11) = 0; p(16) = 0; end
if flags(3) == 0, p(19) = 0; end
code = fileread(fullfile(root,'scripts','mpc_23_controller_block.m'));
code = replace_once(code, ...
    'filter_fast_counter = max(filter_fast_counter - 1, 0);', ...
    sprintf(['if p(22) == 0\n    active_measurement_alpha = 1.0;\nend\n' ...
    'filter_fast_counter = max(filter_fast_counter - 1, 0);']));
code = replace_once(code, ...
    'if pushing_high || pushing_low || pushing_output_high || pushing_output_low', ...
    ['if p(24) ~= 0 && (pushing_high || pushing_low || ' ...
    'pushing_output_high || pushing_output_low)']);
sf = sfroot;
chart = sf.find('-isa','Stateflow.EMChart','Path',[model '/MPC_Controller']);
assert(numel(chart)==1, 'Controller chart not found.');
chart.Script = code;
set_param([model '/Lambda'],'Value',mat2str([p(:).' flags],17));
set_param(model,'Description', ...
    ['R2023a ablation: ' char(variant) '; frozen parameters, single intervention.']);
save_system(model);
end

function code = replace_once(code, original, replacement)
assert(numel(strfind(code,original))==1, 'Controller source changed; review intervention.');
code = strrep(code,original,replacement);
end
