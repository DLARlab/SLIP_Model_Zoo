--fresh

TASK: Write the MATLAB build and check code for Phase 5a of the symmetrical-gait study of a planar quadruped model: run the existing Floquet daughter search (`BranchDaughters_Quadruped_v2`) on every computed symmetrical branch of a parameter set, store its records and rays in the right folders, write a per-set edge table, and check the results (VS5). Also change one folder name in an existing build file. I run every MATLAB command; you cannot run MATLAB.

CONTEXT:
- Repo: /Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped (MATLAB R2025b). Everything runs from this folder with the four shared folders on the path (genpath of 1_Dynamic_Frameworks, 2_Graphic_ToolBox, 3_Numerical_Search, 4_Solution_Management) plus `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build`.
- Let P2 = `P2_All_Common_Quadrupedal_Gaits`, SYM = `P2/1_Symmetrical_Gaits`, ASYM = `P2/2_Asymmetrical_Gaits`.
- Solution column (29x1): X(1:5) = dx, y, dy, phi, dphi at the stored apex; X(6:13) leg angle/rate (BL 6/7, FL 8/9, BR 10/11, FR 12/13); X(14:21) touchdown/liftoff times; X(22) period T; X(23:29) parameters P = [kl ks J ll osa lb krl]. A branch file holds `results` (29xN).
- Sets: `SYM/Sym_Build/SymSets.m` returns a struct array (fields name, P, folder, branches) for '10_20_2', '10_20_1_ll0p8', '10_20_0p85_ll0p7', '10_20_0p85_ll0p65'. `folder` is the absolute path of `SYM/<set>`.
- Branch files of a set (read only for this task):
  - `SYM/<set>/S1/` (moving gaits) and `SYM/<set>/S0/` (gaits in place). Only the `.mat` files directly in these folders are branches.
  - A computed branch has no variable `derived_from`. An image file (TR_…, TRIP_…, …_hind.mat) has `derived_from` (char, the file name of the computed branch it was renamed from) and `swap`. Detect images with `whos('-file', f)` (variable `derived_from` present and nonempty after loading it).
  - Today the computed parents per set are: in S1 `PC_<set>.mat`, `TL_<set>.mat`, `APC1_<set>[_dupk].mat`; in S0 `PCIP_<set>.mat`, `TLIP_<set>.mat` (only at '10_20_1_ll0p8') and 4 to 7 couplet families `APCIP…`/`ATRIP…`. Do not hard-code these: discover them.
  - Subfolders that exist now: `S0/_Rays/`, `S1/_Rays/` (copies of asymmetrical rays made by `BuildCouplet`, see change 1), and `SYM/<set>/_logs/` (raw checkpoints and continuation logs).
- Asymmetrical branches (read only, never write anything under ASYM): `ASYM/<set>/C0/`, `ASYM/<set>/C1/`, `ASYM/<set>/C2/` (the folders that exist).
- The daughter search: `3_Numerical_Search/2_Floquet_Algorithm/BranchDaughters_Quadruped_v2.m`. Read the whole file before writing code. In short:
  - `[edges, info] = BranchDaughters_Quadruped_v2(branchFile, knownFolders, outFolder, opts)`.
  - opts fields: Indices, Radius, RaySteps, SwapPlaneTrials, AdmissibilityPreset, RequireRetraction, MatchTolerance, SpeedRange, Root, Reuse, Verbose. An unknown field is an error.
  - It writes the Floquet spectra and the critical and switching records to `<outFolder>/_Floquet/<stem>_floquet.mat`, `_critical.mat`, `_switching.mat`, `_floquet.log` (see `3_Numerical_Search/2_Floquet_Algorithm/BranchFloquetFiles.m`), and the rays to `<outFolder>/_Rays/<name>.mat` (variables results, continuationInfo, ray; `ray.parent` is the parent path relative to Root).
  - `edges` is a table with columns parent, parent_columns, daughter, daughter_columns, dx, energy, period, multipliers, nullity, kernel_symmetry, rules_broken, status, evidence. Paths in it are relative to Root.
  - `info` has crossings (columns, original_columns, dx, mean_speed, g, status, kernel_dimension, n_rays, switch_status), other, rays (file, crossing, gait, match, image, median_distance, travelled_distance, flags, status), failures (stage, columns, ray, identifier, message), settings, files, seconds. `rays.file` and `rays.match` are absolute paths. `rays.status` is 'certified', 'new', 'undecided', 'parent' (the ray lies on the parent) or 'failed'.
  - The Floquet record `<stem>_floquet.mat` holds `results` (the parent's results as analysed), `floquet_results` (fields indices, accepted, multipliers, segment, bifurcations, …) and `info` (n_not_run, runs, repeat_representatives, …). AnalysisRuns in that file explains which columns are analysed: `Indices`, filtered by `ContactAdmissibility` (valid and meanSpeed within SpeedRange) when SpeedRange is not [-Inf Inf], with a column dropped when its orbit signature equals the previous column's within 1e-10 and the parameters agree.
  - Local functions there that the check must mirror exactly (copy them as local functions of the check, with a comment saying they mirror BranchDaughters_Quadruped_v2): MetricSignature, BranchPolyline, PolylineDistances, OrbitImage, RayImageSignatures, the image labels in SetRayMatch, and the median-distance rule of MatchRay/BestImage (window = min(20, ray columns); query = the image of the ray's first `window` columns; distance = median over the window of the distance to the stored branch's polyline). Shared functions to call: `4_Solution_Management/OrbitSignature.m`, `MirrorOrbit.m`, `ContactAdmissibility.m`, `Gait_Identification.m`.
- Patterns to follow (style, temporary-then-move saving, report writing): `SYM/Sym_Build/BuildCouplet.m`, `SYM/Sym_Build/CheckCouplets.m`.
- Machine limits: no parfor, no parpool. I run at most two MATLAB processes, each with -singleCompThread, on different sets at the same time.

CHANGES:
1. `SYM/Sym_Build/BuildCouplet.m`, function CopyRays: write the copies to `fullfile(setFolder, continuum, '_Rays_Asym')` instead of `'_Rays'`. Update any comment or help text in that file that names the old folder. No other change in this file. (I move the existing copies myself.)

2. New `SYM/Sym_Build/BuildSymDaughters.m`: `report = BuildSymDaughters(setName, parents, overrides)`.
   - setName: one of the SymSets names (error otherwise).
   - parents (optional): string array of paths relative to the set folder, e.g. "S1/PC_10_20_2.mat". Missing or empty: every computed parent of the set, S1 files first, then S0 files, each sorted by name. The literal "list" prints the parents and their options and returns without running anything. A listed parent that is an image or does not exist is an error.
   - overrides (optional struct): fields applied on top of the default options for every parent of this call (for reruns, e.g. struct('Radius', 0.05)).
   - Default options:
     - all parents: Radius 0.02, RaySteps 60, SwapPlaneTrials 24, AdmissibilityPreset 'search', RequireRetraction false, MatchTolerance 1e-3, Reuse true, Verbose true, Root = the absolute path of P2 (derive it from mfilename('fullpath')).
     - S1 parents: SpeedRange [0 9]. S0 parents: SpeedRange [-Inf Inf].
   - knownFolders: `SYM/<set>/S0`, `SYM/<set>/S1` and the existing ones of `ASYM/<set>/C0`, `C1`, `C2`.
   - outFolder: the parent's own folder (`SYM/<set>/S0` or `S1`).
   - Guard before running anything: for continuum S0 and S1, if `SYM/<set>/<continuum>/_Rays/` contains a .mat file with a variable `ray` whose `ray.parent` does not start with '1_Symmetrical_Gaits/', error 'BuildSymDaughters:ForeignRays' naming the file and saying the asymmetrical copies belong in `_Rays_Asym/`.
   - Log: `diary` to `SYM/<set>/_logs/daughters_<set>.log` (append; create `_logs` if needed; turn the diary off with onCleanup). Print a header per parent with its options.
   - For each parent, inside try/catch:
     - call BranchDaughters_Quadruped_v2;
     - save `SYM/<set>/_logs/daughters/<continuum>_<stem>_daughters.mat` (temporary file, then move) with variables: parent (path relative to P2, '/' separators), set, continuum, options (as passed, with Root replaced by '.'), edges, crossings (info.crossings), rays (info.rays), other (info.other), failures (info.failures), files (info.files with every path made relative to P2), seconds, status ('done'), message (''), created (datestr(now, 'yyyy-mm-dd HH:MM:SS')). Convert rays.file and rays.match to paths relative to P2 ('' stays ''). No absolute path may remain in this file.
     - on error: save the same file with status 'error', message = the error report (getReport(ME, 'basic')) with the absolute P2 prefix removed, empty edges/crossings/rays/failures; print it; continue with the next parent.
   - After the loop, write `SYM/<set>/symmetrical_daughter_edges.csv`: the edges of every computed parent of the set whose daughters file exists with status 'done' (not only the parents of this call), in the default parent order, with a first column `set`. Use writetable (temporary file, then move).
   - report: struct array, one per parent of this call, with fields parent, status, seconds, n_crossings, n_rays, n_certified, n_new, n_undecided, n_parent, n_failed_rays, n_failures, message. Print it as a table at the end.

3. New `SYM/Sym_Build/CheckSymDaughters.m`: `[pass, summary] = CheckSymDaughters(setNames, outFile)` — the VS5 check.
   - setNames: string array, default all four sets. outFile (optional): also write the report there. Every path in the report is relative to P2.
   - Per set, for every computed parent (same discovery rule as the build):
     a) The daughters file exists with status 'done', else FAIL ('missing' or the error message).
     b) Spectra current: `<continuum>/_Floquet/<stem>_floquet.mat` exists, its `results` equals the parent file's `results` (isequaln), info.n_not_run == 0. Expected columns: as AnalysisRuns with the options saved in the daughters file (Indices default 1:N). Every expected column is in floquet_results.indices or is a repeat (its MetricSignature(OrbitSignature(...)) within 1e-10 of the previous expected column's, same parameters). FAIL otherwise. Report the number of analysed columns and the runs of consecutive rejected columns (floquet_results.accepted false): each run's first and last column and length; mark runs of length >= 3 as 'check by hand' (not a FAIL).
     c) Crossings: each entry of `crossings` must be refined (status 'refined', or 'bracket' with |g| <= 1e-4) and switched (switch_status starts with sprintf('%d branch(es) found', n_rays)), else FAIL. Report per crossing: columns, mean_speed, dx, g, status, kernel_dimension, n_rays, switch_status. A kernel_dimension >= 2 is listed under 'check by hand' (not a FAIL).
     d) Rays: for each ray: the ray file exists (relative to P2), else FAIL. status 'failed' is a FAIL.
        - certified and parent: load the matched branch (match, relative to P2) and the ray file; recompute the median distance for the recorded image as described in CONTEXT; FAIL unless it is <= MatchTolerance and within 1e-9 of the recorded median_distance.
        - new and undecided: recompute the nearest stored branch over the same known folders as the build (MAT files directly in them with a 29-row results whose parameter rows match the ray's column 1 within 1e-9, the parent included), over all images (8 when P(27:29) of the ray is [0; 0.5; 1] within 1e-12, else 4), with the same median rule. Report its file, image and distance. For a new ray, FAIL as 'stale' if that distance is now <= MatchTolerance.
        - undecided: report the reason: fewer than 3 ray columns, a non-finite signature in the window, or travelled_distance < 10*MatchTolerance (give the numbers).
        - Report per ray: crossing index, file, gait, status, match or nearest, image, distance, the ray's column count, mean-speed range and energy range (ContactAdmissibility), the unique column labels in order of first appearance (Gait_Identification on the ray), the number of columns failing push / retract (ContactAdmissibility fields push, retract), and its flags.
     e) failures: list every entry of `failures`. A failure of stage 'refinement', 'switching' or 'ray' is a FAIL (they also show up in c/d); stage 'continuation' is reported only.
     f) Images: list the image files of the set and the computed file each was derived from (for Phase 6).
   - Per set: `SYM/<set>/symmetrical_daughter_edges.csv` exists and its row count equals the sum of the edges of the parents' daughters files, else FAIL.
   - Expected at '10_20_2' only: the parent 'S1/PC_10_20_2.mat' has a refined crossing with mean_speed within 0.752 ± 0.02 and one within 2.172 ± 0.02, and at each of the two at least one certified ray whose match is `SYM/10_20_2/S1/TL_10_20_2.mat` or `SYM/10_20_2/S1/TL_10_20_2_hind.mat`. FAIL otherwise, with what was found near those speeds.
   - Output: per set a section with one block per parent (b to e), then the 'check by hand' list, the new-daughter list (all new rays of the set, one line each), the image list, and 'Set <name> pass 1/0'. At the end 'All checks pass 1/0' and the number of sets. summary: struct per set with the counts and lists above.

CONSTRAINTS:
- Only change `SYM/Sym_Build/BuildCouplet.m` (change 1) and create the two new files. Do not edit any other file, in particular nothing in 1_Dynamic_Frameworks, 2_Graphic_ToolBox, 3_Numerical_Search, 4_Solution_Management, or anything under ASYM.
- No new dependencies or toolboxes beyond what the repo already uses. No parfor/parpool.
- Don't commit, push, stash or create branches.
- Keep existing behavior except where CHANGES says otherwise. Match the style of BuildCouplet.m / CheckCouplets.m (header help text, local functions, temporary-then-move saving).
- No absolute paths in any file the code writes, apart from what BranchDaughters_Quadruped_v2 itself writes into `_Floquet/` and `_Rays/`.

TESTS (I will run these; you cannot run MATLAB, so read the code carefully for errors instead):
- `BuildSymDaughters('10_20_2', "list")`
- `BuildSymDaughters('10_20_2', "S0/APCIPE1_10_20_2.mat")` (50 columns, a few minutes), then `CheckSymDaughters("10_20_2")` (expected to FAIL only for the missing parents and the set-4 expectation).
- Then the full runs, two sets at a time, and `CheckSymDaughters()`.

DONE WHEN:
- The three files are as described, every option and output named above is implemented, and the code has no syntax errors or calls to functions that do not exist.

REPORT BACK: the files you changed, anything you could not implement as written, and anything you were unsure about (in particular how you mirrored the matching math and the expected-column rule).
