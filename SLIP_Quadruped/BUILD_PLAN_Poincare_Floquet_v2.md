# Build Plan — Apex Poincaré Section & Floquet v2 (SLIP Quadruped)

> Note (2026-11-30): `5_Validation` and `_scratch_poincare_checks` were removed after the GUI restructure (user decision); the tests and checks named below are no longer in the repository.

*Created 2026-11-28. This file is the working instruction for the rebuild. Update the progress log (§9) as phases land.*

---

## 0. Locked decisions

| # | Decision |
|---|---|
| D1 | **Canonical apex rule = Option 2** (gait-taxonomy rule): BD2-type orbits → apex of largest pitch rate; all other orbits → highest apex. Ties → apex followed soonest by a back-left (BL) touchdown. |
| D2 | **Two layers.** A *local* oriented apex section is used inside root solving, continuation and the FDM. The *canonical* rule is applied only outside the Newton loop (after a solve, when saving, for plotting/de-duplication). |
| D3 | Continuation **tracks one local section** (no re-selection each step). It changes chart only when the section becomes irregular (§1.6). Stored branches are canonicalized at save time. |
| D4 | Style = features (1)–(4): flat single-file functions, `PascalCase_Quadruped_v2` names (helpers in `4_Solution_Management` keep that folder's unsuffixed style), local helpers grouped under `%%` headings, `results` = 29×N, solver options via `optimset`, GUI hooks via `runOptions.Callbacks`, saving with `save(file,'-struct',S)` and a numeric `results` variable. No packages, no SHA/artifact workflow. |
| D5 | Dynamics core `Quadrupedal_ZeroFun_v2.m` is **not redesigned**. Only change: the timing early-exit bug (line 791, `r0(1:8)` → `r0(1:9)`). |
| D6 | New Floquet code lives in `3_Numerical_Search/2_Floquet_Algorithm/` (the folder was `3_Numerical_Continuation` until the GUI-structure build renamed it). The legacy folder `2_Floquet_Analysis_v2/` stays untouched and is used only as a numerical reference for parity tests; it is removed from the GUI path in Phase 5. |
| D7 | Original data are never overwritten. Canonicalized data go to new folders. |

---

## 1. Mathematical specification

### 1.1 Objects
* Model state $X\in\mathbb R^{13}$ (`results(1:13)`; horizontal position removed by translation symmetry), event times $E\in\mathbb R^9$ (`results(14:22)`, $E_9=T$ the stride period), parameters $p\in\mathbb R^7$ (`results(23:29)`). A stored solution is $Z=[X;E]$.
* $\varphi_t$ = hybrid flow of `Quadrupedal_ZeroFun_v2`. A periodic orbit $\Gamma$ is a solution with all 8 leg events in one stride and $\varphi_T(X)=X$ (13 closure equations).
* **Equivalence.** $(Z_1,p)\sim(Z_2,p)$ iff there is $\theta\in[0,T)$ with $X_2=\varphi_\theta(X_1)$ and $E_{2,i}\equiv E_{1,i}-\theta \pmod T$, $i=1..8$, $E_{2,9}=E_{1,9}$. Each equivalence class is one physical orbit; the road map must show one representative per class.

### 1.2 Apexes and regularity
* Height along the orbit $h(t)=y(\varphi_t X)$. Leg forces vanish at touchdown and liftoff (the leg is at rest length $l$), hence $\ddot y$ is continuous and $h\in C^2$.
* **Apex set** $\mathcal A(\Gamma)=\{t\in[0,T):\ \dot h(t)=0,\ \ddot h(t)<0\}$ (finite under non-degeneracy).
* **Regular apex** $t_a\in\mathcal A$ satisfies
  * (R1) transversality $\ddot y(t_a)\le-\varepsilon_{\rm trans}$, default $\varepsilon_{\rm trans}=10^{-2}$;
  * (R2) event separation $\min_i |t_a-E_i|_{T}\ge\delta_{\rm ev}T$, default $\delta_{\rm ev}=10^{-4}$ ($|\cdot|_T$ = circular distance).
  (R1) makes the section crossing time a smooth function of the state ($\partial t/\partial q\propto1/|\ddot y|$). (R2) keeps the apex strictly inside one contact mode, so leg-state resets at touchdown/liftoff do not occur at the section.
* Road-map baseline: with these defaults, 10/17,760 canonical apexes fail (R1) and 30/17,760 fail (R2); all are in BD2 families.

### 1.3 Canonical representative (Option 2)
* **Regime** $\rho(\Gamma)$ from the existing taxonomy: `[~,abbr] = Gait_Identification(Z)`; BD2-type iff `abbr` contains `'2'` (i.e. `MidstanceDiff`$\in(0.3,0.7)$ on an asymmetric gait). Phase-invariant (depends only on relative event timing).
* **Key** $\kappa(t_a)=\dot\varphi(t_a)$ if BD2-type, $\kappa(t_a)=y(t_a)$ otherwise.
* **Canonical apex** $t^\star=\arg\max_{t_a\in\mathcal A(\Gamma)}\kappa(t_a)$. Values within `TieTolerance` (default $10^{-8}$) are ties; break ties by the smallest $\big((E_{\rm BL,TD}-t_a)\bmod T\big)$. This breaks left–right symmetric ties (trot, pace), where all body states coincide.
* **Canonical solution** $Z^\star=\big[X(t^\star);\ (E_{1:8}-t^\star)\bmod T;\ T\big]$, then `EventTimingRegulation`, then a Newton polish with the unchanged residual `Quadrupedal_ZeroFun_v2(Z,p,'skipSolve')`.
* Selection is a function of the orbit only, so each class has exactly one canonical point. It is generally discontinuous along a branch at isolated points (regime flips, key exchanges). Road-map baseline: 0 switches on all BD1 files and on B2/F2_L/H2_H/H2_L; 1 on F2_H; 1 on G2_G; 7 on G2_E.

### 1.4 Local section, stride map and Floquet coordinates
* For a regular apex point $X_a$ take a small neighbourhood $U$ and $\Sigma_{\rm loc}=\{\dot y=0\}\cap U$. The first return to $\Sigma_{\rm loc}$ is one full stride; call it $P$.
* Section coordinates $q=X([1\,2\,4{:}13])\in\mathbb R^{12}$ ($\dot y$ removed).
* **Structural rank 8 (verified).** Every leg touches down once per stride; at touchdown its angle is fixed by ground contact and its rate is reset, and a stance leg's rate is reset again at liftoff. A swing leg's $(\alpha,\dot\alpha)$ therefore reach the return only through its touchdown time, and a stance leg's $\dot\alpha$ not at all. Hence $\operatorname{rank}DP=12-4=8$ at **every** apex (not $12-n_s$). Confirmed on the legacy viewer datasets: all 212 `BD1_20_2_FG` matrices (flight apexes, $n_s=0$) have exactly four singular values ≈1e-9, the eighth is ≥2e-2.
* **Physical Floquet matrix.** The image of $P$ is invariant, so the FDM returns $M=U^\top M_{12}U$ ($8\times8$), $U$ = the 8 leading left singular vectors of the 12×12 finite-difference matrix $M_{12}$. Its eigenvalues are exactly the nonzero multipliers; the 4 structural zeros are removed. Acceptance requires the gap $\sigma_9/\sigma_8\le10^{-3}$. Stance-leg rate columns of $M_{12}$ are exactly zero and are not computed.
* **Invariance.** For two regular apexes $a,b$ of $\Gamma$, $P_b=\Pi_{ab}\circ P_a\circ\Pi_{ab}^{-1}$ with $\Pi_{ab}$ the flow transport $\Sigma_a\to\Sigma_b$. Nonzero multipliers are identical; eigenvectors map by $D\Pi_{ab}$. Choice of apex never creates, moves or removes a bifurcation.

### 1.5 Energy
$H=\tfrac12(\dot x^2+\dot y^2)+\tfrac12J\dot\varphi^2+y+\sum_{\rm stance}\tfrac12k_i(l-\ell_i)^2$ is conserved (stride drift ≤ 4e-11 on the road map). It cannot select an apex. Between two flight apexes, $y_1-y_2=\tfrac12(\dot x_2^2-\dot x_1^2)+\tfrac12J(\dot\varphi_2^2-\dot\varphi_1^2)$. $(p,T,H)$ is a cheap first screen for equivalence.

### 1.6 Chart changes along a branch
A continuation step keeps the current local section while (R1) and (R2) hold. If either fails at the newest accepted point, choose a regular apex of that orbit (canonical one if regular, otherwise the regular apex nearest in BL-relative phase), rephase **the last two accepted points** to that apex, rebuild the lifted secant and continue. Log the index. The orbit sequence is unchanged; only coordinates change.

---

## 2. Verified baseline (road map `P2_All_Common_Quadrupedal_Gaits/0_Road_Map`)
* BD2 `_G`/`_E` files are the same orbit families at different start points; they cover different parts (e.g. `H2_L_E` reaches T = 2.088 vs `H2_L_G` 1.909) — merge, do not delete.
* Stored starts that are height minima ($\dot y=0,\ \ddot y>0$): `G2_E` 2602/2602, `F2_H_E` 1728/3979, `F2_H_G` 1424/2254, `H2_H_E` 796/1114, `F2_L_E` 352/566, `G2_G` 369/1614.
* `BD1_10_20_2_BE`: 130/466 starts are off-section ($|\dot y|\approx0.083$) but are valid periodic orbits.
* Up to 3 downward apexes per stride on BD1, up to 4 on F2_H.
* Bug: `EnforceEventTimingQuad` exits early on `r0(1:8)` while solving `r(1:9)`; a wrong `tAPEX` alone is accepted.
* **Current road map (2026-11-29): `0_Road_Map_v2_Canonical`** = `0_Road_Map` + the guarded reruns of F2_H, G2, H2_H in both directions (`BD2_20_2_<fam>_R.mat`, lowest priority), canonicalized. 24 files, 8,854 columns; the reruns add 1,273 F2_H orbits (dx 1.55–25.0) and 353 H2_H orbits (dx 3.16 → 0); G2 adds none. Phase-0 checks 8/8 on it. `0_Road_Map_Canonical` is kept for comparison.

---

## 3. File map

| Phase | File | Location | Public signature |
|---|---|---|---|
| 0 | `Quadrupedal_ZeroFun_v2.m` (1-line fix) | `1_Dynamic_Frameworks/v2` | unchanged |
| 0 | `ApexStructure.m` | `4_Solution_Management` | `[apex, stride] = ApexStructure(Z, Para, stride, tol)` |
| 0 | `PoincareSectionRegulation.m` | `4_Solution_Management` | `[results, info] = PoincareSectionRegulation(results, regOPTS)` |
| 0 | `OrbitSignature.m` | `4_Solution_Management` | `sig = OrbitSignature(results)` |
| 0 | `RegulateBranchFolder.m` | `4_Solution_Management` | `report = RegulateBranchFolder(srcFolder, dstFolder, regOPTS)` |
| 0 | `Test_PoincareSection_v2.m` | `5_Validation` | `T = Test_PoincareSection_v2()` |
| 1 | GUI Solve tab hook, continuation section guard + save-time canonicalization | `SLIP_Quadruped_GUI.m`, `NumericalContinuation1D_Quadruped_v2.m` | existing |
| 2 | `PoincareMap_Quadruped_v2.m` | `3_Numerical_Search/2_Floquet_Algorithm` | `[q_return, info] = PoincareMap_Quadruped_v2(Z, Para, fdmOPTS)` |
| 2 | `FiniteDifferenceMethod_Quadruped_v2.m` | same | `[M, lambda, V, info] = FiniteDifferenceMethod_Quadruped_v2(Z, Para, fdmOPTS)` |
| 2 | `Test_Floquet_v2.m` | `5_Validation` | `T = Test_Floquet_v2(level)` |
| 3 | `FloquetAnalysis_Quadruped_v2.m` | `2_Floquet_Algorithm` | `[floquet_results, flags, info] = FloquetAnalysis_Quadruped_v2(results, indices, fdmOPTS, runOptions)` |
| 4 | `CriticalOrbitRefinement_Quadruped_v2.m` | `2_Floquet_Algorithm` | `[Z_c, info] = CriticalOrbitRefinement_Quadruped_v2(results, bifurcation, fdmOPTS, numOPTS, refineOPTS)` |
| 4 | `Test_BranchSwitching_v2.m` | `5_Validation` | `T = Test_BranchSwitching_v2()` |
| 3/4 | `Test_BifurcationStructure_v2.m` | `5_Validation` | `T = Test_BifurcationStructure_v2(floquetFolder, only, stage, options)` |
| 4 | `BranchSwitching_Quadruped_v2.m` | `2_Floquet_Algorithm` | `[X1, X2, Para, info] = BranchSwitching_Quadruped_v2(Z_c, Para, bifurcation, Radius, numOPTS, switchOptions)` |
| 5 | `SLIP_Floquet_Quad.m` | `2_Graphic_ToolBox/3_Floquet` (see `BUILD_PLAN_GUI_Structure.md`) | `obj = SLIP_Floquet_Quad(unitAxes, traceAxes, options)`; `setData(F, count)`, `update(index)`, `clear(message)`, `setAxisMode(mode)` (`OutputCLASS` subclass) |
| 5 | `SLIP_FloquetTab_Quad.m` | same | `tab = SLIP_FloquetTab_Quad(parentTab, host, speed)` (handle class: the Floquet tab) |
| 5 | `BranchFloquetFiles.m` | `2_Floquet_Algorithm` | `files = BranchFloquetFiles(dataFolder, datasetName)` |
| 5 | Floquet tab, shared player, removed-solution fix, path cleanup | `SLIP_Quadruped_GUI.m` | `[fig, api] = SLIP_Quadruped_GUI('Visible', 'off')` (no outputs: unchanged) |
| 5 | `Test_FloquetTab_v2.m` | `5_Validation` | `T = Test_FloquetTab_v2(options)` |
| 6 | README sections, legacy retirement (user decision) | — | — |

---

## 4. Interfaces

### 4.1 `ApexStructure(Z, Para, stride, tol)`
Integrates one stride with `'skipSolve'` (or reuses `stride` = struct `T,Y,P,GRFs`). Detects every $\dot y$ sign change $+\to-$ inside smooth segments (segments are separated by the duplicated rows written at events), refines the root of the cubic Hermite interpolant of $\dot y$ (slopes $\ddot y$), and interpolates the full state by a spline within the segment. The stored start counts as an apex if $|\dot y(0)|\le10^{-8}$ and $\ddot y(0)<0$.
`tol = [TransversalityTol EventGapTol]` (default `[1e-2 1e-4]`).
`apex(k)` fields: `t, phase, phase_to_BL_TD, y, dphi, ddy, state (13×1), Z (22×1 rephased candidate), contact (1×4), n_stance, event_gap, R1, R2, regular, is_start`.
`stride` fields: `T, Y, P, GRFs, residual, energy, energy_drift`.

### 4.2 `PoincareSectionRegulation(results, regOPTS)`
Per column: `ApexStructure` → regime → canonical apex (§1.3) → if not the start: rephase, `EventTimingRegulation`, polish → write back. The polish is a chord Newton on the unchanged residual: finite-difference Jacobian reused along the branch, minimum-norm SVD steps (singular values below 1e-8·max dropped) so the point does not drift along its one-parameter family. This replaces `fsolve` here because one Jacobian serves many columns (≈0.3 s for the first moved column, a few strides for the next). `regOPTS` defaults:

| Field | Default | Meaning |
|---|---|---|
| `Rule` | `'option2'` | also `'highest'`, `'target'` (apex nearest `TargetPhaseBL`, used by continuation) |
| `TargetPhaseBL` | `[]` | BL-relative phase to follow (rule `'target'`) |
| `TieTolerance` | `1e-8` | tie threshold on the key |
| `TransversalityTol` | `1e-2` | $\varepsilon_{\rm trans}$ |
| `EventGapTol` | `1e-4` | $\delta_{\rm ev}$ (fraction of T) |
| `Polish` | `true` | Newton polish after rephasing |
| `PolishTolerance` | `1e-12` | Newton target (inf-norm residual) |
| `MaxNewtonIterations` | `8` | per column |
| `AcceptResidual` | `1e-9` | polished residual acceptance |
| `Verbose` | `false` | command-window report |

`info(j)` fields: `rule, regime, abbr, n_apex, chosen, shifted, theta, regular, residual_before, residual_after, polish_drift, apex` (compact table).

### 4.3 `OrbitSignature(results)`
Phase-invariant, smooth signature per column (23 rows): `[Para(7); log T; log H; cos, sin of the 7 event phases relative to BL touchdown]`. Model states at an event are avoided because they jump when two events nearly coincide. Equivalence screening: same `Para`, then distance to the other branch's signature polyline (same orbit ≤ 5e-4, different ≥ 9e-3 on the road map; tolerance 3e-3).

### 4.4 `RegulateBranchFolder(src, dst, regOPTS)`
Canonicalizes every `.mat` with `results`. Files sharing `Para` are de-duplicated with priority **BD1 > `*_G` > others**: a column whose orbit already lies on a higher-priority branch is removed. Remaining columns keep their order; if removal splits a file, each contiguous run is saved separately (`<name>_seg<k>.mat`) so plots never bridge gaps. Each output file contains `results`, `section_info`, `source_file`. A summary `regulation_report.csv` is written to `dst`.

### 4.5 Continuation guard and Solve-tab hook (Phase 1)
`NumericalContinuation1D_Quadruped_v2` — new `runOptions`: `SectionGuard` (default `true`), `CanonicalizeOnSave` (default `true`), `SectionTolerance` (default `[1e-2 2e-3]` = [$|\ddot y|$ at the tracked point, event clearance / T]).
* **What is tracked.** One zero of $\dot y$ of the orbits (a *chart*): an apex whenever one is usable, a height minimum ($\ddot y>0$) only where no apex is. Both are transversal sections of the flow, so inside a chart the coordinates of consecutive orbits form a smooth curve and the coordinate order is the orbit order (implicit function theorem, $\partial_t\dot y=\ddot y\neq0$). Stored results are always written at the canonical apex at the end (below).
* **Seeds.** Seed 1 is kept if its start is an apex with $\ddot y\le-10^{-2}$ and no event within the clearance; otherwise it is moved to the canonical apex if usable, else the nearest usable apex, else a height minimum. Seed 2 is moved to the same sheet (phase within 0.05 of a stride, same kind) or the run stops with an error.
* **Each corrector result** is rejected (radius halved, retried) if its BL-relative start phase jumped by more than $\max(0.05, 0.5\,r)$ (it converged at another zero of $\dot y$), or if $\ddot y$ at its start changed sign (it slid through $\ddot y=0$, which reverses the orbit order).
* **Each accepted point**: R1 $|\ddot y|\ge10^{-2}$ (sign kept) and R2 no event within $2\cdot10^{-3}T$, now and **one predictor step ahead** (linear extrapolation from the previous point of the chart, scaled by next predictor radius / last step). Computed from the stride itself, so high-speed points accepted at 1e-6 are not misread.
  * R1 failing (the tracked point is about to merge with its neighbouring zero of $\dot y$ and disappear): chart change required.
  * R2 failing (an event is about to reach the tracked point; there that leg's stored rate jumps between its swing and stance value and the residual is ill-conditioned): chart change if a point clear of events exists; otherwise the event crosses in place, the predictor either applying the leg reset (far side) or reflecting the event time (the family turns back there), whichever the corrector converges from.
* **Chart change.** Candidates: the other zeros of $\dot y$ of the newest orbit, usable now and one step ahead. Preference: apexes clear of events (canonical first, else nearest in BL-relative phase), height minima clear of events, then usable apexes, usable minima. The trailing points of the current chart (up to three) are rewritten there (`PoincareSectionRegulation`, rule `'target'`, `IncludeHeightMinima`) and polished; each must be of the right kind, on the target sheet and within the continuation acceptance rule (1e-9 below dx 15, 1e-6 above); at least two must succeed. This is the only place where tracked coordinates jump. A height minimum always exists, so a required change always has a candidate.
* **Chart-aware geometry.** Each column carries a chart id (`info.section_chart`). Turning angle, radius control and the sharp-turn stop use only the trailing run of the current chart. The revisit (closed-component) test skips segments that straddle a chart change and compares segments of another chart after rewriting the newest two orbits at that chart's point (nearest in BL-relative phase). Lifted coordinates subtract leg resets of in-place event crossings (`lift_offset`), so the secant stays continuous.
* **Output.** With `CanonicalizeOnSave`, `results` holds every column at its canonical apex; `info.results_tracked` keeps the tracked columns; `info.section_info`, `info.section_chart_changes` (column, reason, kind, phases), `info.section_event_crossings`, `info.section_guard`.
* `CoupletChangeGraceSteps` (default `0`): the leg-pairing (couplet) change stop is ignored for the first k steps. Branch switching needs it: seeds next to a multi-gait point have nearly coincident events, so the pairing read from them is not yet settled.
* With the guard on and no chart change, tracked columns are bit-identical to the code before Phase 1 (V1.1). Both GUI paths (1D, Parameter Varying) and the 2D scan use the defaults.
* `ApexStructure` has a third output (height minima, same fields; R1 reads $\ddot y\ge$ tol); `PoincareSectionRegulation` has `IncludeHeightMinima` (rule `'target'` only). Phase-0/2/3 tests unchanged after this (8/8, 3/3, 2/2).

`SLIP_Quadruped_GUI.m` — Solve tab: after a converged solve the solution is moved to its canonical apex (`CanonicalApexSolutionGUI` → `PoincareSectionRegulation`) and the residual recomputed; the info label shows a `Section:` line (canonical / moved by θ/T, apex rule, irregular flag); `Save Solved Solution` also writes `section_info`. The 1D status message reports the number of chart changes.

### 4.6 FDM (Phase 2)
* Map: solve the 9 timing equations `r(1:9)` of `Quadrupedal_ZeroFun_v2(...,'skipSolve')` for $E$ with LM (`TolFun=1e-14`, warm start at base $E^\star$, `Display='off'`), accept if $\|r_{1:9}\|_\infty\le10^{-10}$; integrate once; return $q_f$ of the apex state. No `evalc`, no `EnforceEventTimingQuad`.
* Map timing solve: Newton with the base timing Jacobian reused (chord), ≈2–3 strides per perturbed map instead of ≈50 with `fsolve`.
* Perturb the 12 section coordinates except stance-leg rates (exact zero columns); scaled central differences at levels `1e-6·[4 2 1]`; reject on base residual, timing failure, transversality, event-gap, topology change (order may change only inside a cluster of simultaneous events), non-convergence (5e-3), forward/backward mismatch (5e-3) or a missing rank-8 gap.
* Output `M` is 8×8 on the image of the return map; `V` (12×8) gives eigenvectors in section coordinates; `info.M12` keeps the full matrix.

### 4.7 Refinement and branch switching (Phase 4)
`CriticalOrbitRefinement_Quadruped_v2(results, bifurcation, fdmOPTS, numOPTS, refineOPTS)` — input: a branch and one detection of `FloquetAnalysis_Quadruped_v2` (`type`, `columns`, `mode`, `multiplier`).
* Orbits inside the bracket: anchor $A(s)=Z_a+s(Z_b-Z_a)$, $s\in[0,1]$, corrected with the periodic residual plus the scaled hyperplane through $A(s)$ normal to $Z_b-Z_a$ (the bracket ends are first put on one sheet; event times wrapped). Each corrected orbit gets the FDM spectrum.
* Test value $g(s)$: `'+1'` → $\mathrm{Re}\,\lambda-1$, `'-1'` → $\mathrm{Re}\,\lambda+1$, `'complex'` → $|\lambda|-1$ of the crossing mode (followed by nearest multiplier to the linear prediction between the current bracket ends). Zero by Illinois regula falsi.
* `refineOPTS`: `TestTolerance 1e-7`, `BracketTolerance 1e-6` (in s), `MaxEvaluations 14`, `Verbose false`. `info`: `status` (`refined | bracket | no-sign-change | evaluation-failed`), `s, g, dx, lambda, V, M, M12, fdm, residual, history` (table), `bracket_columns, test_ends`.

`BranchSwitching_Quadruped_v2(Z_c, Para, bifurcation, Radius, numOPTS, switchOptions)` — only `'+1'` is a same-stride branch point; `'-1'` (needs a two-stride orbit) and `'complex'` (needs an invariant circle) return no seeds and say so in `info.status`.
1. $M$ at $Z_c$; kernel of $M-I$ = singular values below `KernelTolerance`; the parent tangent (from the bracket columns) is projected out → critical space $C$ (dim c).
2. Trial directions on the unit sphere of $C$: ± every axis plus `TrialCount` points (equal angles for c = 2, Fibonacci sphere for c = 3). Each is lifted to a full solution ($\delta y=0$, event times from the timing response of `PoincareMap_Quadruped_v2`).
3. Correction with the periodic residual plus the hyperplane $u^\top(q-q_c)=$ `Radius`. Near $Z_c$ it meets every branch whose tangent has a component along $u$; the parent only far away. Results on the parent (signature distance below `ParentTolerance` × distance to $Z_c$) are discarded.
4. Results grouped by realised direction in $C$ (`ClusterCosine`), one group per oriented branch; each gets a second point at 2·`Radius`. Each pair continues with `NumericalContinuation1D_Quadruped_v2(X1(:,r), X2(:,r), Para, Radius, numOPTS, struct('PreserveSeedOrder', true, 'DirectionCount', 1, 'CoupletChangeGraceSteps', k))`.
* `switchOptions`: `ParentBranch` (required, 29×N), `FDMOptions`, `KernelTolerance 1e-3`, `ParentTolerance 0.25`, `ClusterCosine 0.95`, `TrialCount 60`, `Verbose false`. `info`: `status, type, kernel` (`singular_values, dimension, C, removed_singular_value`), `trials` (table), `rays` (`direction, q_direction, X1, X2, gait, residuals, parent_distance, members`), `n_rays`.
* Left/right relabellings are distinct solutions (§7), so at a symmetric multi-gait point one daughter family appears once per labeling; each labeling is its own ray.

---

## 5. Validation (acceptance criteria)

| ID | Phase | Test | Pass if |
|---|---|---|---|
| V0.1 | 0 | Timing bug regression: `B2_G` col 100, `E(9)+1e-4`, solve with timing enforcement | returned $|\dot y(T)|\le10^{-9}$ |
| V0.2 | 0 | Energy conservation over one stride, 5 files | drift ≤ 1e-9 |
| V0.3 | 0 | Apex enumeration vs `_Poincare_Audit` counts (sampled) | identical counts |
| V0.4 | 0 | Rephase round trip G→E→G (B2, H2_L) | residual ≤ 1e-11; return distance ≤ 1e-6 |
| V0.5 | 0 | Pair identity inside the G/E overlap: both solved at the G period, E moved to the G apex, solutions compared, all six BD2 pairs | max state/timing difference ≤ 1e-8 |
| V0.6 | 0 | Option-2 picks the stored point for every BD1 column and every `_G` column whose start is a downward apex (B2, F2_L, H2_H, H2_L); F2_H_G and G2_G contain regime flips and are reported only | 100% on the required files |
| V0.7 | 0 | Canonicalized `_E` columns from the overlap lie on the `_G` branch in state space (B2, F2_L, H2_H, H2_L) | distance ≤ 2e-3 |
| V0.8 | 0 | Canonical folder: no orbit in two files, no file retracing itself (left/right relabellings are distinct and not compared) | 0 repeats |
| V1.1 | 1 | Regular branch (BD1_FG seeds 100–101, 12 steps): guard on vs code before Phase 1 | bit-identical, 0 chart changes |
| V1.2 | 1 | Height-minimum seeds (G2_E 1000–1001): seeds moved to one apex sheet, every tracked column transversal | $|\ddot y|$ ≥ 1e-2, residual within acceptance |
| V1.3 | 1 | F2_H section fold (F2_H_G seeds 815–816, 40 steps): chart change with reason R1, no retrace (Phase-0 screen), every column transversal, last orbit beyond the stored ones | 0 retraced columns |
| V1.4 | 1 | Returned columns = tracked orbits at their canonical apex | signature distance ≤ 1e-6, start = canonical apex |
| V2.1 | 2 | FDM parity vs legacy spectra stored in `reference_data/viewer_datasets` (BD1_FG, PK) | 8 nonzero multipliers agree to 1e-6 |
| V2.2 | 2 | Apex invariance: same orbit at two apexes (H2_L, B2) | multipliers agree to 1e-5 |
| V2.3 | 2 | Structural rank: $M_{12}$ has rank 8 with a clear gap at flight and stance apexes | $\sigma_9/\sigma_8\le10^{-3}$ |
| V3.1a | 3 | Detector on the legacy spectra stored for the 5 reference parents (BD1 FG, HE, BG, BE, PK) recovers every legacy Stage-1 detection | same type, within one bracket |
| V3.1b | 3 | Full pipeline (live FDM) on windows around FG→GG and HE→GE (dx is not single-valued: every bracket is tried) | same type, within one bracket |
| V3.2a | 3 | Live FDM on every column of the nine BD1 road-map branches (`0_Road_Map_v2_Canonical`), every '+1' detection refined (`Test_BifurcationStructure_v2`) | all refined |
| V3.2b | 3/4 | Blind: every refined '+1' crossing on every branch is a candidate critical orbit (coinciding ones merged); from each, branch switching (radius 0.01) and 15 continuation steps (radius 0.05) per ray; a ray is on a stored branch if every continued orbit where that branch exists (not beyond the end of its stored polyline; ≥ 5 judged) lies within max(1e-4, 0.1 × distance from $Z_c$) of it, any labelling, and its last orbit is nearer it than any other branch. Expected: PK→{BE,BG,FE,FG,HE,HG} at one orbit; BE→FE, BE→HE, BG→HG, BG→FG, FG→GG, HE→GE. (At a symmetry-breaking point only the parent's multiplier crosses +1; the daughter's touches +1 and the stored daughter files end a few steps short of the point, so the link is shown from the parent side, by construction.) | every link: a parent crossing whose rays run onto every daughter; critical orbit = legacy one (signature ≤ 1e-4, any labelling) |
| V3.2c | 3 | Nullity of $M-I$ at each link orbit (parent side) | 4 at PK, 2 elsewhere |
| V3.2d | 3 | Every other critical orbit and where its rays go | report |
| V4.2 | 4 | All continued rays: on a stored BD1 branch or new | report |
| V4.1a | 4 | PK parent (legacy reference experiment), columns 190–202: detect the '+1' crossing near dx 4.434 and refine it | refined, $|dx-4.43406194|\le10^{-4}$ (legacy corrected critical orbit) |
| V4.1b | 4 | Critical space at the refined orbit | dim ker$(M-I)$ = 4 (parent tangent + 3) |
| V4.1c | 4 | Branch switching (radius 0.01) finds the six held-out daughter classes BE, BG, FE, FG, HE, HG (in any left/right labeling; known = held-out + road-map GE/GG); a ray is on a known branch if its distance to it is ≤ 0.1 × its distance from $Z_c$ | all six found; rays matching nothing are reported |
| V4.1d | 4 | Continue every matched seed pair 15 steps (radius 0.05) | every continued orbit (seeds excluded: the held-out files start 0.015–0.024 from $Z_c$, nearer than seed X1) within max(1e-4, 0.1 × distance from $Z_c$) of its branch; last orbit nearer its own branch than any other known branch |
| V5.1 | 5 | GUI path after start | v2 Floquet code and graphics classes resolve; no `2_Floquet_Analysis_v2` or `_scratch*` folder on the path |
| V5.2 | 5 | BD1 BE (stored spectrum): change the index by API, Floquet slider, Floquet field, Oscillator slider, Oscillator field; select a crossing in the table | slider, field, current solution and unit circle of both tabs at the same index every time; drawn multipliers = stored ones (≤ 1e-12); crossing jumps to its first bracket column |
| V5.3 | 5 | One player: Play in one tab, Pause in the other; speed sliders; play to the end; Reset in either tab | both tabs move and stop together; speeds follow; stops at the last index; Reset → index 1 everywhere |
| V5.4 | 5 | Current solution removed (also while playing) / another branch selected without one / branch deleted | index 1 in both tabs (playback stops); both cleared when no branch is selected |
| V5.5 | 5 | BE slice (columns 28–35) copied to a new folder: not analysed → play from the Oscillator Plot; Analyze, Stop, Resume; Refine; Find Rays; Continue a ray | without a spectrum: message, Floquet index and player controls greyed, tab stays at column 1 while the Oscillator Plot plays; after Analyze it joins the player; partial then complete, multipliers = stored BE ones; critical dx 4.833638 ± 2e-6, marked in the State Plot; rays found; ray saved, plotted, parent still selected |
| V5.6 | 5 | Storage, reload, changed branch | spectrum, log, partial, critical, switching only in `<data folder>_Floquet`; reload restores all; a changed branch is reported stale and its caches are not used |

---

## 6. Conventions checklist (every new file)
1. Header: `%NAME One-line purpose.` followed by inputs/outputs in plain words.
2. One public function per file; helpers below under `%%` section titles.
3. Defaults from a local `Default…Options()`; user options merged field-by-field; unknown fields → error `'<Name>:UnknownOption'`.
4. Error IDs `'<FunctionName>:<Reason>'`.
5. Inputs/outputs use `results` (29×N) or `Z` (22×1) + `Para` (7×1); never a new container type for a single orbit.
6. No `evalc`, no package folders, no global variables.
7. Runtime ≤ one extra stride integration per accepted continuation point.

---

## 7. Risks and open items
* G2 and F2_H keep 1–7 canonical switches; plots of those families show pieces.
* Points failing (R1)/(R2) are flagged, not discarded; the FDM rejects them (gaps), continuation changes chart.
* Symmetric gaits (trot/pace) are not in the road map; the BL tie-break is covered by a synthetic test only until such data exist. The PK trot/pace rays (Phase 4) are the first real data for it once continued.
* Polishing moves a point along its 1-parameter family by $O(10^{-6})$; reported as `polish_drift`.
* Phase 4 at the PK point finds a trot/pace family that is in neither the road map nor the held-out set (4 rays = 2 branches through PK, related by relabelling; §9). Only 15 steps continued so far; the gait identifier labels it G while the pair offset is small.
* The continuation stop at `dx > 25` prints "Torso speed faster than 15" (legacy text, unchanged).
* **Decided (2026-11-28): left/right relabellings are distinct solutions.** In this sagittal-plane model relabelling one leg pair maps a solution to one with identical body motion (e.g. 800 `G2_E` columns are `G2_G` with BL↔BR); they are kept and never compared as duplicates.

---

## 8. Execution order
Phase 0 → Phase 2 (independent, done early) → user review of canonical road map → Phase 1 → Phase 3 → Phase 4 → Phase 5 → Phase 6. Each phase ends with its validation table run in MATLAB and a short note in §9.

Long runs (reruns, validation tables) go through a background job queue so they do not need the MATLAB desktop and keep running while the Mac is locked: `_scratch_poincare_checks/Launch_Runners.m` starts four `matlab -batch` processes running `JobRunner(queue, name)`; a job is a script dropped into `queue/pending`, claimed by atomic rename into `queue/running`, logged to `queue/logs/<job>.log`, then moved to `queue/done` or `queue/failed`. `queue/heartbeat_<name>.txt` shows each runner's state; a file `queue/STOP` ends the runners after their current job (they also end after 12 h idle).

## 9. Progress log
- [x] Phase 0 — section foundation, bug fix, canonical road map
  - 2026-11-28: line-791 fix applied; `ApexStructure`, `PoincareSectionRegulation`, `OrbitSignature`, `RegulateBranchFolder`, `5_Validation/Test_PoincareSection_v2` written. **V0.1–V0.8 pass** (G/E pairs identical to ≤ 8.4e-10; no orbit appears twice in the canonical folder).
  - Duplicate screen: `OrbitSignature` = Para, log T, log H, event phases relative to BL touchdown (model states at an event jump when two events nearly coincide). Same-orbit columns ≤ 5e-4, different orbits ≥ 9e-3 → `DuplicateTolerance` 3e-3. Energy alone (T,H) would wrongly merge 31% of `G2_E`.
  - User review 1: `F2_H_G` showed repeats. Confirmed: continuation turned back at dx ≈ 16.73 and 3.46 and retraced the whole family (columns 832–2254 ≈1e-8 from earlier columns); same in `G2_G` and a `G2_E` piece. Added direction-aware retrace removal. The lower-pitch-rate curve after the fold at dx ≈ 3.46 is **not** a repeat: at equal energy its front touchdowns are 0.39 of a stride apart vs 0.15 before the fold, and the period differs by ≈0.6% (figure `0_Road_Map_Canonical/F2_H_fold_footfalls.png`); it appears in no other file.
  - `P2_All_Common_Quadrupedal_Gaits/0_Road_Map_Canonical/`: 22 files, 7,228 columns, 0 failures, every moved column ≤ 8e-9. BD1 untouched except `BD1_BE`'s 130 off-section columns. `F2_H_G` 831 (one pass: upper curve, fold, lower curve), `G2_G` 1,091, `B2_E` removed, small E extensions kept. Report `regulation_report.csv`; earlier builds in `_scratch_poincare_checks/_to_delete/`.
- [x] Phase 1 — Solve-tab and continuation hooks
  - 2026-11-28: section guard, chart-aware geometry and revisit test, save-time canonicalization in `NumericalContinuation1D_Quadruped_v2`; Solve-tab hook in `SLIP_Quadruped_GUI.m`; `5_Validation/Test_Continuation_v2`. **V1.1–V1.4 pass** (332 s): regular branch bit-identical; G2_E height-minimum seeds moved, all columns flight apexes (ddy = −1); F2_H fold: one chart change (`R1 ahead`, column 24, BL phase 0.218 → 0.463), 0 retraced columns, run reached orbits 0.089 (signature) beyond the stored branch; canonical output = tracked orbits to 1.9e-13. Both directions from the same seeds (scratch check): 52 columns, 1 chart change, 0 retraced, no false closed-component stop.
  - **Cause of the road-map retraces found.** Without the guard the stored start slides through $\ddot y=0$ from an apex to a height minimum (the apex merges with the nadir). In coordinates the branch stays smooth, but along the orbit family it reverses: the search walks back over orbits it has found, at their height minimum, and the revisit test cannot see it because the coordinates differ. `F2_H_G`: stored ddy goes −0.0076 → +0.0044 between columns 830 and 831, all 1,424 columns from 831 are height minima, the retrace found in Phase 0 starts at 832. Same signature in `G2_G` (height-minimum runs 745–812, 1121–1421) and `H2_H_E` (from 319). Running the pre-Phase-1 code from the V1.3 seeds reproduces it (15 retraced columns, 15 height minima). The F2_H family does not end there: the guarded run continues past it into orbits not in the road map.
  - Not covered by a test: a true closed loop that spans a chart change (no such loop in the data). The cross-chart revisit path runs in V1.3 and the two-direction check without false stops. The GUI hook is checked by code analysis only (restart the GUI to load it).
  - 2026-11-29, review 2 (user: what happens at a repeat or an apex change; keep branches smooth; rerun F2_H, G2, H2_H). First reruns exposed a second failure: where a touchdown reaches the only apex (G2 at dx 2.822, FL touchdown; H2_H at dx 3.209) the corrector cannot step across: the residual is ill-conditioned with an event at the stored start, the steps shrink to 1e-4 and the run stops (the pre-Phase-1 code stops at the same place; the old road map passed G2 there by a lucky large step, and the family has a small kink there, 2.7° in the orbit signature). Guard extended (4.5): R2 = event clearance 2e-3 T now and ahead; chart may be a height minimum where no apex is usable; corrector results that jump to another zero of $\dot y$ or slide through $\ddot y=0$ are rejected; in-place event crossing as last resort (reset or reflected predictor). `ApexStructure` gains a height-minimum output, `PoincareSectionRegulation` gains `IncludeHeightMinima` (target rule only).
  - Tests after the change: Phase 1 4/4, Phase 0 8/8, Phase 2 3/3, Phase 3 2/2.
  - Reruns (`P2_All_Common_Quadrupedal_Gaits/0_Road_Map_Rerun_Phase1/`, one direction, radius 0.05, summary `rerun_summary.csv`, figures `rerun_smoothness.png`, `rerun_vs_roadmap.png`, `old_section_slide.png`): **0 retraced columns in all three.** Tracked coordinates jump only at chart changes (F2_H 2, G2 3, H2_H 3; detected jumps coincide exactly). Saved (canonical) branches jump only at Option-2 switches (F2_H 1, G2 2, H2_H 0). Orbit path (phase-invariant signature) has no jumps; largest turning angle per step ≈ 7° in tight bends spread over ~10 steps (median 0.3–0.8°). F2_H passes the genuine fold at dx = 3.461 and the old stopping point (16.73) and continues to 1,502 columns (cap): 1,112 orbits not in any road-map file (dx 1.47–17.02, into F*/FG/FE gaits). G2: all 314 columns on `G2_G`, ends at a gait change. H2_H: 263 columns on `H2_H_G`, then 353 new orbits down to dx = 0, ends at a gait change. New orbits checked against all 22 canonical files (same Para).
  - 2026-11-29, both directions and fold into the road map (background job queue, §8). From the same seeds: F2_H backward 288 columns, forward extension 163 (to the dx = 25 stop); G2 backward 369; H2_H backward 202; all three backward runs end at the existing gait-change stop (persistent bifurcation signature), 0 chart changes. Joined per family (backward run reversed, then forward runs; seeds shared): signature steps at the joins 0.010–0.015 vs median 0.012–0.019, i.e. no seam. `P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2/` = `0_Road_Map` + `BD2_20_2_{F2_H,G2,H2_H}_R.mat`; `RegulateBranchFolder` → `0_Road_Map_v2_Canonical/` (rerun files lowest priority, so only orbits not already on a road-map branch are kept): **F2_H_R 1,273 of 1,949 kept (dx 1.55–25.02), H2_H_R 353 of 816 (dx 3.16 → 0), G2_R 0 of 681** (the whole G2 family was already in `G2_G`/`G2_E`). 24 files, 8,854 columns (was 7,228), 0 failures, residuals ≤ 7.8e-9. Phase-0 checks on the v2 folder **8/8** (`phase0_checks_on_v2.csv`; V0.8: no orbit in two files). Review figure `0_Road_Map_v2_Canonical/road_map_v2_canonical_review.png`.
- [x] Phase 2 — Poincaré map + FDM
  - 2026-11-28: `PoincareMap_Quadruped_v2`, `FiniteDifferenceMethod_Quadruped_v2` (rank-8 restriction), `5_Validation/Test_Floquet_v2`. **V2.1–V2.3 pass**: legacy parity ≤ 1.9e-7 (typically 1e-8), same orbit at two apexes ≤ 2.3e-6 (incl. flight vs stance apex), rank-8 gap σ9/σ8 ≤ 1.6e-6. 4.6 s per FDM point. Timing solve: Newton target 1e-13, acceptance 1e-10 (some orbits stall at a ~3e-12 round-off floor).
- [x] Phase 3 — branch Floquet analysis
  - 2026-11-28: `FloquetAnalysis_Quadruped_v2` (per-column FDM or precomputed spectra; tracking by multiplier distance + eigenvector overlap with `matchpairs`; restarts after rejected columns; eigenvector overlap and tangent test disabled across chart changes; trivial family-tangent mode excluded from +1 tests; signed crossings of +1, −1 and |λ|=1 with persistence; callbacks, pause/stop control, temp file/resume, log, optional output file). `5_Validation/Test_FloquetAnalysis_v2`: **V3.1a and V3.1b pass** (legacy detections recovered to ≤ 5e-7; live FG→GG 7.6e-9, HE→GE 1.8e-9; 1.9–3.2 s per point).
  - Additional detections on full branches (no legacy record — the legacy artifacts are targeted scans): every BD1 branch starts at the PK multi-gait point (cluster of +1 and one unit-circle crossing at dx ≈ 4.434); +1 near dx 17–20 where BG/BE/PK turn back; −1 at BE dx 10.79 and PK dx 0.61; unit-circle pairs at BG 7.13/18.22, BE 17.03. To be confirmed by Phase 4 refinement.
- [x] Phase 4 — refinement + branch switching
  - 2026-11-29: `CriticalOrbitRefinement_Quadruped_v2`, `BranchSwitching_Quadruped_v2` (§4.7), runtime option `CoupletChangeGraceSteps` in the continuation (default 0, behaviour unchanged), `5_Validation/Test_BranchSwitching_v2`. **V4.1a–d pass** (run 6, ≈10 min): '+1' at PK refined to dx 4.43411191 (legacy 4.43406194, |Δ| = 5.0e-5; |g| = 1.5e-9 after one Illinois step); dim ker(M − I) = 4 (singular values 8.7e-10, 1.8e-6, 2.9e-6, 2.9e-6, next 0.18); 66 trials → 12 rays, all six held-out classes found; continued rays stay on their branch (own/moved ≤ 0.0083; at the 15th step own ≤ 1.8e-4 vs ≥ 0.21 to any other branch). Results in `_scratch_poincare_checks/phase4_switch.mat` (Zc, seeds, rays, continued rays).
  - Rays come in left/right labellings, as decided in §7: FE (hind, both), FG (hind, both), HE hind, HG both, BE both, BG both. Matching is labelling-aware (hind / front / both swaps of every known branch).
  - **Trot/pace family at PK (not in the road map, not in the held-out set).** Rays 3, 6, 7, 11 (relative distance 0.67–0.68 to everything known, incl. all 24 v2 canonical files in all labellings): 3 and 6 are the two sides of one branch through PK (direction cosine −1 in C), 7 and 11 another; the two branches are hind-pair relabellings of each other (1e-8). Footfalls after 15 steps: each hind leg lands with one front leg, the two pairs ±0.048 of a stride apart (0 at PK); all duty factors 0.19; dφ = 0 at the apex; dx 4.377–4.434. Rays 3/6 pair BL with FL (pace labels), 7/11 pair BL with FR (trot labels); the sagittal body motion is the same. Report `_scratch_poincare_checks/new_rays_report.txt`.
  - Test history: run 1 missed the H classes (trial set too coarse → Fibonacci sphere) and counted relabelled rays as unknown (→ labelling-aware matching); the continuation stopped at a couplet change right after the seeds (→ `CoupletChangeGraceSteps`); a fixed 3× separation from other branches cannot hold near the common point (all branches meet there) → relative rule; the held-out files start 0.015–0.024 from $Z_c$, nearer than seed X1, so V4.1d judges the continued orbits (seeds are V4.1c).
  - Other tests after Phase 4: Phase 1 4/4 (run 4), Phase 0 8/8 on `0_Road_Map_v2`. Phase 2/3 code untouched since their last pass.
- [x] Verification of the BD1 bifurcation structure (user request, 2026-11-29)
  - Live FDM on **every column of all nine BD1 road-map branches** (`P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical_Floquet/<branch>_floquet.mat`, 3,459 orbits, 3,435 accepted): all 8 non-PK branches 100 % accepted; PK 867/891 (24 rejected at the high-speed end: FDM forward/backward derivatives disagree). PK was run forward and backward in parallel and the spectra merged; the full forward run reproduced the merged detections exactly. Family-tangent multiplier = 1 to a median 2–3e-9 (max 2.3e-5). '+1' crossings: PK 7, BE 6, BG 7, FG 1, HE 1; daughters FE, GE, GG, HG none (expected: their critical multiplier touches +1).
  - PK has two four-fold critical orbits (nullity 4): dx 4.4341 (the known multi-gait point) and **dx 17.4212** (new; high-speed side).
  - **Bug found and fixed in `CriticalOrbitRefinement_Quadruped_v2`:** near the root the multiplier nearest the linear prediction was often the family tangent (= 1 at every orbit), so |g| fell below tolerance while the crossing mode was still 1e-6–2e-5 from 1; refined points were off along the parent by (residual)/(slope): BE→FE 1.4e-4, BG→HG 1.9e-4, BG→FG 9e-5, BE→HE 4e-5, PK 5e-5 in dx. Fix: the multiplier nearest 1 is set aside before choosing the crossing mode (`WithoutTangent`). Phase-4 rerun with the fix: V4.1a refined dx 4.43406208 (legacy −1.4e-7, was 5e-5), singular values of M − I at PK 1.1e-9…1.6e-8 (were ~1e-6), V4.1a–d pass.
  - **Final run `Test_BifurcationStructure_v2(folder, {}, 'all', struct('MaxSwitchDx', 7))`: 11/11 pass** (`0_Road_Map_v2_Canonical_Floquet/bifurcation_structure_checks.csv`, `bifurcation_links.csv`, `critical_orbits.csv`). V3.2a 22/22 '+1' detections refined (21 refined, 1 bracket = BE's seed bracket, excluded). V3.2b, every link a refined parent crossing (two multipliers at 1 to ≤ 6e-8; four at PK) whose switched rays run onto the daughter, critical orbit = legacy one:

    | Link | refined dx | legacy dx | orbit distance to legacy | rays onto |
    |---|---|---|---|---|
    | PK → BE, BG, FE, FG, HE, HG | 4.43406208 | 4.43406194 | 1.3e-7 | all six (9 rays) + 4 trot/pace (new) |
    | BE → FE | 4.83363800 | 4.83363821 | 2.2e-7 | FE ×2 |
    | BE → HE | 6.04806984 | 6.04807026 | 1.9e-7 | HE ×2 |
    | BG → HG | 4.50616111 | 4.50616111 | 6.9e-10 | HG ×2 |
    | BG → FG | 5.64566206 | 5.64566295 | 3.6e-7 | FG ×2 |
    | FG → GG | 5.91164882 | 5.91164915 | 6.9e-7 | GG ×2 |
    | HE → GE | 6.13622291 | 6.13622288 | 3.6e-7 | GE ×2 |

    Rays' last orbits 7.7e-7–1.8e-4 from their branch; worst own/moved 0.0083. V3.2c nullity 4 at PK (singular values ≤ 1.6e-8, next 0.18), 2 at the six others (≤ 6.2e-8, next ≥ 0.014). V4.2: 21 of 25 rays on stored BD1 branches; the 4 others are the trot/pace family of Phase 4. Independently, extrapolating each daughter's last three columns to zero split (dx linear in split²) gives the critical dx to ≤ 2.3e-5.
  - Ten other critical orbits, all at high speed (PK 17.4211 with nullity 4 and 19.7397; BE 17.62, 17.99, 19.78; BG 12.94, 17.45, 17.81, 19.39 with nullity 3, 19.67), are refined but not switched in the final run (`MaxSwitchDx` 7: corrections there are slow). An earlier run from the unfixed critical orbits found their rays on no stored BD1 branch, most stopping after one continuation step; to be revisited.
  - Figure `0_Road_Map_v2_Canonical_Floquet/bd1_bifurcation_structure.png` (pitchfork view with switched rays + tracked multipliers per link, structure graph).
  - Test design notes: the daughter side cannot be checked by a '+1' crossing (its multiplier touches +1) nor by the stored daughter's nearest orbit (files end 2–3 continuation steps short of the point, e.g. GG starts at hind split 0.0029 ≈ 0.018 in signature), so rays are judged only where the stored branch exists. BE column 1 is a PK orbit (the seed of the original branch switch), so BE's bracket 1–2 mixes two branches (`seedOf`). Relabelled signatures are computed from the signature itself (`RelabelSignature`, identical to integrating the relabelled orbit to 1.6e-15). Queue note: the job runner refreshes MATLAB's function cache (`rehash`) only when a job starts, so a job that waits picks up no later code changes.
- [x] Phase 5 — GUI Floquet tab, path cleanup
  - 2026-11-29: Floquet tab in `SLIP_Quadruped_GUI.m` (sidebar, after Oscillator Plot) with three subtabs laid out top to bottom in workflow order, no stage labels. **Spectrum:** Floquet Analysis (branch, status complete / partial / not analysed / stale, Analyze → Resume → Recompute, Stop, unit circle or fit-all view), Play and Control (index slider, index field, speed, Play / Pause / Reset), Floquet Multipliers (unit circle; family tangent hollow, other modes in fixed colours; "No Floquet analysis" when there is none), Along the Branch (distance to +1 and to the circle, crossings marked, click to jump). **Bifurcations:** crossings table (all types) → Refine Selected / Refine All +1 / Stop; critical orbits marked in the State Plot (refreshed with the axes); selecting a crossing jumps to its bracket. **Branch Switching:** refined '+1' orbit → radius → Find Rays → rays table (gait at X1/X2, residual, parent distance) → Continue Selected (steps, radius, file name; one direction, seed order kept, couplet grace) → saved in the Data Info folder and plotted, the parent stays selected. −1 and complex crossings are listed and refinable; switching is '+1' only.
  - One player for the Oscillator Plot and Floquet tabs: same index, slider, field and current solution; Play / Pause / Reset in either tab act on both (Reset added to the Oscillator Plot tab); speeds follow each other. Without a spectrum the Floquet tab still follows (message, index in the title, trace cursor). The player follows the current solution: its index when it lies on the selected branch, otherwise index 1 — **fix: removing the current solution used to leave the Oscillator Plot at the old index; it now goes to 1 and playback stops.** Also fixed: a preview animation could hit points deleted by a playback tick during `drawnow` (one `set` call, errors ignored).
  - Storage: next to each data folder, in `<data folder>_Floquet` (`BranchFloquetFiles`): `<stem>_floquet.mat` (+ `.log`, `_partial.mat` for resume), `<stem>_critical.mat`, `<stem>_switching.mat`. The stored `results` (and each record's bracket columns) must equal the plotted branch, else the spectrum is reported stale and caches are ignored. The BD1 road map already follows this layout (`0_Road_Map_v2_Canonical` → `0_Road_Map_v2_Canonical_Floquet`, renamed from `0_Road_Map_v2_Floquet`); its refined/switching caches of the structure test have other names and are not read by the tab.
  - The tab is a handle class (`SLIP_FloquetTab_Quad`) that calls the GUI through a struct of function handles: adding it as nested functions made the GUI file too large for MATLAB's parser ("input too complicated", at a pre-existing line; a probe showed size alone is not the cause). Path cleanup: after `genpath`, `3_Numerical_Search/2_Floquet_Analysis_v2` and every `_scratch*` folder are removed from the path. The GUI accepts `('Visible', 'off')` and returns `[fig, api]` for scripted tests.
  - **`Test_FloquetTab_v2`: 8/8 pass** (73 s, headless; `_scratch_poincare_checks/floquet_tab_test.csv`): V5.1; V5.2 multipliers drawn = stored (0.0); V5.3 played to the end (466) and reset; V5.4 all three cases at index 1, cleared after delete; V5.5 stopped after 5 of 8 columns (partial), resumed (3 columns), multipliers identical to the stored BE spectrum (0.0), critical dx 4.83363800, rays FE/FE ×2, ray 1 continued 5 steps and saved; V5.6 file layout, reload, stale. Screenshots `_scratch_poincare_checks/p5_snapshots/`.
  - Review 1 (user, 2026-11-29): Play and Control panel of the Spectrum subtab rebuilt with the Oscillator Plot tab's grid (same panel height, centred rows, field and button heights); the tab's index slider and field are locked (they only follow) when the branch has no spectrum, and the trace is not clickable then; Floquet tab placed before Oscillator Plot. `Test_FloquetTab_v2` V5.2/V5.5 now also check the lock; re-run queued (`job56`), job runners were down at the time.
  - Review 2 (user, 2026-11-29): without a spectrum the Floquet tab's Play / Pause / Reset are greyed too and the tab is not coupled to the player (stays at column 1; the Oscillator Plot plays alone); after Analyze it joins the player at its current index. Re-run queued (`job56`).
- [x] Cleanup (user, 2026-11-29)
  - Removed: intermediate road maps `0_Road_Map_Canonical`, `0_Road_Map_Rerun_Phase1`, `0_Road_Map_v2` (their review figures and `rerun_summary.csv` moved to `0_Road_Map_v2_Canonical/Regulation_Audit/`); `Claude outputs`, `_Poincare_Audit`, `MathWorks`; all of `_scratch_poincare_checks` except the job runner (`JobRunner.m`, `Launch_Runners.m`, `queue/`), `Check_LegacyStages.m` and `test_inputs/` (the inputs of `Test_Continuation_v2` and `Test_PoincareSection_v2`); refinement and switching caches from before the tangent fix.
  - Kept results: `P2_All_Common_Quadrupedal_Gaits/0_Road_Map` (original), `0_Road_Map_v2_Canonical/` (24 branches; `Regulation_Audit/`), `0_Road_Map_v2_Canonical_Floquet/` (9 spectra + logs, read by the GUI; `Bifurcation_Audit/` = structure test results, caches, figure).
  - Kept until the GUI restructure is done (user decision): `5_Validation` (paths updated: caches and results of `Test_BifurcationStructure_v2` in `Bifurcation_Audit/`; `Test_BranchSwitching_v2` reads `0_Road_Map_v2_Canonical`, whose BD1 `results` are identical to the removed `0_Road_Map_Canonical`) and the minimal `_scratch_poincare_checks` it needs.
  - Pending before removing `3_Numerical_Search/2_Floquet_Analysis_v2` (user decision): `Check_LegacyStages` recomputes with the new FDM the multipliers that the legacy code produced for P2 Stage 02 (PK → B2) and Stage 90 (standing bounding → BIP) and compares them (`job58`, `Bifurcation_Audit/legacy_stage_check.csv`). When the legacy folder goes, `Test_Floquet_v2`, `Test_FloquetAnalysis_v2`, `Test_BranchSwitching_v2` and the legacy-orbit check of `Test_BifurcationStructure_v2` lose their reference data (their results are recorded above).
- [ ] Phase 6 — docs, legacy retirement
