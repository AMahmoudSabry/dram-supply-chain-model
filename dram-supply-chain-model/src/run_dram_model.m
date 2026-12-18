function res = run_dram_model(params, D_AI, D_C, W)
% RUN_DRAM_MODEL Discrete-time quarterly DRAM supply-chain simulation.
%   Inputs:
%     params - struct from default_params()
%     D_AI   - 1xT vector of AI / data-center demand
%     D_C    - 1xT vector of consumer / non-AI demand
%     W      - 1xT vector of wafer supply (optional; reserved for wafer limit)
%   Output:
%     res    - struct with all state variables, flows, and summary metrics

    T = length(D_AI);

    % Preallocate arrays (MATLAB is 1-indexed, so t = 0 is index 1)
    P            = zeros(1, T + 1);  P(1) = params.P0;
    I            = zeros(1, T + 1);  I(1) = params.I0;
    p            = zeros(1, T + 1);  p(1) = params.p0;

    Q            = zeros(1, T);
    S            = zeros(1, T);
    X_AI         = zeros(1, T);
    X_C          = zeros(1, T);
    U_AI         = zeros(1, T);
    U_C          = zeros(1, T);
    O            = zeros(1, T);
    G            = zeros(1, T);
    dP           = zeros(1, T);
    alpha_prot_t = zeros(1, T);

    for t = 1:T
        % --- Block A: Supply ---
        Q(t) = params.y * params.m * params.u_max * P(t);
        S(t) = I(t) + Q(t);

        % --- Block B: Allocation (AI first, consumers get the rest) ---
        X_AI(t) = min(D_AI(t), params.alpha_max * S(t));
        X_C(t)  = min(D_C(t),  (1 - params.alpha_max) * S(t));
        U_AI(t) = max(0, D_AI(t) - X_AI(t));
        U_C(t)  = max(0, D_C(t)  - X_C(t));

        % --- Block C: Inventory & Overflow (Mass Balance) ---
        leftover = S(t) - X_AI(t) - X_C(t);
        if leftover > params.h
            O(t) = leftover - params.h;
        else
            O(t) = 0;
        end
        I(t+1) = I(t) + Q(t) - X_AI(t) - X_C(t) - O(t);

        % --- Block D: Market Feedback (Shortage, Price & Capacity) ---
        G(t)   = (D_AI(t) + D_C(t) - S(t)) / (D_AI(t) + D_C(t));
        p(t+1) = max(params.p_min, p(t) * exp(params.k_p * G(t)));

        if (t - params.tau_P) >= 1
            G_lag = G(t - params.tau_P);
        else
            G_lag = 0;   % Delay condition before tau_P
        end
        dP(t)  = params.k_c * P(t) * G_lag;
        P(t+1) = max(0, P(t) + dP(t));

        % --- Protective AI Cap per step ---
        if S(t) > D_C(t)
            alpha_prot_t(t) = 1 - (D_C(t) / S(t));
        else
            alpha_prot_t(t) = 0;
        end
    end

    alpha_prot     = min(alpha_prot_t);
    J              = sum(params.w_C * U_C + params.w_AI * U_AI + params.w_p * (p(1:T) - p(1)));
    unmet_AI_share = sum(U_AI) / max(eps, sum(D_AI));
    feasible_AI    = unmet_AI_share <= params.epsilon;

    % Pack outputs
    res.P              = P;
    res.I              = I;
    res.p              = p;
    res.Q              = Q;
    res.S              = S;
    res.X_AI           = X_AI;
    res.X_C            = X_C;
    res.U_AI           = U_AI;
    res.U_C            = U_C;
    res.O              = O;
    res.G              = G;
    res.dP             = dP;
    res.alpha_prot_t   = alpha_prot_t;
    res.alpha_prot     = alpha_prot;
    res.J              = J;
    res.unmet_AI_share = unmet_AI_share;
    res.feasible_AI    = feasible_AI;
end