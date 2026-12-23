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
| Simulation settings and system parameters | Options of the run, the parameters of Table 5, the common placement of the main layouts and the power sweep of Figs. 4, 5, 7 and 10 |
| Fig. 3 to Table 8 | One section with one function for each figure and table |
| Propositions 2–5 and Remark 1 | Numerical checks of the propositions and the remark |
| Channel model | User layouts, PA responses, feed channels, the fixed array and the correlated channels |
| PA placement | Algorithm 1 and the whole-waveguide search of Table 8 |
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
| `Run` | all | One experiment name or a cell array of names from the table above |
| `Quick` | `false` | Fast test with 500 layouts per rate point and fewer layouts in the other experiments. The output goes to `results_quick/` |
| `Nmc` | 10,000 | Layouts per rate point |
| `NmcOutage` | 100,000 | Layouts for Fig. 6 |
| `NmcSIC` | 2,000 | Layouts for Table 6 |
| `NmcScale` | 10,000 | Layouts per point of Fig. 11 |
| `NetworkSizes` | 2, 4, 8, 12, 16, 24, 32 | Numbers of users in Fig. 11 |
| `NmcPlacement` | 1,000 | Layouts for Tables 7 and 8 and for the checks of the propositions |
| `SearchCycles` | 120 | Cycles of the whole-waveguide search of Table 8 |
| `Seed` | 7 | Seed of the main layouts |
| `MakePlots` | `true` | Draw and save the figures |
| `OutputDirectory` | `results` | Folder for the output. The default folder is created next to the file |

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
| Per-user transmit power | *P* | −35 dBm to 0 dBm in steps of 5 dB (1 dB in Fig. 6) |
| Reference transmit power | *P* | −20 dBm |
| Outage target rate | *R*<sub>th</sub> | 1 bit/s/Hz |
| Placement grid step | – | λ/8 ≈ 1.34 mm |
| Candidate offsets | ν | −4, …, 4 grid steps |
| Largest number of placement updates | *T*<sub>max</sub> | 500 |
| User layouts per rate point | – | 10,000 |
| User layouts per outage point | – | 100,000 |

The following parameters take other values only in the experiments listed.

| Parameter | Symbol | Values | Used in |
|---|---|---|---|
| Outage target rate | *R*<sub>th</sub> | 0.1 bit/s/Hz to 3 bit/s/Hz in steps of 0.1 bit/s/Hz | Fig. 6(b) |
| Number of PAs per waveguide | *N* | 2, 4, 6, 8 | Fig. 8(a) |
| Feed-domain correlation | ζ | 0 to 1 in steps of 0.05 | Fig. 8(b) |
| Residual-SIC factor | β | 0, 0.03, 0.06, 0.10, 0.15, 0.20 | Fig. 9(b) |
| Number of users | *K* | 2, 4, 8, 12, 16, 24, 32 with *M* = *K* or *M* = 32 | Fig. 11 |
| Placement grid step | – | λ/2, λ/4, λ/8, λ/16, λ/32 | Fig. 12(a) |
| Number of starting placements | – | 1 to 7 | Fig. 12(b) |
| Residual-SIC factor | β | 0 to 0.2 in steps of 0.05 | Table 6 |
| Per-user transmit power | *P* | −20 dBm and −10 dBm | Table 6 |
| Per-user transmit power | *P* | −50 dBm to −10 dBm in steps of 10 dB | Table 7 |
| Per-user transmit power | *P* | −50 dBm to 0 dBm in steps of 10 dB | Table 8 |
| Per-user transmit power | *P* | −60 dBm to 0 dBm in steps of 10 dB | Checks of the propositions |

The signal-to-noise ratio (SNR) is γ = *P*/σ<sup>2</sup> as in the paper.

## Output

Each experiment writes its results to the output folder (`results/` by default).

| File | Content |
|---|---|
| `data/<name>.mat` | Values of the figure or table |
| `logs/<name>.txt` | Numbers printed during the run |
| `figures/figure<n>.png` and `figures/figure<n>.pdf` | Figure *n* of the paper |

Tables 6–8 and the checks of the propositions have no figure. No figure is saved when `MakePlots` is `false`. The
returned structure `results` has one field for each experiment that was run, with the same values as its `.mat` file.
Its fields `config` and `parameters` hold the options and the system parameters.

## Methods

The code follows the two stages of Section VII of the paper. Stage 1 places the PAs once for each user layout. Stage 2
finds the best access configuration of every scheme on the resulting channel. `snrLinear` converts the transmit power
in dBm to the SNR γ.

### Channel model

| Function | Paper | Method |
|---|---|---|
| `drawUsers` | Section VIII-A | Draws the *K* users independently and uniformly over the *L* × *D* service area from a fixed seed |
| `paResponses` | Eqs. (6)–(10) | Response *h*<sub>*k*,*m*,*n*</sub> of every PA to every user. It is the spherical wave from the user to the PA times the coupling coefficient χ<sub>0</sub> and the guided wave from the PA to the feed with the in-waveguide loss κ<sub>wg</sub> |
| `feedChannel` | Eq. (11) | Feed channel *g*<sub>*k*,*m*</sub> as the coherent sum of the responses of the *N* PAs on waveguide *m* |
| `fixedArrayChannel` | Eqs. (91)–(92) | One fixed antenna per feed at *x* = *L*/2 on the line of its waveguide. It is the front-end baseline of Fig. 7 |
| `correlatedChannel` | Eqs. (90), (93)–(95) | Builds channels with the correlation ζ between every pair of users and the norms of the original channels. It is used in Fig. 8(b) |

### Stage 1. PA placement

`coordinateSearch` implements Algorithm 1. It maximizes the weakest received energy *F*(**X**) of eq. (43) and starts
from the uniform placement of eq. (47).

* It visits the PAs one by one and finishes all PAs of one waveguide before it moves to the next.
* For the selected PA it tests the nine grid positions *x* + νλ/8 with ν = −4, …, 4 of eq. (48) that stay on the
  waveguide and keep the spacing Δ<sub>min</sub> to both neighbors.
* It moves the PA to the best of these positions only if *F* increases. *F* therefore never decreases (eq. (53)).
* A move changes the channel of one feed only, so each candidate costs *O*(*K*) operations and needs no matrix
  inversion.
* The search of a layout stops when no PA has moved in *MN* consecutive updates or after *T*<sub>max</sub> = 500
  updates. Fig. 11 raises *T*<sub>max</sub> to max(500, 125*M*) so that every network size gets the same number of
  cycles over the PAs.

The placement does not depend on the transmit power. Each set of layouts is therefore optimized once and used at every
power. Three experiments change the search.

* **Scheme-specific placement** (Fig. 9(a) and Tables 7–8, Section VII-D). `coordinateSearch` takes the fair rate of
  one scheme as the objective in place of *F*. Fig. 9(a) searches a placement for the single-feed WDMA rate from the
  uniform start. Tables 7 and 8 refine the common and the whole-waveguide placements for NOMA and generalized RSMA as in
  eq. (86). The run stops with an error if a refinement in Table 7 lowers a rate.
* **Whole-waveguide search** (Table 8). `waveguideSearch` adds 60 random positions anywhere on the waveguide to the nine
  grid positions of each update. A candidate must keep the spacing Δ<sub>min</sub> to every other PA of its waveguide.
  The search runs 120 cycles over all PAs and Algorithm 1 then finishes the placement. A further 60 cycles show how
  much more updates add.
* **Placement sensitivity** (Fig. 12). Fig. 12(a) sets the grid step to λ/*q* with *q* = 2, 4, 8, 16 and 32 and keeps
  the window of ±λ/2. Fig. 12(b) also starts Algorithm 1 from six random feasible placements (`randomPositions`) and
  keeps for each scheme the best start in each layout.

### Stage 2. Access configuration on a fixed channel

`stageRates` gives the rate of every user *k* for every set of other users that still interfere with it. The receiver
combines the *M* feeds by minimum mean-square error (MMSE) combining as in eqs. (22) and (25)–(26). Rank-one updates of
one *K* × *K* matrix give all these rates without a new matrix inversion. `fairRates` returns the minimum-user rate
*R*<sub>min</sub> of eq. (87) for the first five schemes below.

| Scheme | Function | Method | Paper |
|---|---|---|---|
| Time-division multiple access (TDMA) | `tdmaRates` | Each user transmits alone in 1/*K* of the time at power *KP*. The receiver combines the feeds by maximum-ratio combining | Eq. (57) |
| Single-feed WDMA | `wdmaExhaustive`, `wdmaBottleneck` | Each user is decoded on one feed of its own, and the signals of all other users on that feed are interference. *W*<sub>*k*,*m*</sub> is the rate of user *k* on feed *m*. When there are at most 24 feed assignments all of them are tested. Otherwise a bisection over the sorted *KM* entries of **W** with a bipartite matching test finds the max-min assignment exactly | Eqs. (17)–(18), (44), (78)–(79), Proposition 4 |
| All-feed MMSE WDMA | `wdmaAllFeed` | Each user is decoded by MMSE combining over all *M* feeds with all other users as interference | Eq. (25) |
| NOMA | `nomaExact`, `nomaSuccessive` | MMSE combining with SIC. Up to 8 users a dynamic program over the user subsets finds the best decoding order. For more users the next user decoded is the one with the smallest MMSE error in the error matrix of eq. (80). Proposition 5 shows that this greedy order is max-min optimal | Eqs. (26), (45), (80)–(81), Proposition 5 |
| Generalized RSMA | `rsmaExact`, `rsmaPolymatroid` | The fair rate *t*\* is the smallest value of *C*(*S*)/\|*S*\| over all nonempty user subsets *S*, where *C*(*S*) is the subset capacity. Up to 8 users all 2<sup>*K*</sup> − 1 subsets are evaluated. For more users Wolfe's minimum-norm-point method computes *t*\* between a lower and an upper bound. The run stops with an error if the two bounds differ by more than 10<sup>−7</sup> bit/s/Hz | Eqs. (31), (33), (85), Remark 1 |
| Two-sub-stream RSMA | `rsmaTwoStream` | Each user splits its message into two sub-streams that share its power, equally by default. The receiver decodes the first sub-streams of all users in one order and then the second sub-streams in the reverse order. The best of all *K*! orders is kept | Eqs. (37)–(40) |

The power sweep of Figs. 4, 5, 7 and 10 also checks the orderings of eq. (36) and Proposition 2 on every layout. The
run stops with an error if a rate exceeds its bound.

### Residual SIC

Fig. 9(b) and Table 6 assume that a fraction β of the power of each decoded signal remains as interference after SIC.
`stageRatesResidual` gives the stage rates of eq. (96), and `nomaExact` finds the best NOMA order on them.
`rsmaResidual` gives the generalized-RSMA bound of eqs. (97)–(98). `rsmaTwoStream` also takes β. Table 6 sets the share
of power on the first sub-stream to 0, 0.1, …, 1 and reports the equal split and the best split. A share of 0 is NOMA,
which the code checks.

### Low-complexity access rules

Figs. 10 and 11(c) compare the exact optima with rules that need less channel knowledge (Section VIII-L).

| Function | Rule |
|---|---|
| `distanceOrder` | NOMA decodes the users nearest-first by their horizontal distance to the center of the waveguide array |
| `wdmaStrongestFeed` | The users are taken in decreasing order of their strongest coupling \|*g*<sub>*k*,*m*</sub>\|, and each takes the best feed that is still free |
| `nomaRandomOrder` | NOMA with a random decoding order, averaged over 10 draws |

Fig. 10 also reports the farthest-first order on the common placement, the uniform PASS and the fixed array.

### Statistics

`confidence95` gives the 95% confidence half-width of an average rate (Figs. 4, 8 and 11). `wilsonInterval` gives the
95% Wilson interval of an outage probability (Fig. 6). `energyRatio` gives the median ratio of the strongest to the
weakest user energy (Section VIII-L).

### Checks

The experiment `propositions` tests the results of Section VII on 1,000 layouts at seven transmit powers from −60 dBm
to 0 dBm.

* No scheme exceeds generalized RSMA, and generalized RSMA does not exceed the ceiling log<sub>2</sub>(1 + γ*F*) of
  Proposition 2.
* The ratio of each fair rate to γ*F*/ln 2 is printed for Proposition 3.
* The matching of Proposition 4 and the greedy order of Proposition 5 give the exhaustive optima.
* For *K* = *M* = 2, 4, 6 and 8 on 10,000 layouts at −40 dBm, −20 dBm and 0 dBm the greedy NOMA order and the method
  of Remark 1 agree with the exhaustive searches. The matching of Proposition 4 is compared with all assignments up to
  *K* = 6.

The run stops with an error if any check fails.
