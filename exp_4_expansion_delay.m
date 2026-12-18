%% exp_4_expansion_delay.m — Counterfactual Analysis: Expansion Delay (tau_P) [1Q25 - 1Q27]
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

% 2. Run Baseline + Parameter Scenarios (Short, Baseline, Long Delay)
tau_low   = max(0, params.tau_P - 1);
tau_high  = params.tau_P + 2;
tau_test  = [tau_low, params.tau_P, tau_high];
labels    = {sprintf('Short Delay (\\tau_P=%d Q)', tau_low), ...
             sprintf('Baseline (\\tau_P=%d Q)', params.tau_P), ...
             sprintf('Long Delay (\\tau_P=%d Q)', tau_high)};
colors_sc = {[0.18 0.62 0.34], [0.25 0.25 0.25], [0.85 0.33 0.10]};

res_sc = cell(1, length(tau_test));
for k = 1:length(tau_test)
    p_tmp       = params;
    p_tmp.tau_P = tau_test(k);
    res_sc{k}   = run_dram_model(p_tmp, D_AI_sim, D_C_sim, W_sim);
end

% 3. Sweep integer tau_P (0 to 6 quarters) for Objective J & Unmet Demand
tau_vals = 0:6;
n        = length(tau_vals);
J_vals   = zeros(1, n);
tot_UC   = zeros(1, n);
tot_UAI  = zeros(1, n);

for i = 1:n
    p_tmp       = params;
    p_tmp.tau_P = tau_vals(i);
    res_i       = run_dram_model(p_tmp, D_AI_sim, D_C_sim, W_sim);
    J_vals(i)   = res_i.J;
    tot_UC(i)   = sum(res_i.U_C);
    tot_UAI(i)  = sum(res_i.U_AI);
end

[~, best_i] = min(J_vals);

fprintf('=== Exp 4: Expansion Delay (tau_P) [1Q25-1Q27] ===\n');
for k = 1:length(tau_test)
    fprintf('%s | 1Q27 Price = %.3f | Peak p = %.3f | Peak G = %.3f | U_C = %.3f | U_AI = %.3f | J = %.3f\n', ...
        labels{k}, res_sc{k}.p(T_p), max(res_sc{k}.p), max(res_sc{k}.G(1:T_p)), ...
        sum(res_sc{k}.U_C), sum(res_sc{k}.U_AI), res_sc{k}.J);
end
fprintf('Optimal Sweep tau_P = %d quarters | Min J = %.3f\n', tau_vals(best_i), J_vals(best_i));

if ~exist('results', 'dir'), mkdir('results'); end

% =========================================================================
% 4. Export Individual Plots
% =========================================================================
fig1 = figure('Name', 'Exp 4a: Objective J', 'Color', 'w');
plot_obj_J(tau_vals, J_vals, best_i, params.tau_P, c);
exportgraphics(fig1, 'results/fig05a_exp_4_objective_J.png', 'Resolution', 300);

fig2 = figure('Name', 'Exp 4b: Unmet Demand', 'Color', 'w');
plot_unmet(tau_vals, tot_UC, tot_UAI, params.tau_P, c);
exportgraphics(fig2, 'results/fig05b_exp_4_unmet_demand.png', 'Resolution', 300);

fig3 = figure('Name', 'Exp 4c: Price Index', 'Color', 'w');
plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c);
exportgraphics(fig3, 'results/fig05c_exp_4_price_index.png', 'Resolution', 300);

fig4 = figure('Name', 'Exp 4d: Shortage Ratio', 'Color', 'w');
plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c);
exportgraphics(fig4, 'results/fig05d_exp_4_shortage_ratio.png', 'Resolution', 300);

% =========================================================================
% 5. Export Combined 2x2 Dashboard
% =========================================================================
fig_all = figure('Name', 'Exp 4: Expansion Delay (Combined) [1Q25-1Q27]', ...
    'Color', 'w', 'Position', [100 100 1120 760]);

subplot(2,2,1); plot_obj_J(tau_vals, J_vals, best_i, params.tau_P, c);
subplot(2,2,2); plot_unmet(tau_vals, tot_UC, tot_UAI, params.tau_P, c);
subplot(2,2,3); plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c);
subplot(2,2,4); plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c);

exportgraphics(fig_all, 'results/fig05_exp_4_expansion_delay_combined.png', 'Resolution', 300);

% =========================================================================
% Local Helper Functions
% =========================================================================
function plot_obj_J(tau_vals, J_vals, best_i, tau_base, c)
    y_min = min(J_vals);
    y_max = max(J_vals);
    if (y_max - y_min) < 1e-6
        y_pad = max(1.0, 0.05 * abs(y_min));
    else
        y_pad = 0.12 * (y_max - y_min);
    end
    yl = [y_min - y_pad, y_max + y_pad];

    plot(tau_vals, J_vals, 'o-', 'Color', c.model, 'LineWidth', 2.4, ...
        'MarkerFaceColor', c.model, 'DisplayName', 'Objective J');
    hold on;
    xline(tau_base, '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, ...
        'Label', sprintf('Baseline (%d Q)', tau_base), 'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');

    opt_x = tau_vals(best_i);
    opt_y = J_vals(best_i);
    plot(opt_x, opt_y, 'o', 'Color', c.trendforce, ...
        'MarkerFaceColor', c.trendforce, 'MarkerSize', 9, ...
        'DisplayName', sprintf('Min J (\\tau_P=%d Q, J=%.3f)', opt_x, opt_y));
    text(opt_x, opt_y + 0.04*(y_max - y_min + y_pad*0.1), ...
        sprintf('  Min J = %.3f', opt_y), ...
        'Color', c.trendforce, 'FontWeight', 'bold', 'FontSize', 9, ...
        'VerticalAlignment', 'bottom');

    ylim(yl);
    xticks(tau_vals);
    xlabel('\tau_P (Expansion Delay, Quarters)', 'FontWeight', 'bold');
    ylabel('Objective J (Lower is Better)', 'FontWeight', 'bold');
    title('Objective J vs. Expansion Delay \tau_P', 'FontWeight', 'bold');
    legend('Location', 'best'); grid on; box on;
end

function plot_unmet(tau_vals, tot_UC, tot_UAI, tau_base, c)
    plot(tau_vals, tot_UC, 'o-', 'Color', c.model, 'LineWidth', 2.2, ...
        'MarkerFaceColor', c.model, 'DisplayName', 'Total U_C (Consumer)');
    hold on;
    plot(tau_vals, tot_UAI, 's-', 'Color', c.trendforce, 'LineWidth', 2.2, ...
        'MarkerFaceColor', c.trendforce, 'DisplayName', 'Total U_{AI} (AI)');
    xline(tau_base, '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, ...
        'Label', sprintf('Baseline (%d Q)', tau_base), 'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');
    xticks(tau_vals);
    xlabel('\tau_P (Expansion Delay, Quarters)', 'FontWeight', 'bold');
    ylabel('Cumulative Unmet Demand', 'FontWeight', 'bold');
    title('Unmet Demand vs. Expansion Delay \tau_P', 'FontWeight', 'bold');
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