%% exp_3_capacity_response.m — Counterfactual Analysis: Capacity Response (k_c) [1Q25 - 1Q27]
clear; clc; close all;
addpath('src');

% 1. Load calibrated parameters, TrendForce dataset & global colors
load('results/calibrated_params.mat', 'params', 'D_AI', 'D_C', 'W');
c = plot_colors();

tf_data  = readtable('data/trendforce_data.csv');
quarters = tf_data.quarter;             % 1Q25 .. 1Q27 (9 quarters)
p_tf     = tf_data.price_index';
T_p      = length(quarters);            % 9 points: 1Q25 .. 1Q27
t_p      = 0:T_p-1;

% Extend inputs by 1 step (holding 4Q26 flat) so G(t) also has a 1Q27 point
D_AI_sim = [D_AI, D_AI(end)];
D_C_sim  = [D_C,  D_C(end)];
W_sim    = [W,    W(end)];

% Implied TrendForce shortage ratio (8 transitions: 1Q25..4Q26)
G_tf   = (p_tf(2:end) ./ p_tf(1:end-1) - 1) / params.k_p;
t_G_tf = 0:length(G_tf)-1;

% 2. Run Baseline + Parameter Scenarios (Slow, Baseline, Fast Capacity Response)
kc_low    = params.k_c * 0.5;
kc_high   = params.k_c * 2.0;
kc_test   = [kc_low, params.k_c, kc_high];
labels    = {sprintf('Slow (k_c=%.3f)', kc_low), ...
             sprintf('Baseline (k_c=%.3f)', params.k_c), ...
             sprintf('Fast (k_c=%.3f)', kc_high)};
colors_sc = {[0.85 0.33 0.10], [0.25 0.25 0.25], c.model};

res_sc = cell(1, length(kc_test));
for k = 1:length(kc_test)
    p_tmp     = params;
    p_tmp.k_c = kc_test(k);
    res_sc{k} = run_dram_model(p_tmp, D_AI_sim, D_C_sim, W_sim);
end

% 3. Sweep k_c for Objective J & Unmet Demand trade-off
kc_vals = linspace(0, max(0.50, params.k_c * 3.0), 51);
n       = length(kc_vals);
J_vals  = zeros(1, n);
tot_UC  = zeros(1, n);
tot_UAI = zeros(1, n);

for i = 1:n
    p_tmp      = params;
    p_tmp.k_c  = kc_vals(i);
    res_i      = run_dram_model(p_tmp, D_AI_sim, D_C_sim, W_sim);
    J_vals(i)  = res_i.J;
    tot_UC(i)  = sum(res_i.U_C);
    tot_UAI(i) = sum(res_i.U_AI);
end

[~, best_i] = min(J_vals);

fprintf('=== Exp 3: Capacity Response (k_c) [1Q25-1Q27] ===\n');
for k = 1:length(kc_test)
    fprintf('%s | 1Q27 Price = %.3f | Peak p = %.3f | Peak G = %.3f | U_C = %.3f | U_AI = %.3f | J = %.3f\n', ...
        labels{k}, res_sc{k}.p(T_p), max(res_sc{k}.p), max(res_sc{k}.G(1:T_p)), ...
        sum(res_sc{k}.U_C), sum(res_sc{k}.U_AI), res_sc{k}.J);
end
fprintf('Optimal Sweep k_c = %.3f | Min J = %.3f\n', kc_vals(best_i), J_vals(best_i));

if ~exist('results', 'dir'), mkdir('results'); end

% =========================================================================
% 4. Export Individual Plots
% =========================================================================
fig1 = figure('Name', 'Exp 3a: Objective J', 'Color', 'w');
plot_obj_J(kc_vals, J_vals, best_i, params.k_c, c);
exportgraphics(fig1, 'results/fig04a_exp_3_objective_J.png', 'Resolution', 300);

fig2 = figure('Name', 'Exp 3b: Unmet Demand', 'Color', 'w');
plot_unmet(kc_vals, tot_UC, tot_UAI, params.k_c, c);
exportgraphics(fig2, 'results/fig04b_exp_3_unmet_demand.png', 'Resolution', 300);

fig3 = figure('Name', 'Exp 3c: Price Index', 'Color', 'w');
plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c);
exportgraphics(fig3, 'results/fig04c_exp_3_price_index.png', 'Resolution', 300);

fig4 = figure('Name', 'Exp 3d: Shortage Ratio', 'Color', 'w');
plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c);
exportgraphics(fig4, 'results/fig04d_exp_3_shortage_ratio.png', 'Resolution', 300);

% =========================================================================
% 5. Export Combined 2x2 Dashboard
% =========================================================================
fig_all = figure('Name', 'Exp 3: Capacity Response (Combined) [1Q25-1Q27]', ...
    'Color', 'w', 'Position', [100 100 1120 760]);

subplot(2,2,1); plot_obj_J(kc_vals, J_vals, best_i, params.k_c, c);
subplot(2,2,2); plot_unmet(kc_vals, tot_UC, tot_UAI, params.k_c, c);
subplot(2,2,3); plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c);
subplot(2,2,4); plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c);

exportgraphics(fig_all, 'results/fig04_exp_3_capacity_response_combined.png', 'Resolution', 300);

% =========================================================================
% Local Helper Functions
% =========================================================================
function plot_obj_J(kc_vals, J_vals, best_i, kc_base, c)
    y_min = min(J_vals);
    y_max = max(J_vals);
    if (y_max - y_min) < 1e-6
        y_pad = max(1.0, 0.05 * abs(y_min));
    else
        y_pad = 0.12 * (y_max - y_min);
    end
    yl = [y_min - y_pad, y_max + y_pad];

    plot(kc_vals, J_vals, '-', 'Color', c.model, 'LineWidth', 2.4, 'DisplayName', 'Objective J');
    hold on;
    xline(kc_base, '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, ...
        'Label', sprintf('Baseline (%.3f)', kc_base), 'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');

    opt_x = kc_vals(best_i);
    opt_y = J_vals(best_i);
    plot(opt_x, opt_y, 'o', 'Color', c.trendforce, ...
        'MarkerFaceColor', c.trendforce, 'MarkerSize', 9, ...
        'DisplayName', sprintf('Min J (k_c=%.3f, J=%.3f)', opt_x, opt_y));
    text(opt_x, opt_y + 0.04*(y_max - y_min + y_pad*0.1), ...
        sprintf('Min J = %.3f  ', opt_y), ...
        'Color', c.trendforce, 'FontWeight', 'bold', 'FontSize', 9, ...
        'HorizontalAlignment', 'right', ...
        'VerticalAlignment', 'bottom');

    ylim(yl);
    xlim([min(kc_vals), max(kc_vals) + 0.05*(max(kc_vals) - min(kc_vals))]);

    ylim(yl);
    xlim([min(kc_vals), max(kc_vals)]);
    xlabel('k_c (Capacity Response Rate)', 'FontWeight', 'bold');
    ylabel('Objective J (Lower is Better)', 'FontWeight', 'bold');
    title('Objective J vs. Capacity Response k_c', 'FontWeight', 'bold');
    legend('Location', 'best'); grid on; box on;
end

function plot_unmet(kc_vals, tot_UC, tot_UAI, kc_base, c)
    plot(kc_vals, tot_UC, '-', 'Color', c.model, 'LineWidth', 2.2, 'DisplayName', 'Total U_C (Consumer)');
    hold on;
    plot(kc_vals, tot_UAI, '-', 'Color', c.trendforce, 'LineWidth', 2.2, 'DisplayName', 'Total U_{AI} (AI)');
    xline(kc_base, '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, ...
        'Label', sprintf('Baseline (%.3f)', kc_base), 'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');
    xlabel('k_c (Capacity Response Rate)', 'FontWeight', 'bold');
    ylabel('Cumulative Unmet Demand', 'FontWeight', 'bold');
    title('Unmet Demand vs. Capacity Response k_c', 'FontWeight', 'bold');
    legend('Location', 'best'); grid on; box on;
end

function plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c)
    plot(t_p, p_tf, 'o-', 'Color', c.trendforce, 'LineWidth', 2.2, ...
        'MarkerFaceColor', c.trendforce, 'DisplayName', 'TrendForce Reference');
    hold on;
    styles = {'s-', '-', '^--'};
    for k = 1:length(res_sc)
        plot(t_p, res_sc{k}.p(1:T_p), styles{k}, 'Color', colors_sc{k}, ...
            'LineWidth', 1.9, 'DisplayName', labels{k});
    end
    xticks(t_p); xticklabels(quarters);
    xlabel('Quarter', 'FontWeight', 'bold');
    ylabel('Price Index p(t)', 'FontWeight', 'bold');
    title('Price Index p(t) [1Q25-1Q27]', 'FontWeight', 'bold');
    legend('Location', 'northwest'); grid on; box on;
end

function plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c)
yline(0, '--', 'Color', [0.25 0.25 0.25], 'LineWidth', 1.2, ...
    'Label', 'Balanced (G = 0)', ...
    'LabelHorizontalAlignment', 'left', ...
    'LabelVerticalAlignment', 'bottom', ...
    'HandleVisibility', 'off');
    hold on;
    plot(t_G_tf, G_tf, 'o-', 'Color', c.trendforce, 'LineWidth', 2.2, ...
        'MarkerFaceColor', c.trendforce, 'DisplayName', 'TrendForce Reference (Implied)');
    styles = {'s-', '-', '^--'};
    for k = 1:length(res_sc)
        plot(t_p, res_sc{k}.G(1:T_p), styles{k}, 'Color', colors_sc{k}, ...
            'LineWidth', 1.9, 'DisplayName', labels{k});
    end
    xticks(t_p); xticklabels(quarters);
    xlabel('Quarter', 'FontWeight', 'bold');
    ylabel('Shortage Ratio G(t)', 'FontWeight', 'bold');
    title('Shortage Ratio G(t) [1Q25-1Q27]', 'FontWeight', 'bold');
    legend('Location', 'southwest'); grid on; box on;
end