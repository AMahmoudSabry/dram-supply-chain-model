# DRAM Supply-Chain Mathematical Model (1Q25–1Q27)

A discrete-time, forward-calibrated supply-chain simulation model developed for the **MTHG102** modeling report. The model analyzes the 2025–2027 global DRAM shortage driven by AI infrastructure demand, fits four core structural parameters against normalized TrendForce contract price indices (`1Q25 = 1.000`), and evaluates four policy and structural mitigation levers.

---

## Model Overview

Each discrete time step $t$ represents one calendar quarter over a **9-quarter horizon** from **1Q25 ($t = 0$)** to **1Q27 ($t = 8$)**.

* **Available supply $S(t)$:** Opening inventory $I(t)$ plus usable fab output $Q(t)$, bounded by installed capacity and maximum utilization $u_{\max}$.
* **Sector allocation:** Total demand splits between AI/data-center demand $D_{AI}(t)$ and consumer demand $D_C(t)$, governed by the AI allocation cap $\alpha_{\max}$.
* **Shortage ratio $G(t)$:**
  $$G(t) = \frac{D(t) - S(t)}{D(t)}$$
  Values $G(t) > 0$ indicate a market shortage, $G(t) = 0$ indicates balance, and $G(t) < 0$ indicates oversupply.
* **Price & capacity feedback:** Contract price updates exponentially via $p(t+1) = p(t) \cdot \exp\!\bigl(k_p \cdot G(t)\bigr)$, while installed fab capacity expands after a discrete delay $\tau_P$ at rate $k_c$.
* **Objective function $J$:** Combines unmet demand and price-surge penalties across the horizon (**lower $J$ is better**).

---

## Calibrated Baseline Parameters

Four structural parameters were calibrated jointly against the normalized TrendForce midpoint price index (`1Q25 = 1.000`), holding policy parameters at their baseline values:

| Parameter | Symbol | Baseline Value | Role |
| :--- | :---: | :---: | :--- |
| Price sensitivity | $k_p$ | `1.50` | Strength of exponential price response to $G(t)$ *(calibrated)* |
| Capacity response rate | $k_c$ | `0.657` (`0.66`) | Speed of fab capacity expansion *(calibrated)* |
| Maximum fab utilization | $u_{\max}$ | `0.90` | Upper bound on usable capacity *(calibrated)* |
| Initial inventory | $I_0$ | `0.03` | Starting stock at `1Q25` *(calibrated)* |
| AI allocation cap | $\alpha_{\max}$ | `0.65` | Maximum share of supply allocated to AI |
| Inventory buffer ceiling | $h$ | `0.30` | Maximum storage/buffer capacity |
| Fab expansion delay | $\tau_P$ | `4 Q` | Discrete lead time for new capacity |
| Yield / multiplier / floor | $y, m, p_{\min}$ | `0.80, 1.25, 0.50` | Scaling and minimum price floor |

**Baseline Objective Score:** $J = 39.924$

---

## TrendForce Reference Dataset (1Q25–1Q27)

Normalized to `1Q25 = 1.000`:

| Quarter | $t$ | Status | QoQ Change (%) | Midpoint (%) | Price Index |
| :--- | :---: | :--- | :---: | :---: | :---: |
| **1Q25** | 0 | Actual | −13 to −8 | −10.5 | `1.000` |
| **2Q25** | 1 | Actual | +5 to +10 | 7.5 | `1.075` |
| **3Q25** | 2 | Estimate | +10 to +15 | 12.5 | `1.209` |
| **4Q25** | 3 | Actual | +45 to +50 | 47.5 | `1.784` |
| **1Q26** | 4 | Actual | +93 to +98 | 95.5 | `3.487` |
| **2Q26** | 5 | Actual | +58 to +63 | 60.5 | `5.597` |
| **3Q26** | 6 | Estimate | +13 to +18 | 15.5 | `6.465` |
| **4Q26** | 7 | Forecast | +10 to +15 | 12.5 | `7.273` |
| **1Q27** | 8 | Forecast | +3 to +8 | 5.5 | `7.673` |

---

## Controlled Experiments

Each lever is swept one at a time while holding all other parameters at their calibrated baseline:

| Experiment | Lever | Tested Range | Key Finding vs. Baseline ($J = 39.924$) |
| :--- | :---: | :---: | :--- |
| **2.1** | AI Allocation Cap ($\alpha_{\max}$) | `0.35 – 0.85` | Strict cap (`0.45`) eliminates consumer unmet demand ($U_C = 0$) and limits peak price to $\approx 4.39$ ($J \approx 23$), but shifts shortage to AI buyers ($U_{AI} \approx 2.03$). |
| **2.2** | Inventory Buffer ($h$) | `0.02 – 0.75` | Completely inactive ($J = 39.924$ flat) because demand exceeds supply continuously and excess stock never reaches the ceiling. |
| **2.3** | Capacity Growth ($k_c$) | `0.00 – 1.971` | Shrinks shortage for both sectors; $J$ drops to `28.437` at $k_c = 1.971$, but fast expansion (`1.314`) risks post-shortage oversupply ($G \approx -1.18$ in `1Q27`). |
| **2.4** | Expansion Delay ($\tau_P$) | `0 – 6 Q` | Strongest structural bottleneck: $J$ rises from `11.434` (`0 Q`) to $\approx 50.4$ (`6 Q`, `1Q27` price $> 12.50$). |

---

## Figures Included

* `dram_price_index_1Q25_1Q27.png` — TrendForce conventional DRAM contract price index (`1Q25 = 1.000`) with implied low–high band.
* `fig01_calibration.png` — 4-parameter forward calibration fit vs. TrendForce midpoint reference.
* **Experiment 1 ($\alpha_{\max}$):** `fig02a_exp_1_objective_J.png`, `fig02b_exp_1_unmet_demand.png`, `fig02c_exp_1_price_index.png`, `fig02d_exp_1_shortage_ratio.png`
* **Experiment 2 ($h$):** `fig03a_exp_2_objective_J.png`, `fig03b_exp_2_unmet_demand.png`, `fig03c_exp_2_price_index.png`, `fig03d_exp_2_shortage_ratio.png`
* **Experiment 3 ($k_c$):** `exp3a_obj_J.png`, `exp3b_unmet.png`, `exp3c_price.png`, `exp3d_shortage.png`
* **Experiment 4 ($\tau_P$):** `exp4a_obj_J.png`, `exp4b_unmet.png`, `exp4c_price.png`, `exp4d_shortage.png`

---

## Key Limitations

* **Price-independent demand:** Demand inputs do not contract during extreme price spikes (no demand destruction modeled).
* **Single representative index:** Conventional DRAM and HBM are aggregated into one supply pool and one normalized contract price index.
* **Forecast-horizon uncertainty:** `3Q26–1Q27` rely on TrendForce estimates/forecasts rather than realized prices.
* **Costless capacity response:** Fab expansion ignores capex cost, financing limits, and asymmetric ramp-down lead times.

---

## License & Citation

Developed for academic coursework (**MTHG102**). Market price reference series sourced from publicly disclosed **TrendForce** conventional DRAM contract price reports and forecasts (`1Q25–1Q27`).
