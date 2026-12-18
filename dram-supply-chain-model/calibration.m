%% calibration.m — Jointly fit (k_p, k_c, u_max, I0) to 1Q25-1Q27 TrendForce data
clear; clc; close all;
addpath('src');

% 1. Load 9-quarter TrendForce dataset
data     = readtable('data/trendforce_data.csv');
quarters = data.quarter;
p_actual = data.price_index';
T        = length(p_actual) - 1;

% 2. Baseline fixed parameters & external demand drivers
params       = default_params();
params.tau_P = 4;

D_AI = [0.58, 0.63, 0.70, 0.80, 0.88, 0.78, 0.70, 0.65];
D_C  = [0.42, 0.43, 0.44, 0.46, 0.48, 0.46, 0.44, 0.43];
W    = 1.60 * ones(1, T);

% 3. Objective: Log-price SSE over theta = [k_p, k_c, u_max, I0]
obj_fun = @(theta) compute_log_sse_4p(theta, params, D_AI, D_C, W, p_actual);

% 4. Multi-start optimization
starts = [1.80, 0.50, 0.92, 0.11;
          2.50, 0.80, 0.90, 0.05;
          1.20, 0.20, 0.95, 0.15;
          4.00, 0.30, 0.88, 0.08];
options = optimset('TolX', 1e-6, 'TolFun', 1e-6, 'MaxFunEvals', 4000, 'MaxIter', 2000);

best_obj   = inf;
best_theta = nan(1, 4);
for i = 1:size(starts, 1)
    [theta_i, obj_i, ~, out_i] = fminsearch(obj_fun, starts(i,:), options);
    fprintf('Start %d -> k_p=%.4f, k_c=%.4f, u_max=%.4f, I0=%.4f | LogSSE=%.6f (%d evals)\n', ...
        i, theta_i(1), theta_i(2), theta_i(3), theta_i(4), obj_i, out_i.funcCount);
    if obj_i < best_obj
        best_obj   = obj_i;
        best_theta = theta_i;
    end
end

kp_opt   = best_theta(1);
kc_opt   = best_theta(2);
umax_opt = best_theta(3);
I0_opt   = best_theta(4);

% 5. Re-run model with best calibrated parameters
params.k_p   = kp_opt;
params.k_c   = kc_opt;
params.u_max = umax_opt;
params.I0    = I0_opt;
res          = run_dram_model(params, D_AI, D_C, W);
p_model      = res.p(1:T+1);

% 6. Fit metrics & comparison table
abs_err = abs(p_model - p_actual);
sse     = sum((p_model - p_actual).^2);
mape    = mean(abs_err(2:end) ./ p_actual(2:end)) * 100;

fprintf('\n=== Best 4-Parameter Calibration (1Q25-1Q27) ===\n');
fprintf('k_p   = %.4f\n', kp_opt);
fprintf('k_c   = %.4f\n', kc_opt);
fprintf('u_max = %.4f\n', umax_opt);
fprintf('I0    = %.4f\n', I0_opt);
fprintf('Raw SSE          = %.6f\n', sse);
fprintf('MAPE (2Q25-1Q27) = %.2f%%\n\n', mape);

CompTable = table(quarters, p_actual', p_model', abs_err', ...
    'VariableNames', {'Quarter','TrendForce_Index','Model_Index','Abs_Error'});
disp(CompTable);

% 7. Save & plot
if ~exist('results', 'dir'), mkdir('results'); end
save('results/calibrated_params.mat', 'kp_opt', 'kc_opt', 'umax_opt', 'I0_opt', 'params', 'D_AI', 'D_C', 'W');

c = plot_colors();

figure('Name', 'Joint Calibration vs TrendForce 1Q25-1Q27', 'Color', 'w');
plot(0:T, p_actual, 'o-', 'Color', c.trendforce, 'LineWidth', 2, ...
    'MarkerFaceColor', c.trendforce, 'DisplayName', 'TrendForce (Midpoint)');
hold on;
plot(0:T, p_model, 's-', 'Color', c.model, 'LineWidth', 2, ...
    'MarkerFaceColor', c.model, ...
    'DisplayName', sprintf('Model (k_p=%.2f, k_c=%.2f, u_{max}=%.2f, I_0=%.2f)', ...
    kp_opt, kc_opt, umax_opt, I0_opt));
xticks(0:T); xticklabels(quarters);
xlabel('Quarter'); ylabel('Normalized DRAM Price Index (1Q25 = 1.00)');
title('4-Parameter Calibration vs. TrendForce Prices (1Q25-1Q27)');
legend('Location', 'northwest'); grid on;

exportgraphics(gcf, 'results/fig01_calibration.png', 'Resolution', 300);

function err = compute_log_sse_4p(theta, params, D_AI, D_C, W, p_actual)
    k_p   = theta(1);
    k_c   = theta(2);
    u_max = theta(3);
    I0    = theta(4);

    % Physical bounds
    if k_p < 0 || k_c < 0 || u_max < 0.80 || u_max > 0.99 || I0 < 0 || I0 > params.h
        err = 1e9;
        return;
    end

    params.k_p   = k_p;
    params.k_c   = k_c;
    params.u_max = u_max;
    params.I0    = I0;

    res = run_dram_model(params, D_AI, D_C, W);
    if any(res.p <= 0) || any(~isfinite(res.p))
        err = 1e9;
        return;
    end
    err = sum((log(res.p) - log(p_actual)).^2);
end