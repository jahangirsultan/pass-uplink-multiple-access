# Uplink Multiple Access for Near-Field Pinching-Antenna Systems

MATLAB code for the paper *Uplink Multiple Access for Near-Field Pinching-Antenna Systems: A Fair Comparison of
WDMA, NOMA and Generalized RSMA*.

The paper compares waveguide-division multiple access (WDMA), non-orthogonal multiple access (NOMA) and
generalized rate-splitting multiple access (RSMA) in the uplink of a near-field pinching-antenna system (PASS). Each
waveguide carries pinching antennas (PAs) whose positions are optimized.

All code is in the single file `MATLAB_code/PASS_uplink_all_in_one.m`. It reproduces every figure and table of the
numerical results of the paper (Figs. 3–12 and Tables 6–8) and checks Propositions 2–5 and Remark 1 numerically. All
user layouts are drawn from fixed seeds. A run with the default options therefore returns the values reported in the
paper.

## Repository contents

| Path | Content |
|---|---|
| `MATLAB_code/PASS_uplink_all_in_one.m` | Complete MATLAB code of the paper |
| `README.md` | This description |
| `.gitignore` | Keeps the output folders out of the repository |

## Requirements

* MATLAB R2022a or later (tested with R2024b)
* No additional toolbox

## Usage

Download the repository (**Code** and then **Download ZIP**) or only the file `MATLAB_code/PASS_uplink_all_in_one.m`.
Make the folder that holds the file the current folder in MATLAB and enter one of the commands below.

| Command | Result |
|---|---|
| `results = PASS_uplink_all_in_one();` | All experiments with the settings of the paper |
| `results = PASS_uplink_all_in_one('Quick',true);` | Short test run with few layouts |
| `results = PASS_uplink_all_in_one('Run',{'fig4','table6'});` | Selected experiments only |

## Structure of the file

The main function `PASS_uplink_all_in_one` runs the requested experiments in the order of the paper. The local
functions that follow it are grouped in sections, each opened by a `%% =====` header.

| Section | Content |
|---|---|
| Simulation settings and system parameters | Options of the run and the parameters of Table 5 |
| Fig. 3 to Table 8 | One function for each figure and table |
| Propositions 2–5 and Remark 1 | Numerical checks of the propositions and the remark |
| Channel model | User layouts, PA responses and feed channels |
| PA placement | Placement search of Algorithm 1 |
| Rates of the access schemes | Minimum-user rates of all access schemes |
| Statistics | Median ratio of the strongest to the weakest user energy, Wilson intervals of the outage probability and 95% confidence half-widths |
| Plotting and printing | Line styles, saving of the figures and printed tables |

The comments in the code give the equation numbers of the paper.

## Experiments

| Name | Paper | Function | Content |
|---|---|---|---|
| `fig3` | Fig. 3 | `figure03_convergence` | Convergence of the placement search |
| `fig4` | Fig. 4 | `figure04_minimum_rate` | Minimum-user rate of all access schemes against the transmit power |
| `fig5` | Fig. 5 | `figure05_sum_rate` | Sum spectral efficiency against the transmit power |
| `fig6` | Fig. 6 | `figure06_outage` | System outage probability against the transmit power and the target rate |
| `fig7` | Fig. 7 | `figure07_front_end` | Generalized RSMA with the optimized PASS, a uniform PASS and a fixed antenna array |
| `fig8` | Fig. 8 | `figure08_pa_count_and_correlation` | Minimum-user rate against the number of PAs per waveguide and the feed-domain correlation |
| `fig9` | Fig. 9 | `figure09_wdma_placement_and_sic` | WDMA on its own placement and the effect of residual successive interference cancellation (SIC) |
| `fig10` | Fig. 10 | `figure10_location_aware` | Low-complexity access rules against the exact optima |
| `fig11` | Fig. 11 | `figure11_scalability` | Minimum-user rate for 2 to 32 users and gap of the low-complexity rules |
| `fig12` | Fig. 12 | `figure12_placement_sensitivity` | Sensitivity to the placement grid step and to the starting geometry |
| `table6` | Table 6 | `table6_residual_sic` | Gain of two-sub-stream RSMA over NOMA with residual SIC |
| `table7` | Table 7 | `table7_access_refinement` | Rates on the common placement and after access-specific refinement |
| `table8` | Table 8 | `table8_placement_range` | Rates after the whole-waveguide search without and with access-specific refinement |
| `propositions` | Props. 2–5 and Remark 1 | `propositions_check` | Numerical checks of the propositions and the remark |

## Options

The options are passed to `PASS_uplink_all_in_one` as name-value pairs.

| Option | Default | Description |
|---|---|---|
| `Run` | all | Names of the experiments to run |
| `Quick` | `false` | Few layouts for a fast test with output in `results_quick/` |
| `Nmc` | 10,000 | Layouts per rate point |
| `NmcOutage` | 100,000 | Layouts for Fig. 6 |
| `NmcSIC` | 2,000 | Layouts for Table 6 |
| `NmcScale` | 10,000 | Layouts per point of Fig. 11 |
| `NetworkSizes` | 2, 4, 8, 12, 16, 24, 32 | Numbers of users in Fig. 11 |
| `NmcPlacement` | 1,000 | Layouts for Tables 7 and 8 and for the checks of the propositions |
| `SearchCycles` | 120 | Cycles of the whole-waveguide search of Table 8 |
| `Seed` | 7 | Seed of the main layouts |
| `MakePlots` | `true` | Draw and save the figures |
| `OutputDirectory` | `results` | Folder for the output, created next to the file |

## System parameters

The default values follow Table 5 of the paper. They are set in the local functions `systemParameters` and
`parseConfiguration`.

| Parameter | Symbol | Value |
|---|---|---|
| Carrier frequency | *f*<sub>c</sub> | 28 GHz |
| Speed of light | *c* | 2.998 × 10<sup>8</sup> m/s |
| Free-space wavelength | λ = *c*/*f*<sub>c</sub> | ≈ 10.7 mm |
| Effective refractive index of the waveguide | *n*<sub>eff</sub> | 1.4 |
| Guided wavelength | λ<sub>g</sub> = λ/*n*<sub>eff</sub> | ≈ 7.65 mm |
| Service area | *L* × *D* | 10 m × 10 m |
| Waveguide height | *H* | 3 m |
| Number of waveguides and feeds | *M* | 4 |
| Number of PAs per waveguide | *N* | 8 |
| Number of users | *K* | 4 |
| Position of waveguide *m* | *y*<sub>*m*</sub> | 1 + 8(*m* − 1)/(*M* − 1)&nbsp;m |
| Feed position | *x*<sub>f,*m*</sub> | 0 m |
| Total coupling power | *N*\|χ<sub>0</sub>\|<sup>2</sup> | 1 |
| Minimum PA spacing | Δ<sub>min</sub> | λ/2 ≈ 5.35 mm |
| In-waveguide loss | κ<sub>wg</sub> | 0.08 dB/m |
| Per-feed noise power | σ<sup>2</sup> | −90 dBm |
| Per-user transmit power | *P* | −35 dBm to 0 dBm in steps of 5 dB |
| Reference transmit power | *P* | −20 dBm |
| Outage target rate | *R*<sub>th</sub> | 1 bit/s/Hz |
| Placement grid step | – | λ/8 ≈ 1.34 mm |
| Candidate offsets | ν | −4, …, 4 grid steps |
| Largest number of placement updates | *T*<sub>max</sub> | 500 |
| User layouts per rate point | – | 10,000 |
| User layouts per outage point | – | 100,000 |

The following parameters are varied in single experiments only.

| Parameter | Symbol | Values | Used in |
|---|---|---|---|
| Number of PAs per waveguide | *N* | 2, 4, 6, 8 | Fig. 8(a) |
| Feed-domain correlation | ζ | 0 to 1 in steps of 0.05 | Fig. 8(b) |
| Residual-SIC factor | β | 0 to 0.2 | Fig. 9(b) and Table 6 |
| Number of users | *K* | 2, 4, 8, 12, 16, 24, 32 with *M* = *K* or *M* = 32 | Fig. 11 |

The signal-to-noise ratio (SNR) is γ = *P*/σ<sup>2</sup> as in the paper.

## Output

Each experiment writes its results to the output folder (`results/` by default).

| File | Content |
|---|---|
| `data/<name>.mat` | Values of the figure or table |
| `logs/<name>.txt` | Numbers printed during the run |
| `figures/figure<n>.png` and `figures/figure<n>.pdf` | Figure *n* of the paper |

The returned structure `results` holds the same values together with the configuration and the system parameters.

## Methods

* **PA placement (Algorithm 1).** `coordinateSearch` maximizes the weakest received energy *F*(**X**) of eq. (43)
  over the PA positions. The placement does not depend on the transmit power. Each set of layouts is therefore
  optimized once and used at every power.
* **Fair rates.** `fairRates` returns the minimum-user rate of time-division multiple access (TDMA), single-feed WDMA,
  all-feed minimum mean-square error (MMSE) WDMA, NOMA and generalized RSMA on a given channel. `rsmaTwoStream`
  gives the rate of two-sub-stream RSMA.
* **WDMA (Proposition 4).** `wdmaExhaustive` searches all feed assignments when there are at most 24 of them.
  Otherwise `wdmaBottleneck` finds the max-min assignment of eq. (79) by bisection over the rate matrix of eq. (78)
  with a bipartite matching test.
* **NOMA (Proposition 5).** Up to 8 users `nomaExact` finds the best SIC order of eq. (45) by a search over the
  subsets of decoded users. For larger networks `nomaSuccessive` decodes the users in the greedy order of eq. (81).
* **Generalized RSMA (Remark 1).** Up to 8 users `rsmaExact` computes the fair rate *t*\* of eq. (33) from the subset
  capacities of eq. (31). For larger networks `rsmaPolymatroid` computes it by the minimum-norm point with the bounds
  of eq. (85).
* **Checks.** The experiment `propositions` checks Propositions 2–5 on 1,000 layouts at seven transmit powers. It
  also confirms for 2, 4, 6 and 8 users that the solvers without enumeration give the same rates as the exhaustive
  searches. The run stops with an error if a check fails.
