function target_file = build_common_robustness_model(controller)
%BUILD_COMMON_ROBUSTNESS_MODEL Add the phase-2 plant perturbations to MFAC/MFAPC.
% The source model remains unchanged. Run only in MATLAB R2023a.
if ~strcmp(version('-release'), '2023a')
    error('Common robustness models require MATLAB R2023a.');
end
controller = lower(string(controller));
switch controller
    case "mfac"
        source_name = 'HT_ctrl_MFAC';
        controller_name = 'MFAC_Controller';
    case "mfapc"
        source_name = 'HT_ctrl_MFAPC_final';
        controller_name = 'MFAPC_Controller';
    otherwise
        error('Controller must be "mfac" or "mfapc".');
end

root = fileparts(fileparts(mfilename('fullpath')));
source_file = fullfile(root, 'models', [source_name '.slx']);
target_file = fullfile(root, 'models', ...
    [source_name '_robustness.slx']);
if ~isfile(source_file)
    error('Source controller model not found: %s', source_file);
end
copyfile(source_file, target_file, 'f');
[~, model] = fileparts(target_file);
load_system(target_file);
cleanup_object = onCleanup(@() close_if_loaded(model)); %#ok<NASGU>

required = {'Transfer Fcn','Saturation','5 MW1', ...
    'Three-Phase Breaker1','From4',controller_name};
for k = 1:numel(required)
    if getSimulinkBlockHandle([model '/' required{k}]) == -1
        error('Required block missing: %s', required{k});
    end
end
set_param([model '/Transfer Fcn'], ...
    'Numerator', '[robust_actuator_gain_scale*10/3]', ...
    'Denominator', '[robust_actuator_time_constant 1]');
set_param([model '/Saturation'], ...
    'UpperLimit', 'robust_actuator_rate_limit', ...
    'LowerLimit', '-robust_actuator_rate_limit');
set_param([model '/5 MW1'], ...
    'ActivePower', 'robust_load_power_w');
set_param([model '/Three-Phase Breaker1'], ...
    'SwitchTimes', '[robust_load_switch_time]');
if controller == "mfapc"
    parameter_file = fullfile(root, 'results', ...
        'mfapc_final_parameters.mat');
    frozen = load(parameter_file, 'controller_params');
    if ~isfield(frozen, 'controller_params') || ...
            numel(frozen.controller_params) ~= 7
        error('Frozen MFAPC parameter vector must have seven values.');
    end
    set_param([model '/Lambda'], 'Value', ...
        mat2str(frozen.controller_params(:).', 17));
end

noise = [model '/Common Measurement Noise'];
sum_block = [model '/Common Measurement Sum'];
delay = [model '/Common Measurement Delay'];
add_block('simulink/Sources/Random Number', noise, ...
    'Position', [-1780, -300, -1680, -260], ...
    'Mean', '0', 'Variance', 'robust_noise_std^2', ...
    'Seed', 'robust_noise_seed', 'SampleTime', '0.01');
add_block('simulink/Math Operations/Add', sum_block, ...
    'Position', [-1635, -250, -1605, -210], 'Inputs', '++');
add_block('simulink/Continuous/Transport Delay', delay, ...
    'Position', [-1570, -245, -1470, -215], ...
    'DelayTime', 'robust_measurement_delay_s', ...
    'InitialOutput', '0.5');

source_ports = get_param([model '/From4'], 'PortHandles');
controller_ports = get_param([model '/' controller_name], 'PortHandles');
if get_param(controller_ports.Inport(1), 'Line') == -1
    error('Controller measurement input is not connected.');
end
delete_line(model, source_ports.Outport(1), controller_ports.Inport(1));
add_line(model, source_ports.Outport(1), ...
    get_param(sum_block, 'PortHandles').Inport(1), 'autorouting', 'on');
add_line(model, get_param(noise, 'PortHandles').Outport(1), ...
    get_param(sum_block, 'PortHandles').Inport(2), 'autorouting', 'on');
add_line(model, get_param(sum_block, 'PortHandles').Outport(1), ...
    get_param(delay, 'PortHandles').Inport(1), 'autorouting', 'on');
add_line(model, get_param(delay, 'PortHandles').Outport(1), ...
    controller_ports.Inport(1), 'autorouting', 'on');

output_logger = [model '/Common Output Logger'];
control_logger = [model '/Common Control Logger'];
add_block('simulink/Sinks/To Workspace', output_logger, ...
    'Position', [-1220, -430, -1100, -400], ...
    'VariableName', 'y_common', 'SaveFormat', 'Array', ...
    'SampleTime', '-1', 'MaxDataPoints', 'inf');
add_block('simulink/Sinks/To Workspace', control_logger, ...
    'Position', [-1220, -370, -1100, -340], ...
    'VariableName', 'u_common', 'SaveFormat', 'Array', ...
    'SampleTime', '-1', 'MaxDataPoints', 'inf');
add_line(model, source_ports.Outport(1), ...
    get_param(output_logger, 'PortHandles').Inport(1), ...
    'autorouting', 'on');
add_line(model, controller_ports.Outport(1), ...
    get_param(control_logger, 'PortHandles').Inport(1), ...
    'autorouting', 'on');

set_param(model, 'Description', [ ...
    'Common R2023a robustness harness for matched MFAC, MFAPC, and ', ...
    'phase-2.3 MPC comparison. Source controller and plant are frozen.']);
save_system(model);
fprintf('Created common robustness model: %s\n', target_file);
end

function close_if_loaded(model)
if bdIsLoaded(model)
    close_system(model, 0);
end
end
