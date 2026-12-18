%% exp_1_allocation_cap.m — Counterfactual Analysis: AI Allocation Cap (alpha_max) [1Q25 - 1Q27]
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

% 2. Run Baseline + Parameter Scenarios (Strict Cap, Baseline, Loose Cap)
alpha_test = [0.45, params.alpha_max, 0.75];
labels     = {sprintf('Strict Cap (\\alpha_{max}=0.45)'), ...
              sprintf('Baseline (\\alpha_{max}=%.2f)', params.alpha_max), ...
              sprintf('Loose Cap (\\alpha_{max}=0.75)')};
colors_sc  = {[0.18 0.62 0.34], [0.25 0.25 0.25], c.model};

res_sc = cell(1, length(alpha_test));
for k = 1:length(alpha_test)
    p_tmp           = params;
    p_tmp.alpha_max = alpha_test(k);
    res_sc{k}       = run_dram_model(p_tmp, D_AI_sim, D_C_sim, W_sim);
end

% 3. Sweep alpha_max for Objective J & Unmet Demand trade-off
alpha_vals = linspace(0.35, 0.85, 51);
n          = length(alpha_vals);
J_vals     = zeros(1, n);
tot_UC     = zeros(1, n);
tot_UAI    = zeros(1, n);

for i = 1:n
    p_tmp           = params;
    p_tmp.alpha_max = alpha_vals(i);
    res_i           = run_dram_model(p_tmp, D_AI_sim, D_C_sim, W_sim);
    J_vals(i)       = res_i.J;
    tot_UC(i)       = sum(res_i.U_C);
    tot_UAI(i)      = sum(res_i.U_AI);
end

fprintf('=== Exp 1: AI Allocation Cap (alpha_max) [1Q25-1Q27] ===\n');
for k = 1:length(alpha_test)
    fprintf('%s | 1Q27 Price = %.3f | 1Q27 G = %.3f | U_C = %.3f | U_AI = %.3f | J = %.3f\n', ...
        labels{k}, res_sc{k}.p(T_p), res_sc{k}.G(T_p), ...
        sum(res_sc{k}.U_C), sum(res_sc{k}.U_AI), res_sc{k}.J);
end

if ~exist('results', 'dir'), mkdir('results'); end

% =========================================================================
% 4. Export Individual Plots
% =========================================================================
fig1 = figure('Name', 'Exp 1a: Objective J', 'Color', 'w');
plot_obj_J(alpha_vals, J_vals, params.alpha_max, c);
exportgraphics(fig1, 'results/fig02a_exp_1_objective_J.png', 'Resolution', 300);

fig2 = figure('Name', 'Exp 1b: Unmet Demand', 'Color', 'w');
plot_unmet(alpha_vals, tot_UC, tot_UAI, params.alpha_max, c);
exportgraphics(fig2, 'results/fig02b_exp_1_unmet_demand.png', 'Resolution', 300);

fig3 = figure('Name', 'Exp 1c: Price Index', 'Color', 'w');
plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c);
exportgraphics(fig3, 'results/fig02c_exp_1_price_index.png', 'Resolution', 300);

fig4 = figure('Name', 'Exp 1d: Shortage Ratio', 'Color', 'w');
plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c);
exportgraphics(fig4, 'results/fig02d_exp_1_shortage_ratio.png', 'Resolution', 300);

% =========================================================================
% 5. Export Combined 2x2 Dashboard
% =========================================================================
fig_all = figure('Name', 'Exp 1: AI Allocation Cap (Combined) [1Q25-1Q27]', ...
    'Color', 'w', 'Position', [100 100 1120 760]);

subplot(2,2,1); plot_obj_J(alpha_vals, J_vals, params.alpha_max, c);
subplot(2,2,2); plot_unmet(alpha_vals, tot_UC, tot_UAI, params.alpha_max, c);
subplot(2,2,3); plot_price_scenarios(t_p, p_tf, res_sc, labels, colors_sc, quarters, T_p, c);
subplot(2,2,4); plot_shortage_scenarios(t_p, t_G_tf, G_tf, res_sc, labels, colors_sc, quarters, T_p, c);

exportgraphics(fig_all, 'results/fig02_exp_1_allocation_cap_combined.png', 'Resolution', 300);

% =========================================================================
% Local Helper Functions
% =========================================================================
function plot_obj_J(alpha_vals, J_vals, alpha_base, c)
    plot(alpha_vals, J_vals, '-', 'Color', c.model, 'LineWidth', 2.4, 'DisplayName', 'Objective J');
    hold on;
    xline(alpha_base, '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, ...
        'Label', sprintf('Baseline (%.2f)', alpha_base), 'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');
    xlabel('\alpha_{max} (AI Allocation Cap)', 'FontWeight', 'bold');
    ylabel('Objective J (Lower is Better)', 'FontWeight', 'bold');
    title('Objective J vs. \alpha_{max}', 'FontWeight', 'bold');
    legend('Location', 'best'); grid on; box on;
end

function plot_unmet(alpha_vals, tot_UC, tot_UAI, alpha_base, c)
    plot(alpha_vals, tot_UC, '-', 'Color', c.model, 'LineWidth', 2.2, 'DisplayName', 'Total U_C (Consumer)');
    hold on;
    plot(alpha_vals, tot_UAI, '-', 'Color', c.trendforce, 'LineWidth', 2.2, 'DisplayName', 'Total U_{AI} (AI)');
    xline(alpha_base, '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, ...
        'Label', sprintf('Baseline (%.2f)', alpha_base), 'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');
    xlabel('\alpha_{max} (AI Allocation Cap)', 'FontWeight', 'bold');
    ylabel('Cumulative Unmet Demand', 'FontWeight', 'bold');
    title('Unmet Demand Trade-off (U_C vs. U_{AI})', 'FontWeight', 'bold');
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