function params = default_params()
% DEFAULT_PARAMS Baseline structural and benchmarked parameters for the DRAM model.

    % --- Normalized / Structural Parameters ---
    params.y         = 1.00;   % Fab yield (normalized unit scaling)
    params.m         = 1.00;   % Wafer-to-bit conversion factor (normalized)
    params.u_max     = 0.92;   % Max fab utilization (90-95% tight-market range)
    params.h         = 0.30;   % Max inventory buffer ceiling (~4 weeks of quarter)
    params.tau_P     = 4;      % Fab expansion delay in quarters (12-18 months)
    params.alpha_max = 0.65;   % Baseline AI allocation cap
    params.p_min     = 0.50;   % Price floor (50% of 1Q25 baseline index)

    % --- Behavioral Parameters (overwritten by 01_calibration.m) ---
    params.k_p       = 2.00;   % Price-response coefficient
    params.k_c       = 0.15;   % Capacity-response coefficient

    % --- Initial Conditions at t = 0 (1Q25) ---
    params.P0        = 1.00;   % Initial installed capacity
    params.I0        = 0.11;   % Initial inventory (~1.4 weeks)
    params.p0        = 1.00;   % Normalized 1Q25 contract price index

    % --- Part 2 Policy Objective Weights ---
    params.w_C       = 10.0;   % Weight on unmet consumer demand
    params.w_AI      = 5.0;    % Weight on unmet AI demand
    params.w_p       = 1.0;    % Weight on price surge
    params.epsilon   = 0.20;   % Max allowed unmet AI demand share
end