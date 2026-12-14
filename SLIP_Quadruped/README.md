# SLIP Quadruped

A quadrupedal spring-loaded inverted pendulum (SLIP) model with a toolchain
to find its periodic gaits: solve single orbits, continue them into
branches (over speed and over a model parameter), classify their gaits,
compute their Floquet stability, locate bifurcations and switch onto the
branches that leave them. Everything can be driven from one GUI
(`SLIP_Quadruped_GUI`), from stand-alone windows, or from scripts.

## Requirements

- MATLAB with `uifigure` support (developed on R2025b)
- Optimization Toolbox (`fsolve`)
- Optional: Parallel Computing Toolbox for **UseParallel** in the solver settings

## Getting started

```matlab
cd SLIP_Quadruped
SLIP_Quadruped_GUI
```

The GUI puts the whole folder tree on the MATLAB path (except folders whose
names start with `_scratch`). Scripts that call the functions directly need
the same: `addpath(genpath('SLIP_Quadruped'))`.

In the GUI: **Select Folder** → for example
`P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1` → **Plot All**.
Hover over a branch to read a solution, click to select it, then use the
tabs on the right.

## Repository layout

```
SLIP_Quadruped/
├── SLIP_Quadruped_GUI.m        the GUI: window, Data Info bar, State Plot, tabs
├── 1_Dynamic_Frameworks/       the model; v2/Quadrupedal_ZeroFun_v2 is the periodic-orbit
│                               residual every solver uses
├── 2_Graphic_ToolBox/          GUI tabs as classes, plus stand-alone windows
│   ├── 0_General/              session, State Plot, branch player, Info tab, style   → StatePlot
│   ├── 1_Animation/            Visualization tab (animation, trajectories, GRFs)     → AnimateSolution
│   ├── 2_Continuation/         Solve and Continuation tabs, previews                 → RootSolver, ContinuationMonitor
│   ├── 3_Floquet/              Floquet tab, unit circle, multiplier trace            → FloquetPlot, FloquetMonitor
│   └── 4_Oscillator/           Oscillator Plot tab (leg phase cycles)                → OscillatorPlot
├── 3_Numerical_Search/
│   ├── 0_Root_Solving/         solve one orbit; seeds, noise, second seed, gait of a seed
│   ├── 1_Continuation_Algorithm/  1D continuation, parameter transport, 2D scans
│   ├── 2_Floquet_Algorithm/    Poincaré map, Floquet matrix, analysis along a branch,
│   │                           critical-orbit refinement, branch switching, contact margins
│   └── 3_Event_Maps/           follow a crossing or a fixed-speed orbit to new parameters;
│                               locate where a test function changes sign along a path,
│                               and trace that sign change as a curve in a parameter plane
├── 4_Solution_Management/      gait identification, canonical apex, duplicate removal,
│                               file names and result folders
├── P1_Breaking_Symmetries_Leads_to_Diverse_Qudrupedal_Gaits/   project 1 data
└── P2_All_Common_Quadrupedal_Gaits/                           project 2 data (sorted by gait)
```

## Branch files

A branch file is a `.mat` file with a numeric variable `results`; each
column is one periodic solution:

| Rows | Contents |
| --- | --- |
| 1–13 | states `dx`, `y`, `dy`, `phi`, `dphi`, `alphaBL`, `dalphaBL`, `alphaFL`, `dalphaFL`, `alphaBR`, `dalphaBR`, `alphaFR`, `dalphaFR` |
| 14–22 | event times from the stored apex: `tBL_TD`, `tBL_LO`, `tFL_TD`, `tFL_LO`, `tBR_TD`, `tBR_LO`, `tFR_TD`, `tFR_LO`, period `T` |
| 23–29 | parameters `kl` (k_leg), `ks` (k_swing), `J` (J_pitch), `ll` (l_leg), `osa` (phi_neutral), `lb` (l_b), `krl` (k_r_leg) |

Every stored solution is written at its **canonical apex**
(`PoincareSectionRegulation`): the highest apex of the stride, or the apex
with the largest pitch rate for orbits whose hind and fore mid-stances are
0.3–0.7 of a stride apart. The continuation saves its columns this way;
`section_info` (1×N) records the apex choice. Other variables a file may
hold: `flags`, `info` / `continuationInfo` (continuation log path,
settings), `scanInfo` (2D scans), `source_file` / `source_columns`
(provenance of sorted files).

### Poincaré sections

The section where a stride starts is a definition you pass around,
built by `PoincareSection(label)`. The functions below take it as an
argument, so a new section type can be added without changing them:

| Label | The stride starts at |
| --- | --- |
| `apex` (= `apex/option2`, the default) | the canonical apex (above) |
| `apex/highest` | the highest apex |
| `apex/target` | the apex nearest the phase `TargetPhaseBL` (one value, or one per column) |
| `touchdown/<leg>`, `liftoff/<leg>` | that leg's touchdown or liftoff; leg = `BL`, `FL`, `BR`, `FR` |

At a touchdown or liftoff section:

- that event's time is exactly 0;
- rows 1–13 hold the state just **before** the resets at t = 0;
- other events within 1e-8 of a stride are tied and also set to 0.

The definition also holds the acceptance tolerances: crossing rate ≥ 1e-2,
and other events ≥ 1e-4 of a stride away.

| Job | Function |
| --- | --- |
| crossings of a section on one stride (time, rate, ties, mode) | `SectionCrossings(Z, Para, sec)` |
| orbit residual at a section | `PoincareSectionResidual(Z, Para, sec)` |
| re-anchor and polish a branch at a section | `[results, info] = PoincareSectionShift(results, sec)` |
| check a branch at a section (on section, residual, ties, live breaks) | `[T, summary] = PoincareSectionCheck(results, sec)` |
| return map and Floquet from any section | `SectionReturnMap_Quadruped_v2`, `SectionFloquet_Quadruped_v2` |

The project data, the continuation, `FloquetAnalysis_Quadruped_v2`, the GUI
and `Gait_Identification` still use the canonical apex.

**Why BL touchdown was tested.** The canonical apex can move to another apex
of the same orbit, which leaves breaks in the drawn branch lines. The audit
in `P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Branch_Breaks/README.md`
compares BL touchdown with the canonical apex on all 91 branch files. Its
*Backup plan* section has the details.

- **Body coordinates.** BL touchdown removes every break in them. The rate
  of a leg whose touchdown passes through t = 0 still jumps, so continuity
  checks use the live check, which skips those rates.
- **Floquet.** No single section works on every orbit. A touchdown section
  cannot be differentiated where BL is tied with BR (every bound). An apex
  section fails near apex folds. Every section fails next to a tangential
  touchdown, where the stride map has a real pole. A section-free
  monodromy pencil worked on all tested columns.
- **Review copies.** Copies of all branch files at BL touchdown are in
  `2_Asymmetrical_Gaits/Audit/Branch_Breaks/Sections/touchdown_BL/`.

## Gaits

`Gait_Identification` labels a solution from its event timings (equal
when within 1e-8 of a stride):

```matlab
[name, abbr, color, linestyle, info] = Gait_Identification(results(:, k));   % one solution
[name, abbr] = Gait_Identification(results);                                % a branch
```

- **Symmetrical** (Hildebrand: in the hind and the fore pair the right leg
  follows the left by exactly half a stride): `PC`, `TR`, `TL`, with `-W`
  (walk) / `-A` (amble).
- **Asymmetrical**: pattern + suspension + number of flight phases, e.g.
  `BE2`, `FG1`, `FN2`, `PK1`, `APC1`.

| Pattern | Gait | Legs together |
|---|---|---|
| `PK` | pronking | all four |
| `B` | bounding | hind pair, fore pair |
| `APC` / `ATR` | asymmetrical pace / trot | left, right pairs / diagonal pairs |
| `F` | half-bound, fore legs spread | hind pair only |
| `H` | half-bound, hind legs spread | fore pair only |
| `G` | gallop | none |

Suspension at the stored apex: `G` gathered (feet closer together than the
hips), `E` extended (farther apart), `N` neutral (spacings differ by less
than 0.05 leg lengths); for `PK`, `APC`, `ATR` only `G` or `E` (legs
spread), never `N`. A gait whose mean speed over the stride is zero (needs
the parameter rows) gets `IP` (in place) after the pattern: `PKIP1` is
pronking in place, `PKIPG1` the same with gathered legs. A branch gets the most
common label of 10 columns spread along it. In plots a branch is coloured
by its pattern and drawn solid; in the GUI, right-click its name under Plotted
Datasets to change the line style, colour or width. Two seeds have
"the same gait" (continuation seed pairs) when pattern and suspension agree;
the flight count may differ.
Left/right relabellings of an orbit (e.g. BL and BR swapped) are distinct
solutions: they are kept and never removed as duplicates.

## Names

```
[C<k>_]<abbr>[_<tag>]_<kl>_<ks>_<J>[_<key><value>][_dup<n>].mat
e.g. C1_BE2_10_20_2.mat   C2_HG2_H_10_20_2.mat   FG1_10_20_2p5_lb0p6.mat
```

- `<kl>_<ks>_<J>`: the branch's own parameters, always. `ll`, `osa`, `lb`,
  `krl` follow as `_<key><value>` only when not at their defaults (1, 0, 0.5, 1).
- No decimal point or minus sign: `2.5` → `2p5`, `-0.5` → `n0p5`
  (`FileValueToken`; `FileTokenValue` reads a value back).
- `C<k>_`: the continuum (below). A 2D scan or a parameter-varying run
  keeps the name of the branch it started from, prefix included
  (`C2_HG2_H_10_20_2` scanned to J = 2.5 → `C2_HG2_H_10_20_2p5`). Other new
  branches (1D continuation, rays) are named after their own label without
  a prefix; `C<k>_` is added when a branch is sorted.
- `<tag>`: `_L` / `_H` (low / high speed) when two branches of one continuum
  get the same name; `_M`, or numbers, when there are more.
- `_dup2`, `_dup3`, … when a name is taken.

`BranchFileName(results)` builds a name, `BranchNameParts(name)` reads one
back. Typed names in the GUI are cleaned the same way (`2.5` → `2p5`).

## Data folders

The GUI works on one **data folder** at a time: the branch files directly in
it are the datasets. Everything derived from them goes into subfolders whose
names start with `_` (`ResultFolder`); each subfolder is a data folder of its
own, so its branches can be opened and analysed the same way.

| Subfolder | Contents | Written by |
|---|---|---|
| `_Floquet/` | `<branch>_floquet.mat`/`.log`, `_partial.mat`, `_critical.mat`, `_switching.mat` | Floquet tab, `BranchFloquetFiles` |
| `_Continuation/` | 1D-continuation and parameter-varying branches, their temporary file and debug log | Continuation tab (1D, Para) |
| `_Rays/` | branches continued from Floquet rays (and their debug logs) | Floquet tab, Branch Switching |
| `_Scans/<run>/` | one 2D-scan run: branches, `scan_manifest.mat`, `scan_source.mat`, logs | Continuation tab (2D), `NumericalContinuation2D_Quadruped_v2` |
| `_Solved/` | single solved solutions (`Solved_<branch>_<index>_<gait>.mat`) | Solve tab |
| `_Media/` | saved State Plots, oscillator GIFs, `GIF/`, `Video/`, `Keyframes/` | Info, Oscillator Plot, Visualization tabs |

A Floquet spectrum is found by the branch's file name and checked against
its `results`: a renamed branch needs its `_Floquet` files renamed too, a
changed branch is reported stale.

### Project 2

```
P2_All_Common_Quadrupedal_Gaits/
├── 0_Road_Map/                 original road map (not modified)
├── 1_Symmetrical_Gaits/        none found yet (README)
└── 2_Asymmetrical_Gaits/       README with the full conventions, name_map.csv (earlier names)
    ├── C1/                     continuum 1: pronking and the gaits branching from it
    │   └── _Floquet/           spectra of the nine branches, Bifurcation_Audit/
    ├── C2/                     continuum 2: gaits with an additional flight phase
    ├── 10_20_2/                the set of C1/ and C2/ built again as a tree (C0, C1, C2), bounding in place included
    ├── 10_20_0p85_ll0p65/      the same tree at pitch inertia 0.85, leg length 0.65 (C0, C1, C2)
    ├── 10_20_0p85_ll0p7/       … and leg length 0.70 (the reference set)
    ├── 10_20_1_ll0p8/          … at pitch inertia 1.0, leg length 0.80
    ├── Tree_Build/             scripts that build, check and compare these four trees
    ├── Event_Maps/             where features of the tree switch in the (J, ll) plane (plan, Phase 11a)
    └── Audit/Regulation_Audit/ how the branches were regulated from 0_Road_Map
```

To add a branch to a continuum: check it (gait label, Floquet tab), move it
into `C1/` or `C2/` with the prefix, add `_L`/`_H` if the name is taken, and
move or recompute its `_Floquet` files. Raw branches from elsewhere can be
brought to the canonical apex and cleared of repeated orbits with
`RegulateBranchFolder(src, dst)`.

## The GUI

**Data Info** (top): **Select Folder**, choose a file, **Plot** / **Plot All**,
**Delete All** (removes lines, never files); **Fixed** / **Varying
Parameter** colour and filter branches by a parameter. **State Plot**:
choose the state for each axis (a third coordinate gives a 3-D view);
hover to read a solution, click to select it. **Status** (bottom): progress,
output paths, errors.

| Tab | What it does |
|---|---|
| **Info** | Plotted datasets (select / remove), solution info, axis limits (**Roadmap** limits), aspect ratio, view, **Save Plot** (PNG/PDF to `_Media`). |
| **Visualization** | The selected solution in motion: animation with its periodic orbit, torso and leg trajectories, ground-reaction forces; stride slider, **Run** / **Stop**; GIF, MP4 and PDF keyframes to `_Media`. |
| **Solve** | Seed from the cursor or a branch index; edit states, timings, parameters (Tune); solver settings; noise (Percent / Absolute, **Apply Noise**); **Plot Predicted**, **Solve For Solution** (residual, gait, apex, contact rules), **Plot Solved**, **Save Solved Solution** (`_Solved`). |
| **Continuation** | First seed (cursor, index, percentage or the Solve tab's solution), state **Radius**, **Solve Second Seed** (same gait required), **Plot Sol Pair**. **Contact rules** (one setting for all runs, also the Floquet tab's rays): **Physical** (legs push, mean speed not negative, legs land retracting) or **Bifurcation search** (legs may pull, speeds may turn negative); a run stops at the first solution that breaks a rule that is not allowed. **1D**: continue the branch through the pair (name field empty = named after the branch found). **Para**: move the pair to a target parameter value, then continue there (suggested name: the source's name at the target). **2D**: one branch per target value; resumes earlier runs. **Pause** / **Stop** act after the current step. |
| **Floquet** | **Spectrum**: Analyze / Resume / Recompute the selected branch, multipliers on the unit circle and along the branch, shared player with the Oscillator Plot. **Bifurcations**: detected crossings, **Refine** to the critical orbit (marked in the State Plot). **Branch Switching**: **Find Rays** at a refined +1 orbit, **Continue Selected** (saved in `_Rays`, plotted). |
| **Oscillator Plot** | Touchdown / liftoff phases of the four legs along the branch; index, speed, **Play** / **Pause** / **Reset**; GIF to `_Media`. Moving the index moves the selected solution in every tab. |

Scripted control (for tests): `[fig, api] = SLIP_Quadruped_GUI('Visible', 'off')`
returns handles such as `api.LoadDataset(folder, name)`, `api.SelectIndex(k)`,
`api.GetState()`, `api.AnalyzeBranch()`, `api.RefineRows(rows)`,
`api.FindRays(radius)`, `api.ContinueRays(rows, steps, radius, name)`,
`api.SetContactPreset(preset)`, `api.ContinuationOptions(title)`.

## Stand-alone windows

Each opens one part of the GUI for a file (paths relative to `SLIP_Quadruped`):

```matlab
f = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1/C1_BE2_10_20_2.mat';
StatePlot('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1')   % branches of a folder
AnimateSolution(f, 120)        % column 120 in motion (recordings to _Media)
OscillatorPlot(f, 120)         % leg cycles along the branch
RootSolver(f, 120)             % Solve controls with this seed; app.Solve(), app.Result()
FloquetPlot(f)                 % stored spectrum (from _Floquet) with its player
```

`ContinuationMonitor('Title', name)` and `FloquetMonitor('Title', name)`
return callbacks / run options that show a scripted continuation or Floquet
analysis live, with Pause / Stop.

## Scripts

```matlab
file = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1/C1_FE1_10_20_2.mat';
S = load(file);
X1 = S.results(1:22, 100);  X2 = S.results(1:22, 101);  Para = S.results(23:29, 100);
[~, abbr] = Gait_Identification(S.results)                   % "FE1"

% Solve one orbit from a perturbed seed, written at its canonical apex
guess = EventTimingRegulation(PerturbSeed_Quadruped_v2(X1, 1, 'Percent'));
[X, info] = SolvePeriodicOrbit_Quadruped_v2(guess, Para);    % check info.accepted
X = CanonicalApexSolution_Quadruped_v2(X, Para);

% Continue the branch from two neighbouring solutions; save it by the convention
folder = ResultFolder(fileparts(file), 'Continuation');      % C1/_Continuation
opts = struct('DirectionCount', 1, 'PreserveSeedOrder', true, 'MaxIterationsPerDirection', 20, ...
    'ResetFigureOnStart', false, 'ClearCommandWindow', false, 'IlluSols', false, ...
    'TemporarySolutionFile', fullfile(folder, 'solution_temp.mat'), ... % its debug log goes there too
    'DeleteTempSolOnFinish', true);
[results, flags, cinfo] = NumericalContinuation1D_Quadruped_v2(X1, X2, Para, 0.05, [], opts);
name = BranchFileName(results, '', folder);                  % e.g. FE1_10_20_2.mat
save(fullfile(folder, name), 'results', 'flags', 'cinfo');

% Floquet multipliers along it, stored where the GUI's Floquet tab finds them
files = BranchFloquetFiles(folder, name);
if ~isfolder(files.folder), mkdir(files.folder); end
[F, fflags] = FloquetAnalysis_Quadruped_v2(results, [], [], ...
    struct('OutputFile', files.analysis, 'Verbose', false));   % log: <branch>_floquet.log
```

| Task | Function |
|---|---|
| gait of a solution or branch | `Gait_Identification`, `SeedGait_Quadruped_v2`, `SeedGaitsMatch_Quadruped_v2` |
| solve one orbit | `SolvePeriodicOrbit_Quadruped_v2`, `RootSolverOptions_Quadruped_v2`, `CanonicalApexSolution_Quadruped_v2` |
| second seed at a radius | `SeedAtRadius_Quadruped_v2` |
| continue a branch | `NumericalContinuation1D_Quadruped_v2(X1, X2, Para, radius, numOPTS, runOptions)`; contact rules in `runOptions` (`AllowTension`, `AllowNegativeSpeed`, `RequireRetraction`, or `AdmissibilityPreset = 'search'`) |
| contact rules of solutions | `ContactAdmissibility` (leg force, mean speed, energy, retraction), `ContinuationAdmissibilitySettings`; where a rule changes verdict along a branch: `RuleBoundaryRefinement_Quadruped_v2(results, columns, rule)` |
| move a seed pair in a parameter | `ParameterInterimSearch_Quadruped_v2`, `ReconditionSeedPair_Quadruped_v2` |
| scan a parameter | `NumericalContinuation2D_Quadruped_v2(source, targets, key, radius, [], numOPTS, scanOptions)` with `source = struct('BranchFile', file, 'SeedIndices', [i i+1])`; runs go to `_Scans` |
| move every branch of the current folder to a new parameter value | `ParameterVarying2D_Quadruped_v2(value, key, radius, numOPTS, runOptions)` (saves in the current folder) |
| Floquet multipliers along a branch | `FloquetAnalysis_Quadruped_v2(results, [], [], runOptions)`; one orbit: `FiniteDifferenceMethod_Quadruped_v2` |
| refine a crossing, switch branches | `CriticalOrbitRefinement_Quadruped_v2`, `BranchSwitching_Quadruped_v2` |
| the daughters of a branch in one call | `BranchDaughters_Quadruped_v2(branchFile, knownFolders, outFolder, opts)` |
| apexes, canonical apex, duplicates, mirror image | `ApexStructure`, `PoincareSectionRegulation`, `OrbitSignature`, `RegulateBranchFolder`, `MirrorOrbit` |
| Poincaré sections (apex, touchdown or liftoff of a leg) | `PoincareSection`, `SectionCrossings`, `PoincareSectionResidual`, `PoincareSectionShift`, `PoincareSectionCheck`, `SectionReturnMap_Quadruped_v2`, `SectionFloquet_Quadruped_v2` |
| the bifurcation tree of a data folder | `BifurcationTreePlot(folder)` (reads `bifurcation_tree_edges.csv`; `'Rays', 'hide'` for stored branches only) |
| names and folders | `BranchFileName`, `BranchNameParts`, `FileValueToken`, `FileTokenValue`, `ResultFolder`, `BranchFloquetFiles` |

Each function's help (`help <name>`) gives its inputs, outputs and options.

## Open items

- The bifurcation tree of the asymmetrical gaits, rooted at the gaits in
  place (`C0`), is built at (10, 20, 2), at (10, 20, 0.85) with leg length 0.65 and
  0.70, and at (10, 20, 1.0) with leg length 0.80 (`P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits`, the two sections on
  trees); what is still open is listed there and in
  `BUILD_PLAN_Asymmetrical_Bifurcation_Tree.md`. The reference set
  is (10, 20, 0.85) with leg length 0.70 (`10_20_0p85_ll0p7/`).
- `FloquetAnalysis_Quadruped_v2` also misses a +1 crossing when a complex pair becomes
  two real multipliers within the same step (`C2_BG2_10_20_0p85_ll0p7`, columns 26–27;
  a sign change of the product of 1 − λ over the non-trivial multipliers shows it).
- `FloquetAnalysis_Quadruped_v2` misses a +1 crossing when a branch stores the
  critical orbit twice (two identical columns): the crossing multiplier is
  then 1 at both and is taken for the family tangent (delayed PIP, columns
  431–432).
- The trot/pace family through PK (`APC` / `ATR`, found by branch
  switching) is continued 15 steps only and is not in the project data.
- Symmetrical gaits are not in the project-2 data; the canonical-apex
  tie-break (apex followed soonest by BL touchdown) is covered by a
  synthetic test only.
- Branches whose canonical apex switches along the way (road map `G2`,
  `F2_H`: 1–7 switches) are drawn in pieces. Storing at BL touchdown
  would remove these breaks in the body coordinates. Copies at BL
  touchdown are ready for review
  (`2_Asymmetrical_Gaits/Audit/Branch_Breaks/Sections/`).
  Switching the project data over is not decided: every file would be
  re-anchored, and readers of the stored state would need updating (GUI,
  `Gait_Identification`, Floquet files).
- Floquet multipliers depend on the stored section's regularity. They are
  rejected near apex folds, at tied touchdowns and next to tangential
  touchdowns. A section-free monodromy pencil (eig(A, B) of the
  timing-formulation Jacobian at fixed T) worked on all 52 tested columns
  and agrees with the accepted apex values. It is not yet in
  `FloquetAnalysis_Quadruped_v2`. A tangential touchdown or liftoff is a
  real pole of the multipliers at every section, not a bifurcation.
- The suspension letter depends on which apex is sampled: 17,921 orbits
  get a different letter at another flight apex. A per-flight-interval
  definition (one letter per flight, none for no-flight orbits) is proposed
  in the Branch_Breaks audit.
- Polishing moves a point along its family by about 1e-6
  (`section_info.polish_drift`).
- The continuation stop at dx > 25 prints "Torso speed faster than 15"
  (old text).
- There is no automated test suite (the validation and GUI parity tests were
  removed), so later changes are checked by hand.
- GUI: the Solve tab lives in `2_Continuation`, the Visualization tab in
  `1_Animation`; the tabs reach the GUI through structs of function handles
  (`Host`), not session events.

## Troubleshooting

- **A file does not plot:** it needs a numeric `results` with 29 rows.
- **Floquet tab says "Not analysed" for a branch that has a spectrum:** the
  spectrum must be in the data folder's `_Floquet` under the branch's file
  name; "stale" means the branch changed since the analysis.
- **Continuation will not start:** solve a new second seed after changing
  the first seed or the radius; both seeds must have the same gait
  (pattern and suspension).
- **The solver returns an invalid solution:** reduce the noise, restore the
  seed, or start from a closer branch point; check the residual in the
  Solve tab.
- **Controls are clipped:** enlarge the window; the side panels scroll.
