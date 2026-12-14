--fresh

TASK: Write the MATLAB code for slice 5b.1 of the symmetrical-gait study of a planar quadruped model: sort every ray that the Phase 5a daughter search produced, with a speed-aware orbit signature, into groups (one group = one daughter up to the model's symmetries), match each group against the stored branches, flag which groups are to be continued, and check the result (VS5b.1). Three new files; no existing file changes. I run every MATLAB command; you cannot run MATLAB.

CONTEXT:
- Repo: /Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped (MATLAB R2025b). Everything runs from this folder with the four shared folders on the path (genpath of 1_Dynamic_Frameworks, 2_Graphic_ToolBox, 3_Numerical_Search, 4_Solution_Management) plus `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build`.
- Let P2 = `P2_All_Common_Quadrupedal_Gaits`, SYM = `P2/1_Symmetrical_Gaits`, ASYM = `P2/2_Asymmetrical_Gaits`.
- Solution column (29x1): X(1:5) = dx, y, dy, phi, dphi at the stored apex; X(6:13) leg angle/rate (BL 6/7, FL 8/9, BR 10/11, FR 12/13); X(14:21) touchdown/liftoff times; X(22) period T; X(23:29) parameters P = [kl ks J ll osa lb krl]. A branch or ray file holds `results` (29xN).
- Sets: `SYM/Sym_Build/SymSets.m` returns a struct array (fields name, P, folder, branches) for '10_20_2', '10_20_1_ll0p8', '10_20_0p85_ll0p7', '10_20_0p85_ll0p65'. `folder` is the absolute path of `SYM/<set>`. At all four sets P(27:29) = [0 0.5 1], so the mirror is a symmetry (8 images).
- Phase 5a outputs, per set (read only for this task):
  - Records: `SYM/<set>/_logs/daughters/<S0|S1>_<stem>_daughters.mat`, one per parent branch, written by `SYM/Sym_Build/BuildSymDaughters.m` (read it). Variables: parent (path relative to P2, e.g. '1_Symmetrical_Gaits/10_20_2/S0/PCIP_10_20_2.mat'), set, continuum ('S0' or 'S1'), options, edges, crossings, rays, other, failures, files (paths relative to P2), seconds, status ('done' or 'error'), message, created.
  - `crossings` fields: columns, original_columns, dx, mean_speed, g, status, kernel_dimension, n_rays, switch_status.
  - `rays` fields: file (relative to P2), crossing (index into crossings), gait, match (relative to P2 or ''), image (one of the 8 labels below), median_distance, travelled_distance, flags, status ('certified', 'new', 'undecided', 'parent', 'failed').
  - Ray files: `SYM/<set>/<S0|S1>/_Rays/<name>.mat`, variables results (29xN, N is 62 here; columns 1 and 2 are the switching seeds at distances Radius and 2*Radius from the critical orbit), continuationInfo, ray (fields parent, columns, number, dx, mean_speed, symmetry).
  - Known 5a flaw: two crossing records in the same column pair can point at the same ray file (at '10_20_2' S0/PCIP, column pairs [195 196] and [601 602]). So several (record, ray) entries can share one file.
  - Critical orbits: `SYM/<set>/<S0|S1>/_Floquet/<stem>_critical.mat`, variable `critical` (struct array; fields key, type, columns, mode, ends, record, Zc, Para, info). For a crossing of a record, the critical entry is the one with isequal(entry.record.columns, crossing.columns) and entry.Zc(1) == crossing.dx (crossing.dx was set to entry.Zc(1)). The critical orbit is [entry.Zc; entry.Para] (29x1). See RefineCrossing and the main loop in `3_Numerical_Search/2_Floquet_Algorithm/BranchDaughters_Quadruped_v2.m`.
- Branch files (read only):
  - `SYM/<set>/S0/*.mat` and `SYM/<set>/S1/*.mat` (only files directly in these folders). Computed branches have no variable `derived_from`; images (TR_…, TRIP_…, …_hind.mat) have `derived_from` (char, the file name of the computed branch, nonempty) and `swap`.
  - Asymmetrical branches: `ASYM/<set>/C0/*.mat`, `C1/*.mat`, `C2/*.mat` (only files directly in these folders, the folders that exist). Asymmetrical rays: `ASYM/<set>/C0|C1|C2/_Rays/*.mat`. Never write anything under ASYM. Skip `SYM/<set>/S0|S1/_Rays_Asym/` (copies of asymmetrical rays).
  - Use a file only if it has a 29-row `results` whose parameter rows equal the set's P within 1e-9; list skipped files in the output.
- Shared functions to call (do not change them): `4_Solution_Management/OrbitSignature.m` (23xN phase-invariant signature: rows 1:7 parameters, 8 log T, 9 log energy, 10:23 cos/sin of event phases), `MirrorOrbit.m`, `ContactAdmissibility.m` (field meanSpeed, valid), `Gait_Identification.m` (second output is the abbreviation, e.g. 'PC', 'PCIP-W', 'TL-A', 'APC0', 'APCIPE2', 'GE1', 'GIPN2', 'PKIP').
- Local functions of `BranchDaughters_Quadruped_v2.m` to copy where needed (with a comment that they mirror it): MetricSignature, BranchPolyline, PolylineDistances, OrbitImage, and the image labels in SetRayMatch: {'identity', 'hind swap', 'fore swap', 'hind and fore swaps', 'mirror', 'mirror of hind swap', 'mirror of fore swap', 'mirror of hind and fore swaps'}.
- Why this slice exists: the 5a match uses OrbitSignature, which has no speed. A pace that moves slowly away from a pace in place therefore stays within 1e-3 of it, and 5a left such rays 'parent' or 'undecided'. Adding the mean speed as a row fixes this. Checked by hand (median distance over all ray columns, speed-aware): the ray `S0/_Rays/PC-W_10_20_0p85_ll0p65_dup2.mat` lies 3.0e-5 from `S1/PC_10_20_0p85_ll0p65.mat`, while `PC-W_10_20_0p85_ll0p65.mat` lies 0.11 from it.
- Patterns to follow (style, header help, local functions, temporary-then-move saving, report writing, no absolute paths in outputs): `SYM/Sym_Build/BuildSymDaughters.m`, `SYM/Sym_Build/CheckSymDaughters.m`.
- Machine limits: no parfor, no parpool. I run at most two MATLAB processes, each with -singleCompThread, on different sets.

CHANGES:
1. New `SYM/Sym_Build/SpeedSignature.m`: `[S, info] = SpeedSignature(results, imageIndex)`.
   - results 29xN; imageIndex integer 1..8 (default 1), as OrbitImage in BranchDaughters (bit 1 hind swap, bit 2 fore swap, bit 3 mirror via MirrorOrbit). Error if imageIndex >= 5 and P(27:29) is not [0; 0.5; 1] within 1e-12 in every column.
   - S is 24xN: rows 1:23 = MetricSignature(OrbitSignature(image)); row 24 = the mean speed: ContactAdmissibility(results).meanSpeed of the original columns (one call for all columns), negated for imageIndex >= 5 (the mirror reverses the direction of travel; leg swaps do not change it). A column whose rows 1:23 are not finite or whose admissibility is not valid is all NaN.
   - info.meanSpeed (1xN, the original's), info.residual (from OrbitSignature), info.valid (1xN logical).
   - Distances between signatures are Euclidean norms of the 24-row difference.

2. New `SYM/Sym_Build/SortSymRays.m`: `report = SortSymRays(setName, mode)`.
   - setName: one SymSets name (error otherwise). mode (optional): 'Refresh' recomputes every cached signature.
   - Rays: one row per distinct ray file referenced by any (record, ray entry) of the set's 5a records with status 'done'. A row keeps the list of all (record, crossing index, ray index, 5a status) entries that reference it, and a flag `shared_file` when more than one crossing references it. Rays whose file is missing are rows with status 'missing'.
   - Known branches: as in CONTEXT (SYM S0/S1 and ASYM C0/C1/C2 branch files). Asymmetrical rays: the ASYM `_Rays` files.
   - Signature cache: for every known branch file and every asymmetrical ray file, the identity SpeedSignature of its results, saved in `SYM/<set>/_logs/signatures/<P2-relative path with '/' replaced by '__'>.mat` with variables source (path relative to P2), bytes and datenum (from dir of the source), signature, created. Reuse when bytes and datenum match, else recompute (and always with 'Refresh'). Ray signatures (all 8 images per ray) are computed fresh and saved in the output MAT, not in the cache.
   - Per ray row:
     - label: Gait_Identification abbreviation of the last column; class from the label: 'symmetrical' if it matches ^(PC|TR|TL)(IP)?(-W|-A)?$, 'couplet' if ^(APC|ATR)(IP)?[EGN]?\d*$, 'pronking' if ^PK, else 'asymmetrical'. Also the list of distinct labels along the ray in order of first appearance.
     - speeds: mean speed at the last column, min and max over the ray; in_place = all |meanSpeed| <= 1e-6 (valid columns); energy at the last column (ContactAdmissibility energy).
     - critical orbit: as in CONTEXT, from the first referencing entry's record and crossing; if it cannot be found, use the ray's column 1 and set a flag `critical_from_column1`.
     - travel = distance between the identity SpeedSignature of the critical orbit and of the ray's last column.
     - match against known branches: d(ray, branch) = min over the 8 images of the ray of the median, over the ray's valid columns, of the distance from the image's signature column to the branch's polyline (BranchPolyline/PolylineDistances on the cached signature). Also record the max over the columns for the best image. The best branch is the one with the smallest d.
     - status: 'missing' (file), else 'undecided' if travel < 0.01 or fewer than 3 valid columns; else 'parent' if the best branch is the ray's own parent file or an image of it (image = a file whose derived_from names the parent's file name, or the computed file the parent was derived from) and d <= 1e-3; else 'certified' if d <= 1e-3; else 'new'.
     - nearest asymmetrical ray: the same d against every ASYM `_Rays` file; report its file and d, and `asym_ray_match` = d <= 1e-3.
   - Groups (per set): a union-find over the ray rows. Two rows a and b are linked when both have status 'certified', 'parent' or 'new' (travel >= 0.01, at least 3 valid columns) and min(d(a -> b), d(b -> a)) <= 1e-3, where d(a -> b) is the d above with b's identity signature as the polyline. Rows with status 'undecided' or 'missing' stay alone.
   - Group status: 'certified' (every member certified, all on the same branch family: one computed file and its images), 'parent' (every member parent), 'new' (every member new), 'undecided' (a single undecided member), 'missing', else 'conflict'. Group match: the family's computed file and the best member's file, image and d. Group class: the members' class if they agree, else 'mixed'.
   - Action per group:
     - 'none' for certified and parent;
     - for new: 'continue' if the class is 'symmetrical' or 'couplet'; 'continue' if the class is 'asymmetrical' and every member's parent record has continuum 'S1'; else 'list';
     - for undecided: 'extend' if the class is 'symmetrical' or 'couplet', else 'list';
     - 'check' for conflict, mixed class or missing.
     - The reason, in words, in a column.
   - Seed: for actions 'continue' and 'extend', the member with the largest travel (ties: first in sorted file order).
   - Output:
     - `SYM/<set>/symmetrical_ray_groups.csv` (writetable, temporary then move), one row per ray file, columns: set, group, group_status, action, seed (true/false), ray, parent, continuum, crossings (e.g. '195-196 #2; 195-196 #3'), kernel_dimension, status_5a (the 5a statuses joined by '/'), status, label_end, labels, class, in_place, speed_end, speed_min, speed_max, energy_end, travel, match (best known branch file), image, median_distance, max_distance, asym_ray, asym_ray_distance, shared_file, critical_from_column1, reason. Paths relative to P2.
     - `SYM/<set>/_logs/ray_groups_<set>.mat`: variables rays (struct array with the same fields plus the signatures of the 8 images and the critical orbit's signature), groups (struct array: id, status, action, class, members (row indices), seed, match, image, median_distance, reason), known (list of known files with bytes, datenum, cache file, and skipped files with the reason), options (the thresholds), created. No absolute paths.
     - Print a summary: counts of rows and groups by status and action, then one line per group (id, status, action, class, labels, speed range, max travel, members, seed, match or nearest and d).
   - report: struct with fields set, n_rays, n_groups, counts (by status and by action), groups (the group lines as a table), seconds.

3. New `SYM/Sym_Build/CheckRayGroups.m`: `[pass, summary] = CheckRayGroups(setNames, outFile)` — the VS5b.1 check. setNames: string array, default all four sets; outFile (optional) also gets the report. Every path in the report relative to P2. Per set (FAIL lines say why):
   a) The CSV and the MAT exist and agree (same rows, same group ids and actions).
   b) Coverage: every (record, ray entry) of every 5a record with status 'done' is referenced by exactly one row; every row's file exists or the row is 'missing' (missing is a FAIL).
   c) Pairs: for each crossing whose entries reference exactly two distinct files, both with status 'certified', 'parent' or 'new' in 5b, the two rows are in one group.
   d) 5a certifications kept: every ray entry certified in 5a is in a row with status 'certified' whose match is the 5a match or in the same family (a computed file and its images).
   e) Hand checks (by file name, relative to `SYM/<set>/`):
      - '10_20_0p85_ll0p65': `S0/_Rays/PC-W_10_20_0p85_ll0p65_dup2.mat` certified on `S1/PC_10_20_0p85_ll0p65.mat` or `S1/TR_10_20_0p85_ll0p65.mat`; `S0/_Rays/PC-W_10_20_0p85_ll0p65.mat` new.
      - '10_20_0p85_ll0p7': the same two names with that set (`…_dup2` certified on PC or TR; the other new).
      - '10_20_1_ll0p8': `S0/_Rays/PC-W_10_20_1_ll0p8.mat` new.
      - '10_20_2': `S0/_Rays/PC-W_10_20_2.mat` certified on `S1/PC_10_20_2.mat` or `S1/TR_10_20_2.mat`.
   f) Cache: for every cached file, recompute SpeedSignature for its first, middle and last columns; equal to the cache within 1e-12 (NaN equals NaN).
   g) Rules: recompute every row's status from the stored numbers (travel, valid columns, d, parent family) and every group's status, action and seed from its members, with the rules of change 2; any disagreement is a FAIL. Recompute d for each group's seed against its match (or nearest) from the stored signatures; equal to the stored value within 1e-12.
   h) Report (no FAIL): counts by status and action; the group table (id, status, action, class, labels, speed range, max travel, members, seed, match or nearest and d, asym ray if matched); the 5a -> 5b status transitions (a count table); every group with action 'check'.
   - 'Set <name> pass 1/0' per set, 'All checks pass 1/0' at the end. summary: struct per set with the counts, the group table and the FAIL lines.

CONSTRAINTS:
- Only create the three new files. Do not edit any other file, in particular nothing in 1_Dynamic_Frameworks, 2_Graphic_ToolBox, 3_Numerical_Search, 4_Solution_Management, the existing Sym_Build files, or anything under ASYM.
- Read only: every 5a record, ray, Floquet file and branch file. Write only the CSV, the MAT, the signature cache and the report file named above.
- No new dependencies or toolboxes. No parfor/parpool.
- Don't commit, push, stash or create branches.
- Match the style of BuildSymDaughters.m / CheckSymDaughters.m (header help text, local functions, temporary-then-move saving). No absolute paths in any file the code writes.

TESTS (I will run these; you cannot run MATLAB, so read the code carefully for errors instead):
- `SortSymRays('10_20_1_ll0p8')` (the smallest set: about 30 rays), then `CheckRayGroups("10_20_1_ll0p8")`.
- Then `SortSymRays` on the other three sets, two at a time, and `CheckRayGroups()`.

DONE WHEN:
- The three files are as described, every option and output named above is implemented, and the code has no syntax errors or calls to functions that do not exist.

REPORT BACK: the files you created, anything you could not implement as written, and anything you were unsure about (in particular how you find the critical orbit of a ray, the image handling of the speed row, and the group-linking rule).
