# Build Plan — GUI and Graphic ToolBox structure (SLIP Quadruped)

Goal: `SLIP_Quadruped_GUI.m` becomes a small manager; every tab and every
plot lives in its own folder under `2_Graphic_ToolBox`, built from small
classes that also work outside the GUI (a state plot with its controls from
one call, a live continuation monitor for a script run, a Floquet viewer for a
branch file).

---

## 0. Decisions

| # | Decision |
|---|---|
| G1 | One folder per tab under `2_Graphic_ToolBox`, numbered: `0_General` (shared), `1_Animation`, `2_Continuation`, `3_Floquet`, `4_Oscillator`. The manager `SLIP_Quadruped_GUI.m` stays in the repository root. |
| G2 | Three kinds of class, from small to large: **view** (draws into axes it is given; no widgets, no GUI state), **panel** (a view plus its controls, built into any parent container), **tab** (panels arranged for one sidebar tab, plus its workflow). |
| G3 | Every view and panel takes its parent (axes, uifigure, uitab, uipanel or grid cell) as the first argument, so the same class is used in the GUI and on its own. |
| G4 | Each folder has launcher functions for standalone use (`StatePlot`, `ContinuationMonitor`, `FloquetPlot`, `OscillatorPlot`, ...): open a figure, build the panel, load the data, return the object. |
| G5 | Shared GUI state lives in one object, `SLIP_Session_Quad` (branches, selected branch, current solution, data folder, busy/stop); one player, `SLIP_BranchPlayer_Quad`. They announce changes with four events; tabs listen and never call one another. The globals go. |
| G6 | Algorithms stay free of UI. They already report through callbacks (`NumericalContinuation1D_Quadruped_v2`: onStatus, onAcceptedPoint, onFinish, onControl; `FloquetAnalysis_Quadruped_v2`: onStatus, onPoint, onFinish, ControlCallback); monitors turn those into plots. |
| G7 | Naming as now: `SLIP_<Thing>_Quad` classes; launchers named for what they show. Time-driven simulation output keeps the existing `OutputCLASS` (value class, `update(y, z, t, u)`); views and panels are handle classes (they keep graphics and react to clicks) with the same vocabulary: `setData`, `update(index)`, `clear`. |
| G8 | Sizes, colours and the centred control rows come from one place (`SLIP_GUIStyle_Quad`), so equal panels look equal in every tab. |

## 1. Folder map

| Folder | Class / function | Kind | Content |
|---|---|---|---|
| root | `SLIP_Quadruped_GUI.m` | manager | figure, Data Info bar, state plot panel, status, tab group; creates session, player, tabs; `[fig, app] = SLIP_Quadruped_GUI('Visible', 'off')` for scripted checks |
| `0_General` | `SLIP_Session_Quad` | state | data folder, plotted branches (name, folder, results, origin), selected branch, current solution, busy owner, pause/stop; events `BranchesChanged`, `SelectionChanged`, `CurrentSolutionChanged`, `BusyChanged` |
| | `SLIP_BranchPlayer_Quad` | state | one timer: index, speed, Play/Pause/Reset; follows the current solution (its index on the selected branch, else 1); event `IndexChanged` |
| | `SLIP_PlayerPanel_Quad` | panel | Play and Control (index slider, field, total, speed, Play/Pause/Reset, optional extra button); bound to a player; an `Enabled` rule per tab (e.g. Floquet: only with a spectrum) |
| | `SLIP_StatePlot_Quad` | view | branches in state space, current solution, named marker sets (`setMarkers('critical', Z, style)`, seeds, predictions) |
| | `SLIP_StatePlotPanel_Quad` | panel | state plot + x/y/z selection, limits, view, aspect ratio, colouring by a parameter |
| | `StatePlot` | launcher | `p = StatePlot(folder, files)` or `StatePlot(results)` |
| | `SLIP_InfoTab_Quad` | tab | plotted branches, solution info, axis settings |
| | `SLIP_GUIStyle_Quad` | helper | panel heights, fonts, colours; `CenteredRow`, `QuietAxes`, `OnOff` |
| | `OutputCLASS` | base | moved here from `1_Animation` (shared base) |
| `1_Animation` | `SLIP_Animation_Quad`, `SLIP_Trajectories_Quad`, `SLIP_GRF_Quad`, `SLIP_PeriodicOrbit_Quad`, `Compute*Graphics`, `ComputePhaseDiagram` | views | existing |
| | `SLIP_VisualizationTab_Quad` | tab | playback/record of one solution |
| | `AnimateSolution` | launcher | animation, trajectories, GRF of one solution |
| `2_Continuation` | `SLIP_OrbitPreview_Quad` | view | one orbit (x, y, z path + moving point) |
| | `SLIP_ContinuationMonitor_Quad` | panel | live branch, predictor, preview orbit, status text; `callbacks()` returns the struct the continuation takes; Pause/Stop |
| | `ContinuationMonitor` | launcher | `run.Callbacks = ContinuationMonitor('Title', 'BE ray');` |
| | `SLIP_SeedPairPanel_Quad` | panel | second seed: solve / plot / remove (now three copies: 1D, Para, 2D) |
| | `SLIP_SolveTab_Quad` | tab | seed source, noise, prediction, solve |
| | `SLIP_ContinuationTab_Quad` | tab | 1D / Para / 2D subtabs |
| `3_Floquet` | `SLIP_UnitCircle_Quad`, `SLIP_MultiplierTrace_Quad` | views | split from today's `SLIP_Floquet_Quad` |
| | `SLIP_FloquetMonitor_Quad` | panel | progress of `FloquetAnalysis_Quadruped_v2` (columns done, live multipliers); `callbacks()` |
| | `SLIP_FloquetTab_Quad` | tab | today's class, on session and player instead of the handle struct |
| | `FloquetPlot` | launcher | `FloquetPlot(branchFile)`: unit circle + trace + player for a stored spectrum |
| `4_Oscillator` | `SLIP_Oscillator_Quad` | view | four leg cycles (moved out of the GUI) |
| | `SLIP_OscillatorTab_Quad` | tab | oscillator view + player panel + GIF settings |
| | `OscillatorPlot` | launcher | oscillators along a branch, with a player |

Standalone use, for example:

```matlab
StatePlot('P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical', {'BD1_10_20_2_BE.mat', 'BD1_10_20_2_FE.mat'});
run = struct('PreserveSeedOrder', true, 'DirectionCount', 1, 'Callbacks', ContinuationMonitor('Title', 'BE ray'));
R = NumericalContinuation1D_Quadruped_v2(X1, X2, Para, 0.05, numOPTS, run);
FloquetPlot('P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical/BD1_10_20_2_BE.mat');
```

## 2. Rules
* A view knows axes and data only. A panel knows its view(s) and widgets, and reports through callbacks or events. A tab knows the session, the player and its panels. Only the manager knows every tab.
* Tabs add their marks to the state plot through `SLIP_StatePlot_Quad.setMarkers`, never by plotting into its axes.
* Long runs go through the session (`beginWork(owner)`, `requestStop`, `endWork`), so one Stop and one busy state serve Solve, Continuation and Floquet.
* No anonymous function captures changing GUI state (it would freeze the value); objects are read at call time.

## 3. Where today's GUI code goes (lines of nested functions, plus 1,649 lines of UI building)

| Today | Lines | Goes to |
|---|---|---|
| Solve tab | 1,956 | `2_Continuation/SLIP_SolveTab_Quad` |
| Continuation 1D/Para/2D, previews | 1,561 | `2_Continuation` tab, monitor, seed-pair panel |
| Datasets, folder, parameters, selection | 798 | `SLIP_Session_Quad`, `SLIP_InfoTab_Quad`, manager |
| State plot: axes, limits, view, aspect, colour, data tip | 468 | `SLIP_StatePlot_Quad`, `SLIP_StatePlotPanel_Quad` |
| Oscillator tab | 297 | `4_Oscillator` |
| Visualization tab | 277 | `1_Animation/SLIP_VisualizationTab_Quad` |
| Floquet glue, test API | 145 | session/player (most of it disappears) |
| Status, layout, other | 758 | manager, `SLIP_GUIStyle_Quad` |

## 4. Steps (the GUI works after each one; each is checked headless through `[fig, app]`)

| Step | Content |
|---|---|
| S0 | Folders; Floquet classes → `3_Floquet`, `OutputCLASS` → `0_General` |
| S1 | `SLIP_Session_Quad`, `SLIP_BranchPlayer_Quad`, `SLIP_PlayerPanel_Quad`, `SLIP_GUIStyle_Quad`; `4_Oscillator` (view + tab); Floquet tab on session and player; globals removed |
| S2 | `SLIP_StatePlot_Quad`, `SLIP_StatePlotPanel_Quad`, `StatePlot`; `SLIP_InfoTab_Quad` |
| S3 | `3_Floquet`: split views, `SLIP_FloquetMonitor_Quad`, `FloquetPlot` |
| S4 | `2_Continuation`: orbit preview, `SLIP_ContinuationMonitor_Quad` + `ContinuationMonitor`, seed-pair panel, Continuation tab |
| S5 | `SLIP_SolveTab_Quad` |
| S6 | `SLIP_VisualizationTab_Quad`, `AnimateSolution`; manager reduced to the shell (≈ 500 lines) |

## 5. Open points
* Solve tab in `2_Continuation` (it produces the seeds) or a folder of its own (renumbering the later ones).
* The tab is called "Visualization", the folder `1_Animation`: rename one of them so they match.
* A small GUI regression check kept in the repository while S1–S6 run (the steps touch all 7,900 lines).

## 6. Progress log
- [ ] S0 … S6
