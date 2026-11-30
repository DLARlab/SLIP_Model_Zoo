# Build Plan — GUI, Graphic ToolBox and Numerical Search structure (SLIP Quadruped)

Goal: `SLIP_Quadruped_GUI.m` becomes a small manager; every tab and every
plot lives in its own folder under `2_Graphic_ToolBox`, built from small
classes that also work outside the GUI; the numerics now inside the GUI
(root solving, seed preparation, parameter-varying seeds) move to
`3_Numerical_Search`. **This is a structural change only: the GUI keeps every
feature exactly as it is today.**

---

## 0. Decisions

| # | Decision |
|---|---|
| G0 | **Structure only.** Same controls (text, order, position, size), same defaults, same callbacks and status messages, same mouse interactions (click and hover on the State Plot), same saved files (names, variables, contents), same numbers (bit-identical for deterministic operations, identical with a fixed random seed for noise). Allowed to change: where code lives, internal names, function boundaries. Unreachable code is removed (list in §5). A behaviour change that turns up as desirable is logged in §7 and done later, not inside this build. |
| G1 | Parity gate: before any code moves, a black-box driver records a baseline from today's GUI (§4). Every step must reproduce it before the next starts. |
| G2 | One folder per tab under `2_Graphic_ToolBox`, numbered: `0_General` (shared), `1_Animation`, `2_Continuation`, `3_Floquet`, `4_Oscillator`. The manager `SLIP_Quadruped_GUI.m` stays in the repository root. |
| G3 | `3_Numerical_Continuation` is renamed `3_Numerical_Search`, with `0_Root_Solving` (new), `1_Continuation_Algorithm`, `2_Floquet_Algorithm`. Numerics are UI-free: they take values and option structs, return results and an info struct, and report progress through callbacks. |
| G4 | Three kinds of graphics class, from small to large: **view** (draws into axes it is given; no widgets, no GUI state), **panel** (a view and/or controls built into any parent container), **tab** (panels arranged for one sidebar tab, plus its workflow). Every view and panel takes its parent as the first argument, so the same class works in the GUI and on its own. |
| G5 | Each folder has launcher functions for standalone use (`StatePlot`, `RootSolver`, `ContinuationMonitor`, `FloquetPlot`, `OscillatorPlot`, `AnimateSolution`): open a figure, build the panel, load the data, return the object. |
| G6 | Shared GUI state lives in one object, `SLIP_Session_Quad` (branches, selected branch, current solution, data folder, busy/stop); one player, `SLIP_BranchPlayer_Quad`. Four events announce changes; tabs listen and never call one another. The globals go. |
| G7 | Naming as now: `SLIP_<Thing>_Quad` classes, `<Verb/Noun>_Quadruped_v2` numerical functions. Time-driven simulation output keeps `OutputCLASS` (value class, `update(y, z, t, u)`); views and panels are handle classes (they keep graphics and react to clicks) with the same vocabulary: `setData`, `update(index)`, `clear`. |
| G8 | Sizes, colours and the centred control rows come from one place (`SLIP_GUIStyle_Quad`), with today's values. |

## 1. Folder map

### 1.1 `3_Numerical_Search` (renamed from `3_Numerical_Continuation`)

| Folder | Function | Content (from today's GUI unless marked) |
|---|---|---|
| `0_Root_Solving` | `[X, info] = SolvePeriodicOrbit_Quadruped_v2(Xguess, Para, numOPTS)` | `fsolve` on `Quadrupedal_ZeroFun_v2(·, Para, 'skipSolve')`, timings wrapped, acceptance; info: fval, exitflag, output, residualNorm, accepted (from `SolvePredictedSeedCandidate`) |
| | `[numOPTS, settings] = RootSolverOptions_Quadruped_v2(settings)` | optimset from the Solve tab's Numerical Settings (Algorithm, ScaleProblem, Display, MaxFunEvals, MaxIter, UseParallel, TolFun, TolX), their defaults and bounds (`UpdateSeedSolverOptions`) |
| | `PerturbSeed_Quadruped_v2(vector, level, mode)` | noise by percentage (`'Percent'`: level/100 · max(\|x\|, 1) · U(−1, 1)) or absolute (level · U(−1, 1)) (`ApplyRandomization`) |
| | `seed = ApplySeedEdits_Quadruped_v2(seed, stateValues, timingValues, parameterValues)` | entry-by-entry edits (the seed tables' Tune column; NaN keeps an entry) (`GetSeedEditorValues`) |
| | `EnforcePositiveParameters_Quadruped_v2(Para)` | lower bound 1e-6 on all parameters but phi_neutral |
| | `[Xguess, ParaGuess, mode] = SeedSolveGuess_Quadruped_v2(baseSeed, candidate)` | guess for the solve: the predicted seed, else restarts near the selected seed, else the seed itself (`PrepareSeedSolveGuess`, `ResidualFiniteAtSeed`) |
| | `SolutionAccepted_Quadruped_v2(fval, X)`, `ResidualNorm_Quadruped_v2(fval)` | acceptance and residual norm (`SolutionAcceptedGUI`, `SafeResidualNormGUI`) |
| | `CanonicalApexSolution_Quadruped_v2(X, Para)` | the solution at its canonical apex (`CanonicalApexSolutionGUI`) |
| | `[X2, info] = SeedAtRadius_Quadruped_v2(seed, radius, numOPTS, options)` | second seed of a continuation pair at a state radius; options PreferredSecondSeed, Label, LocalDirectionsOnly, StatusFcn (`FindContinuationSecondSeedAtStateRadius`, `BuildContinuationSecondSeedGuess(es)`) |
| | `SeedGait_Quadruped_v2(X)`, `SeedGaitsMatch_Quadruped_v2(X1, X2)`, `SeedStateDistance_Quadruped_v2(XA, XB)` | identifiable gait of a seed, same gait of a pair, state distance of a pair (`IdentifyContinuationSeedGait`, `ContinuationSeedGaitsMatch`, `ContinuationStateDistance`) |
| `1_Continuation_Algorithm` | existing 1D, 2D, parameter-varying functions | unchanged |
| | `[X1, X2, Para] = ParameterInterimSearch_Quadruped_v2(X1, X2, Para, parameter, target, numOPTS, options)`, `[X1, X2, info] = ReconditionSeedPair_Quadruped_v2(X1, X2, Para, radius, numOPTS, options)` | seed pair moved to a target parameter value in steps, then put back at the radius; options Label, StopFcn, PreviewFcn, StatusFcn (`GUIParameterInterimSearch`, `ReconditionParameterSeedPairAtRadius`) |
| `2_Floquet_Algorithm` | unchanged | |

### 1.2 `2_Graphic_ToolBox`

| Folder | Class / function | Kind | Content |
|---|---|---|---|
| root | `SLIP_Quadruped_GUI.m` | manager | figure, Data Info bar, State Plot, status, sidebar tab group; creates the session, the player and the tabs, and connects them through host structs; `[fig, api] = SLIP_Quadruped_GUI('Visible', 'off')` for scripted checks |
| `0_General` | `SLIP_Session_Quad` | state | data folder, current and hover solution, varying-parameter colouring, busy owner, pause/stop; events `DataFolderChanged`, `CurrentSolutionChanged`, `BusyChanged` |
| | `SLIP_BranchPlayer_Quad` | state | one timer: index, speed, Play/Pause/Reset |
| | `SLIP_PlayerPanel_Quad` | panel | Play and Control, bound to a player |
| | `SLIP_StatePlot_Quad` | view | branches in state space, selection, axis states, coordinates, nearest point |
| | `SLIP_StatePlotPanel_Quad` | panel | x/y/z selection, limits (Roadmap), ratio, view angles |
| | `StatePlot` | launcher | `app = StatePlot(folder, files)` or `StatePlot(results)` |
| | `SLIP_InfoTab_Quad` | tab | plotted branches, cursor/selected info, Axis and View panels, Save Plot |
| | `SLIP_GUIStyle_Quad` | helpers | paddings, gaps, fixed sizes, overlay colours; `CenteredRow`, `FitScrollContent`, `OnOff`, `YesNo`, `HasGraphics`, `SetText`, `SafeFilename` |
| | `OutputCLASS` | base class | time-driven simulation output |
| `1_Animation` | existing animation, trajectory, GRF, periodic-orbit classes and `Compute*` | views | unchanged |
| | `SLIP_VisualizationTab_Quad`, `AnimateSolution` | tab, launcher | playback/record of one solution |
| `2_Continuation` | `SLIP_SeedEditorPanel_Quad` | panel | state / timing / parameter tables, edited entry by entry |
| | `SLIP_SeedNoisePanel_Quad` | panel | noise mode (percentage or absolute), state and parameter levels, Apply Noise |
| | `SLIP_RootSolverPanel_Quad` | panel | solver settings |
| | `SLIP_SolveTab_Quad`, `RootSolver` | tab, launcher | the Solve tab from the panels above (seed source, prediction, solve); `RootSolver(file, index)` opens the same panels for one seed |
| | `SLIP_ContinuationPreview_Quad` | view | orbit with moving point, branch coloured by gait, predicted solution (one picture shared by the previews) |
| | `SLIP_ContinuationMonitor_Quad`, `ContinuationMonitor` | panel, launcher | Continuation Preview: preview, status, Pause/Stop; `callbacks()` for `NumericalContinuation1D_Quadruped_v2` |
| | `SLIP_ContinuationTab_Quad` | tab | 1D / Para / 2D subtabs with their seed selection and second-seed sections, Run / Pause / Stop, the control of the solvers |
| `3_Floquet` | `SLIP_UnitCircle_Quad`, `SLIP_MultiplierTrace_Quad`, `SLIP_Floquet_Quad` | views | unit circle, multiplier trace, and the two together |
| | `SLIP_FloquetMonitor_Quad`, `FloquetMonitor` | panel, launcher | progress of `FloquetAnalysis_Quadruped_v2` |
| | `SLIP_FloquetTab_Quad`, `FloquetPlot` | tab, launcher | the Floquet tab on the player; viewer for a stored spectrum |
| `4_Oscillator` | `SLIP_Oscillator_Quad`, `SLIP_OscillatorTab_Quad`, `OscillatorPlot` | view, tab, launcher | four leg cycles, player panel, GIF settings |

The seed-source and seed-pair panels and the orbit preview first planned here (`SLIP_SeedSourcePanel_Quad`, `SLIP_SeedPairPanel_Quad`, `SLIP_OrbitPreview_Quad`) became the sections built inside `SLIP_SolveTab_Quad` / `SLIP_ContinuationTab_Quad` and `SLIP_ContinuationPreview_Quad`.

Standalone use, for example:

```matlab
StatePlot('P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical', {'BD1_10_20_2_BE.mat', 'BD1_10_20_2_FE.mat'});
RootSolver('P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical/BD1_10_20_2_BE.mat', 120);
run = struct('PreserveSeedOrder', true, 'DirectionCount', 1, 'Callbacks', ContinuationMonitor('Title', 'BE ray'));
R = NumericalContinuation1D_Quadruped_v2(X1, X2, Para, 0.05, numOPTS, run);
[X, info] = SolvePeriodicOrbit_Quadruped_v2(PerturbSeed_Quadruped_v2(X0, 1, 'Percent'), Para, RootSolverOptions_Quadruped_v2());
```

## 2. Rules
* A view knows axes and data only. A panel knows its view(s) and widgets and reports through callbacks or events. A tab knows the session, the player and its panels. Only the manager knows every tab. Numerics know no graphics.
* Tabs add their marks to the state plot through `SLIP_StatePlot_Quad.setMarkers`, never by plotting into its axes.
* Long runs go through the session (`beginWork(owner)`, `requestStop`, `endWork`): one Stop and one busy state for Solve, Continuation and Floquet.
* No anonymous function captures changing GUI state (it would freeze the value); objects are read at call time.

## 3. Where today's GUI code goes (lines of nested functions, plus 1,649 lines of UI building)

| Today | Lines | Goes to |
|---|---|---|
| Solve tab | 1,956 | `0_Root_Solving` (numerics) + `2_Continuation` Solve panels and tab |
| Continuation 1D/Para/2D, previews | 1,561 | `1_Continuation_Algorithm` (seed numerics) + `2_Continuation` tab, monitor, seed-pair panel |
| Datasets, folder, parameters, selection | 798 | `SLIP_Session_Quad`, `SLIP_InfoTab_Quad`, manager |
| State plot: axes, limits, view, aspect, colour, data tip | 468 | `SLIP_StatePlot_Quad`, `SLIP_StatePlotPanel_Quad` |
| Oscillator tab | 297 | `4_Oscillator` |
| Visualization tab | 277 | `1_Animation/SLIP_VisualizationTab_Quad` |
| Floquet glue, test API | 145 | session/player (most of it disappears) |
| Status, layout, other | 758 | manager, `SLIP_GUIStyle_Quad` |

## 4. Parity check (G1)

`5_Validation/Test_GUIParity.m` drives the GUI as a user would: it finds controls by their visible text, titles and positions (not by internal variable names, which this build changes), sets values and calls their callbacks, and records a fingerprint after each action:

* every axes: type, data (X/Y/Z, colour data), limits, labels and titles of its graphics objects;
* every label, edit field, dropdown, table and button: text/value/items/enable state;
* the status text; files written (names, variable names, values);
* a screenshot of every tab and subtab at a fixed figure size.

Scenarios (fixed random seed, data copied to a temporary folder, short runs):

| ID | Tab | Actions |
|---|---|---|
| P1 | Data Info / Info | select folder, Plot, Plot All, list selection, axis dropdowns, view Top/Side/Custom, aspect ratio, colouring by the varying parameter, Delete, Delete All |
| P2 | Current solution | index through the player, Remove Selected, hover/selected info text |
| P3 | Visualization | a solution selected: animation, trajectories, GRF, periodic orbit plots |
| P4 | Solve | Cursor and Index input sources; table edits (entry by entry); noise Percent and absolute (Apply Noise); solver settings; Plot predicted, Solve, Plot solved, Save solved |
| P5 | Continuation 1D | second seed (Cursor / Index / Percentage / Solver sources), plot/remove seed pair, run 5 steps, saved file |
| P6 | Continuation Para | short parameter-varying run, saved file |
| P7 | Continuation 2D | smallest scan, report |
| P8 | Floquet | `Test_FloquetTab_v2` (existing) |
| P9 | Oscillator | slider, field, play/pause/reset, GIF settings dialog values |

The baseline is recorded once from today's GUI (kept with the tests); each step reruns the comparison. Pass: identical fingerprints and screenshots. Any difference is either fixed or, if it is an intended non-feature (e.g. a deleted unreachable function), listed in §6.

## 5. Unreachable code (removed, not a feature)
Found with a call-graph check of the GUI file (a nested function is reachable when the main body, or a reachable function, names it; callbacks included) and removed in S1, 995 lines together with the code moved to `0_Root_Solving`: `GUINumericalContinuation1D` and its helpers (`GUIUniDirectionSearch`, `GUIContinuationCorrector`, `ReliftSequenceGUI`, `LiftTimingStateToReferenceGUI`, `WrappedTimeDifferenceGUI`, `CoupletGUI`, `ThetaDiffLiftedGUI`, `ThetaScaledGUI`, `CandidateIsNewGUI`, `DirectionAdaptiveRadiusGUI`, `LocalScaleVectorGUI`, `SafeIterationCountGUI`, `MinimumTimingGapGUI`), `GUIInterimSearch`, `FindNewInitialSolution`, `ResolveSingleSeed`, `ResolveSeedPair`, `ProjectSeedGuessToSolution`, `EnsureSeedPairSeparation`, `ComposeBranchName`, `AddContinuationBranchToPlot`, `BuildSeedSelectionSection`, `SeedRadiusChanged`, `ClearSelectedDataInfo`, and the stray `findSeedButton.Enable` (the button no longer exists). The check finds no unreachable function after S1.

## 6. Steps (each ends with the parity check passing)

| Step | Content |
|---|---|
| S0 | Parity driver and baseline from today's GUI. Rename `3_Numerical_Continuation` → `3_Numerical_Search`; create the `2_Graphic_ToolBox` folders; Floquet classes → `3_Floquet`, `OutputCLASS` → `0_General`; paths in tests and plans |
| S1 | `0_Root_Solving` and the parameter-varying seed functions extracted; the GUI calls them (no UI change); unreachable code (§5) removed |
| S2 | `SLIP_Session_Quad`, `SLIP_BranchPlayer_Quad`, `SLIP_PlayerPanel_Quad`, `SLIP_GUIStyle_Quad`; `4_Oscillator`; Floquet tab on session and player; globals removed |
| S3 | `SLIP_StatePlot_Quad`, `SLIP_StatePlotPanel_Quad`, `StatePlot`; `SLIP_InfoTab_Quad` |
| S4 | `3_Floquet`: split views, `SLIP_FloquetMonitor_Quad`, `FloquetPlot` |
| S5 | `2_Continuation`: Solve panels and tab, `RootSolver`; orbit preview, continuation monitor, seed-pair panel, Continuation tab, `ContinuationMonitor` |
| S6 | `SLIP_VisualizationTab_Quad`, `AnimateSolution`; manager reduced to the shell; final parity; then `5_Validation` and `_scratch_poincare_checks` removed (user decision 2026-11-29) |

## 7. Open points / later
* Solve tab lives in `2_Continuation` (it produces the seeds); a folder of its own would renumber the later ones.
* Tab "Visualization" vs folder `1_Animation`: rename one so they match (a label change, so after this build).
* Behaviour changes noticed during the build are listed here, not made.
* Structural refinements left after this build (§2, G6): session events instead of the host structs; marker sets on `SLIP_StatePlot_Quad` (`setMarkers`) for the current solution, seed candidates, the seed pair and the critical orbits; one work API on the session (`beginWork`, `requestStop`, `endWork`) for Solve, Continuation and Floquet.

## 8. Progress log
- [x] S0 (2026-11-30). Baseline recorded from the unchanged GUI (`job71`); a self-comparison gives 44/44 fingerprints and runs identical, screenshots 10/11 (`continuation_para.png` differs inside the live preview axes of the Para subtab, so screenshots count as a visual check and the gate is fingerprints + runs). Renamed `3_Numerical_Continuation` → `3_Numerical_Search` (tests, `Check_LegacyStages`, `BUILD_PLAN_Poincare_Floquet_v2.md` updated); `2_Graphic_ToolBox/0_General` (`OutputCLASS`) and `3_Floquet` (`SLIP_Floquet_Quad`, `SLIP_FloquetTab_Quad`) created; the GUI's path cleanup no longer names the removed legacy folder. Parity `job72`: 44/44 fingerprints and runs, screenshots 11/11; `Test_FloquetTab_v2` 8/8.
- [x] S1 (2026-11-30). `3_Numerical_Search/0_Root_Solving`: 12 functions (table §1.1); `1_Continuation_Algorithm`: `ParameterInterimSearch_Quadruped_v2`, `ReconditionSeedPair_Quadruped_v2`. The GUI calls them; its status, preview and Stop hooks are passed as StatusFcn / PreviewFcn / StopFcn, so messages, previews and the stop points are where they were. Same operations in the same order, same random draws (`rand` for noise and restarts, `randn` for second-seed directions). Unreachable code removed (§5); the GUI file is 7,908 → 6,913 lines. Parity `job73`: 44/44 fingerprints and runs, screenshots 11/11. Standalone use without the GUI (`Check_RootSolving`, `job74`): 8/8 (default options equal the GUI's, noise formulas bit for bit, entry edits, solve from 0.5 % noise, canonical apex, second seed at radius 0.05, parameter pair k_leg 10 → 10.02 and back at the radius, StopFcn).
- [x] S2a (2026-11-30). `0_General/SLIP_BranchPlayer_Quad` (index, speed, timer, Play/Pause, with Count/Start/Step/Frame/Stop/Error callbacks) and `0_General/SLIP_PlayerPanel_Quad` (the Play and Control panel); `4_Oscillator/SLIP_Oscillator_Quad` (view), `SLIP_OscillatorTab_Quad` (panel + view + GIF recording and its settings dialog) and the launcher `OscillatorPlot(file | results, index)`. The GUI keeps one `branchPlayer` for both tabs; the Floquet tab builds its Play and Control panel with `SLIP_PlayerPanel_Quad`. Parity `job75`: 44/44, screenshots 11/11; `Test_FloquetTab_v2` 8/8; `Check_OscillatorPlot` (stand-alone: show, play to the end, Reset, from a file) passed.
- [x] S3 (2026-11-30). `0_General/SLIP_StatePlot_Quad` (view: branch lines, selection, axis states, coordinates, nearest point; it holds the plotted branches, so the globals `plottedDatasets` and `selectedDatasetHandle` are gone), `SLIP_StatePlotPanel_Quad` (x/y/z selection, Limit with Roadmap, Ratio Auto/Manual, View angles; built where the GUI has them) and the launcher `StatePlot(folder, files | file | results)`. Parity `job76`: 44/44 fingerprints and runs; screenshots 9/11, the two differences inside the live preview of the Para and 2D subtabs (the Para one is the region that also differed in the self-check of the unchanged GUI; S3 does not touch those tabs). `Check_StatePlot` (stand-alone: two branches, axis selection, Roadmap, Side view, selection with marker, nearest point, a branch matrix) passed after one fix (`Selection()` must read the live selection). `SLIP_InfoTab_Quad` moves with the session (S2b).
- [x] S5a (2026-11-30). `2_Continuation/SLIP_ContinuationPreview_Quad` (view over a set of axes: orbit with moving point, branch coloured by gait, predicted solution), `SLIP_ContinuationMonitor_Quad` (Continuation Preview panel: preview + status line, optional Pause/Stop, `callbacks()` for `NumericalContinuation1D_Quadruped_v2`, `StatusText` of a run state) and the launcher `ContinuationMonitor('Title', name)`. The GUI's three preview panels are monitors sharing one preview. Parity `job80`: 44/44, screenshots 11/11 (the S3 preview differences did not recur); `Test_FloquetTab_v2` 8/8; `Check_ContinuationMonitor` (a BE run of 8 columns outside the GUI, status, Stop, orbit preview) passed.
- [x] S4a (2026-11-30). `3_Floquet/FloquetPlot(file | results, floquet_results, 'Index', k)`: stored spectrum with the player. `Check_FloquetPlot` (`job81`): stored spectrum, multipliers drawn, jump, play to the end, in memory: passed.
- [x] S5b (2026-11-30). `2_Continuation/SLIP_SeedEditorPanel_Quad` (seed tables, Tune column, invalid entries put back), `SLIP_SeedNoisePanel_Quad` (Percent/Absolute, Apply Noise, `perturb`), `SLIP_RootSolverPanel_Quad` (Numerical Settings, `options()`, `snapshot()`), launcher `RootSolver(file, index | results, index | X, Para)`; the Solve tab builds these panels. Parity `job82`: 44/44, screenshots 9/11 (the live previews of the Para and 2D subtabs); rerun of the same code `job83`: 11/11, so these screenshot differences are render timing (they also occur in the self-check of the unchanged GUI). `Test_FloquetTab_v2` 8/8; `Check_RootSolver` (edited dx solved, noise solved, invalid entry put back, settings bounded) passed.
- [x] S4b (2026-11-30). `3_Floquet/SLIP_UnitCircle_Quad` and `SLIP_MultiplierTrace_Quad` (the two views); `SLIP_Floquet_Quad` composes them with the same interface (`Graphics` holds the graphics of both); `SLIP_FloquetMonitor_Quad` and the launcher `FloquetMonitor('Title', name)` (run options for `FloquetAnalysis_Quadruped_v2`: point-by-point multipliers and trace, Pause/Stop, result with crossings). Parity `job84`: 44/44, screenshots 11/11; `Test_FloquetTab_v2` 8/8; `Check_FloquetPlot` and `Check_FloquetMonitor` (BE slice 28-35: result equal to the run's output, 1 crossing, Stop, unit circle on its own) passed.
- [x] S6a (2026-11-30). `1_Animation/SLIP_VisualizationTab_Quad` (the Visualization tab: Playback/Record, Animation and Trajectories tabs, recording; moved verbatim from the GUI, state in properties) and the launcher `AnimateSolution(file, index | results, index | X, Para)`. Parity `job85`: 44/44, screenshots 11/11; `Test_FloquetTab_v2` 8/8; `Check_AnimateSolution` (show, slider, one stride, GIF, from X and Para) passed.
- [x] S2b (2026-11-30). `0_General/SLIP_Session_Quad` (data folder, current and hover solution, varying-parameter colouring, busy owner, Pause/Stop; events DataFolderChanged, CurrentSolutionChanged, BusyChanged). The GUI has no globals left (`results`, `baseline`, `parameterIndex` were only written; the GUI no longer sets `global results`). Parity `job88`: 44/44 fingerprints and runs, screenshots 9/11 (the two live-preview shots, same pixel counts as in `job76`: render timing); `Test_FloquetTab_v2` 8/8; `Check_Session` (two GUIs keep their own branches and current solution, no global variables) passed. (`job86` hit a runner holding the pre-S4b class definition.)
- [x] UI fix (2026-11-30, user request): Play / Pause / Reset (and the GIF settings button) of the Oscillator Plot and Floquet tabs had the height of a 0.7x band; they now take a button's natural height (band `{'1x', 'fit', '1x'}` in `SLIP_PlayerPanel_Quad`), 23 px as Analyze / Stop (`Check_ButtonHeights`). The parity baseline was recorded again (`job89`; the previous one is `test_inputs/gui_baseline_S2b`): between the two, only these four buttons of the Oscillator Plot tab differ (2 snapshots, 8 entries), runs identical; `Test_FloquetTab_v2` 8/8.
- [x] S5c, Solve tab (2026-11-30). `2_Continuation/SLIP_SolveTab_Quad`: Seed Info, Seed Entries, Numerical Settings, Noise, Prediction, Solve (44 functions and the build moved verbatim; state in properties: source mode, manual index, applied noise, predicted and solved seed, solver options). The GUI creates the tab with its state at the top (`SLIP_SolveTab_Quad(SolveHost())`, as the variables were) and builds it in the Solve tab (`solveTab.build(seedTab, fig, ax)`); the host struct reaches the manager (current branch, coordinates, status, busy, shared preview, continuation seed controls). Dead code dropped (never filled): `seedModeDropdowns`, `seedIndexInputs`, `seedRadiusInputs`, `seedContextLabels`, `generatedSeedSolutions`, the manual-selection marker handles; `SetTextLikeControl` and `ResolveContinuationIndices` had no caller left in the GUI. GUI 5,161 → 4,049 lines. Parity `job90`: 44/44 fingerprints and runs, screenshots 10/11 (the Para live preview, render timing); `Test_FloquetTab_v2` 8/8. Rollback: `backup_UIfix`.
- [x] S5c, Continuation tab (2026-11-30). `2_Continuation/SLIP_ContinuationTab_Quad`: the 1D / Para / 2D subtabs with their previews, Seed Selection, Seed Solving (second seed, seed pair markers), Run / Pause / Stop and the GUI's control of the solvers (busy state, pause, stop, controlled fsolve output, run options with status and preview); 65 functions and the build moved verbatim. The Floquet tab gets its run options (`continuationTab.options`) and `SLIP_ContinuationTab_Quad.SaveResult` from it; the Solve tab reaches it through its host. Created at the top of the GUI before the Solve tab (`numOPTS` and the shared preview are defined first). Dead code dropped: the temporary continuation curve (`tempContinuationResults` was never filled after S1, so the Solve tab's preview reset no longer asks for it); `OnOffState`, `YesNoState` had no caller left. GUI 4,049 → 2,137 lines. Parity `job92`: 44/44 fingerprints and runs, screenshots 9/11 (the Para and 2D live previews, the same pixel counts as in `job76` and `job88`: render timing); `Test_FloquetTab_v2` 8/8; `checkcode`: no message on the new class. Rollback: `backup_S5c1`.
- [x] S5c, Info tab (2026-11-30). `0_General/SLIP_InfoTab_Quad`: Plotted Datasets (list, Delete), Solution Info (Cursor / Selected Info, Remove Selected), the Axis and View panels (built by `SLIP_StatePlotPanel_Quad` inside it) and Save Plot (export figure with the axis and Data Info selections); 15 functions and the build moved verbatim, the window's button-down handler for list boxes without ClickedFcn included. The GUI's tab objects now share one naming: `solvePanel`, `continuationPanel`, `infoPanel` (as `floquetPanel`, `oscillatorPanel`, `visualizationPanel`); all three are created at the top with their state and built in place. A check of the GUI for main-workspace variables that left with a build found two (`deleteButton`, `clearSelectedCursorButton`, returned by `GetState`); they are now `infoPanel.UI.DeleteButton` / `RemoveSelectedButton`. GUI 2,137 → 1,813 lines. Parity `job93`: 44/44 fingerprints and runs, screenshots 11/11; `Test_FloquetTab_v2` 8/8; `Check_InfoTab` 6/6 (list selection, solution info, Remove Selected, Save Plot as .png and .pdf, Delete). Rollback: `backup_S5c2`.
- [x] `SLIP_GUIStyle_Quad` (2026-11-30). `0_General/SLIP_GUIStyle_Quad`: today's paddings by role (None, Axes, Controls, Tool, Panel, Tab, Window, DialogButtons), gaps (None 0 … XXL 12), fixed sizes (StatusRow 42, PreviewRow 230) and the colours of the marks on the State Plot and in the preview; helpers `CenteredRow` (from `SLIP_PlayerPanel_Quad`), `FitScrollContent` (from the GUI), `OnOff` (seven identical copies), `YesNo`, `HasGraphics`, `SetText`, `SafeFilename` (copies in the GUI and the tabs). Applied by a script to 20 files (GUI, tabs, panels, launchers; every `Padding` / `RowSpacing` / `ColumnSpacing` literal), values unchanged. Checks `job94`: parity 44/44, screenshots 11/11; `Test_FloquetTab_v2` 8/8; all stand-alone checks passed (`Check_ButtonHeights`, `Check_InfoTab`, `Check_Session`, `Check_StatePlot`, `Check_OscillatorPlot`, `Check_FloquetPlot`, `Check_FloquetMonitor`, `Check_ContinuationMonitor`, `Check_RootSolver`, `Check_AnimateSolution`). Rollback: `backup_S7`.
- [x] Patch, `AnimateSolution` (2026-11-30, user report: the stand-alone window showed the animation small in the bottom-left corner, no periodic orbit, wrong aspect ratio). Flaw of S6a: the window rescaled its children (`AutoResizeChildren` on, so its `SizeChangedFcn` never ran) and the plots were made before the tab had placed its panels (the GUI lays the tab out at start-up, the launcher did not). The window now has `AutoResizeChildren` off and calls `layout()` before `show`; the tab is unchanged. `job95`: panels stacked at the tab's width, axes fill them, re-laid out after a resize; confirmed by the user.
- Runner note: a runner keeps class definitions in memory; when a class gains properties, start the job by closing figures and clearing the classes (see `queue/done/job87_s2b_parity_retry.m`).

- [x] Final check (2026-11-30, `job96`, the code as it stays): parity 44/44 fingerprints and runs, screenshots 10/11 (the 2D live preview, 7,372 pixels as in `job76`, `job88`, `job92`: render timing); `Test_FloquetTab_v2` 8/8; 12 stand-alone checks passed (`Check_RootSolving` 8/8, `Check_InfoTab` 6/6, button heights, session, State Plot, Oscillator Plot, Floquet Plot, Floquet Monitor, Continuation Monitor, Root Solver, Animate Solution, launcher layout).
- [x] Removed (2026-11-30, user decision 2026-11-29): `5_Validation` (`Test_GUIParity`, `Test_FloquetTab_v2` and the earlier v2 tests) and `_scratch_poincare_checks` (job runners, stand-alone checks, rollback copies, parity baselines).

### Final status 2026-11-30
* `SLIP_Quadruped_GUI.m`: 7,908 → 1,771 lines. It keeps the window, the Data Info bar, the State Plot with its hover and click handling, the status line, loading and selecting branches, the player wiring and the host structs through which the tabs reach it. Everything else is in the classes of §1.
* Every step passed the parity gate: fingerprints and runs identical throughout; the only screenshot differences were inside the live preview axes of the Para and 2D subtabs, which also differ between two runs of the unchanged GUI.
* Feature changes: none, apart from the two flaws the user reported and that were patched (Play / Pause / Reset height; the `AnimateSolution` layout).
* Where the build stops short of §2 and G6, to keep the moved code verbatim (G0): the tabs reach the manager through host structs of function handles, not through session events; the Solve and Continuation tabs and the manager plot their marks into the State Plot axes themselves (no `setMarkers`); busy, pause and stop go through `SLIP_ContinuationTab_Quad.setBusy` and the session's flags, not through a session work API. These are listed in §7.
* With `5_Validation` gone, the parity driver and its baseline are gone too: a later change can no longer be compared with the recorded behaviour automatically.
