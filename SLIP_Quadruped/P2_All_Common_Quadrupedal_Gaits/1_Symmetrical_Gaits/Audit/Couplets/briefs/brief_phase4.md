--fresh

TASK: Write the MATLAB build and check code for Phase 4 of the symmetrical-gait study of a planar quadruped model. It has two parts. (A) Continue the couplet-gait rays that the asymmetrical study found at pronking, and find where they land on the pace or trot. (B) Solve the pace (and, at one set, the tölt) in place at its zero-speed end, and continue that family in place. I run every MATLAB command; you cannot run MATLAB.

CONTEXT:
- Repo: SLIP_Quadruped (repository folder) (MATLAB R2025b). Everything runs from this folder with the four shared folders on the path (genpath of 1_Dynamic_Frameworks, 2_Graphic_ToolBox, 3_Numerical_Search, 4_Solution_Management) plus `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build`.
- Solution column (29x1): X(1:5) = dx, y, dy, phi, dphi at the stored apex; X(6:13) leg angle/rate (BL 6/7, FL 8/9, BR 10/11, FR 12/13); X(14:21) touchdown/liftoff times (BL 14/15, FL 16/17, BR 18/19, FR 20/21); X(22) period T; X(23:29) parameters P = [kl ks J ll osa lb krl]. A branch is 29xN.
- Let SYM = `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits` and ASYM = `P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits`. The four sets are given by `SYM/Sym_Build/SymSets.m` (fields name, P, folder): '10_20_2', '10_20_1_ll0p8', '10_20_0p85_ll0p7', '10_20_0p85_ll0p65'.
- Gaits:
  - Couplet gaits: APC has BL with FL and BR with FR (the two lateral couplets), with the right couplet offset from the left by a fraction o of the stride. ATR has BL with FR and FL with BR (diagonal couplets). o = 0 is pronking; o = 1/2 is the pace (APC) or trot (ATR).
  - A hind-leg swap (BL <-> BR) maps APC <-> ATR and pace <-> trot. Swapping both pairs ('both') maps a couplet gait to its left-right mirror (o -> -o), which is the same gait.
- Existing data (read only):
  - Couplet rays: `ASYM/<set>/C0/_Rays/*.mat` (in place, born at the pronking-in-place family C0_PKIP1) and `ASYM/<set>/C1/_Rays/*.mat` (moving, born at the pronking branch C1_PK1, or at C1_HG1 at the same point). Only files whose names start with 'APC' or 'ATR' are couplet rays. Each file has `results` (29xN, column 1 next to the parent crossing; every column solves the model), `continuationInfo` (with `.flags`, the stop reason) and `ray` (fields parent, e.g. 'C0/C0_PKIP1_10_20_2.mat', columns, e.g. [56 57], the parent columns of the crossing, number, dx, mean_speed, symmetry).
    - One parent crossing (same parent and columns) sends several rays: APC and ATR rays and their left-right mirrors.
    - The edge table `ASYM/<set>/bifurcation_tree_edges.csv` (columns parent, parent_columns '37-38', daughter, e.g. 'C0/_Rays/APCIPE1_10_20_1_ll0p8_dup3.mat', ...) names one ray per crossing.
  - What I found in the rays:
    - In place, the two couplets keep o = 0 (they differ in duty, not in timing). The rays run down in energy and stop either at rest (energy equal to ll, one couplet with duty 1) or where one couplet's duty goes to 0. Several in-place rays at the last three sets stopped at the iteration limit instead.
    - The moving rays (speed near 4.4 to 4.9) keep the two couplets apart, with o growing from 0.003 to 0.07 within 62 columns. They stopped at the iteration limit.
  - Symmetrical branches built in Phase 3, in `SYM/<set>/S1/`: `PC_<set>.mat` (pace, computed), `TR_<set>.mat` (trot, its hind image), `TL_<set>.mat` (tölt), `TL_<set>_hind.mat`. Each holds results, labels, speeds, ... . The PC branch starts at its zero-speed end: column 1 has mean speed 0.0004 to 0.005, and the continuation went on to negative speed. The TL branch reaches zero speed only at '10_20_1_ll0p8' (column 1 speed 0.0016).
- Tools (read their headers before use):
  - `3_Numerical_Search/1_Continuation_Algorithm/NumericalContinuation1D_Quadruped_v2.m` [results, flags, info] = (X1, X2, Para, Radius, numOPTS, runOptions). It continues from a seed pair (22x1 each); with PreserveSeedOrder true and DirectionCount 1 it goes from X1 through X2 onward, and the returned results start with the two seeds. runOptions.CoupletChangeGraceSteps = n disables its leg-pairing stop for the first n steps.
  - `3_Numerical_Search/0_Root_Solving/SeedAtRadius_Quadruped_v2.m`.
  - `4_Solution_Management/`: `PoincareSectionRegulation.m` (canonical apex; good statuses 'canonical' and 'shifted'), `EventTimingRegulation.m`, `Gait_Identification.m` (5th output info: meanSpeed, symmetric, symmetryDefect, pairDefect, duty (4x1, order BL FL BR FR), lateralPhase, footfallSequence), `ContactAdmissibility.m` (meanSpeed, energy per column), `BranchNameParts.m`.
  - `1_Dynamic_Frameworks/.../Quadrupedal_ZeroFun_v2(X22, P, 'skipSolve')` gives the periodic residual (as used in `SYM/Sym_Build/BuildSymBranch.m`).
  - `SYM/Sym_Build/SymmetricPolish.m` [results, info] = (results, class, opts), class 'symmetric', 'PC', 'TR', 'APC' or 'ATR'; opts.MaxChange (default 1e-4). `SYM/Sym_Build/RenameLegs.m` [results, info] = (results, 'hind'|'fore'|'both').
  - Patterns to copy (do not edit these files): `SYM/Sym_Build/BuildSymBranch.m` (solver, runOptions, post-processing, record variables, temporary-then-move saving, PrintSummary) and `SYM/Sym_Build/CheckSymBranches.m` (CheckRename with the branch tangent removed, PolylineDistances, report writing).
  - For reference only (another project's private code, do not call or edit): `ASYM/Tree_Build/private/FollowRay.m` (continuing a ray in pieces and cutting at a measure crossing), `MidStanceMeasures.m`, `SolveInPlace.m` and `InPlaceResidual.m` (in-place solve: periodic residual plus mean speed, optionally plus energy minus a target, solved by fsolve with Levenberg-Marquardt), and `ASYM/Tree_Build/BuildC0C1.m` stage "BIP" (an in-place family: X1 solved at zero speed, X2 at energy +1e-3, continued with radius 0.01).

DEFINITIONS (use these exactly):
- Mid-stance time of leg k: m_k = td_k + mod(lo_k - td_k, T)/2, with td and lo wrapped into [0, T).
- Couplet offset of a column, for the computed class:
  - APC: o = wrap(m_BR - m_BL)/T.
  - ATR: o = wrap(m_FL - m_BL)/T.
  - Here wrap(x)/T maps to [-1/2, 1/2). Also report the partner offset (APC: m_FR - m_FL; ATR: m_BR - m_FR) as a check.
- Landing on pace/trot between columns j and j+1: |o_j| >= 0.4, |o_{j+1}| >= 0.4, and the circular step |wrap(o_{j+1} - o_j)| < 0.1, with o crossing +-1/2 (the signs differ); or |o_j| = 1/2 exactly.
- Return to pronking between j and j+1: |o_j| <= 0.1, |o_{j+1}| <= 0.1, o_j * o_{j+1} < 0, after max |o| over the earlier columns exceeded 1e-3.
- A jump: a circular step |wrap(o_{j+1} - o_j)| >= 0.1. It is recorded, never treated as a landing.
- End types, in this order of precedence: 'landing' (on pace for APC, trot for ATR), 'return' (to pronking), 'rest' (last column: |energy - ll| <= 1e-6), 'grazing' (last column: min duty <= 1e-3), 'height', 'speed', 'closed', 'negative speed', 'column limit', 'numerical' (any other stop flag). The stop flag strings are in NumericalContinuation1D_Quadruped_v2.m and ASYM/Tree_Build/private/TreeBuildSettings.m.

CHANGES (all new files in `SYM/Sym_Build/`; edit no existing file):
1. `CoupletRays.m`: `groups = CoupletRays(setName)`.
   - Read every APC*/ATR* ray file of the set in ASYM C0/_Rays and C1/_Rays, and group them by (ray.parent, ray.columns).
   - Per group, choose the computed ray:
     - an APC ray named in the edge table's daughter column, else the APC ray with the lowest ray.number;
     - if the group has no APC ray, the same rule for ATR.
   - Return a struct array sorted by continuum, then parent, then columns, with fields:
     - set, continuum ('S0' for C0 rays, 'S1' for C1 rays), parent, columns;
     - crossingEnergy and crossingSpeed (ContactAdmissibility of the ray's column 1);
     - computedFile (full path), computedName (file name), computedClass ('APC' or 'ATR'), imageClass (the other);
     - members (all ray file names in the group, with class and ray.number);
     - edgeReferenced (true or false).
2. `BuildCouplet.m`: `record = BuildCouplet(setName, groupIndex)` builds ONE group, so I can run groups one at a time (at most two MATLAB processes on this machine).
   a) Copy every APC*/ATR* ray file of the set, unchanged, to `SYM/<set>/S0/_Rays/` (C0 rays) and `SYM/<set>/S1/_Rays/` (C1 rays), skipping files already there. Use copyfile; never write under ASYM.
   b) Skip test: if column min(10, N) of the computed ray lies within 1e-3 (inf-norm, rows 1:22, distance to the polyline, as BuildSymBranch's ContainingFile does) of a couplet branch already stored in the same SYM/<set>/<continuum>/ folder (computed files only), or of its RenameLegs(...,'both') mirror, return record.status 'contained in <file>' and save nothing.
   c) Continue in pieces, starting from the ray:
      - The branch starts as the ray's results. Each piece is NumericalContinuation1D_Quadruped_v2 from the last two columns (X1 = results(1:22,end-1), X2 = results(1:22,end)), radius 0.05.
      - Solver: optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000).
      - runOptions as BuildSymBranch, but: DirectionCount 1, PreserveSeedOrder true, MaxIterationsPerDirection 150, CoupletChangeGraceSteps 1e9, AdmissibilityPreset 'search', RequireRetraction false, AllowNegativeSpeed false, LogFolder `SYM/<set>/_logs`.
      - Append each piece without repeating the two seeds.
      - After each piece, compute o on the whole branch and stop at the first landing or return (cut: keep columns 1..j, the column before the crossing). Also stop if the piece's flag is not the iteration-limit flag, if the piece added fewer than 2 new columns, or if the branch has 2500 columns.
      - Record every piece's flag.
      - A ray whose own stop was numerical (rest or grazing) will add nothing; that is expected, and its end is the ray's end.
   d) Post-process the kept columns as BuildSymBranch does:
      - PoincareSectionRegulation (every status good, else error);
      - SymmetricPolish with the computed class (rejected columns are kept and counted);
      - EventTimingRegulation;
      - periodic residual <= 1e-9 in every column, else error.
      - Then classify the end type (DEFINITIONS), using the last piece's flag.
   e) Landing refinement (only for end type 'landing'):
      - Guess: interpolate rows 1:22 linearly between columns j and j+1 at the fraction where the circular offset reaches +-1/2. First shift the event times of column j+1 by multiples of T(j+1) to within half a period of column j's, and wrap the guess's event times afterwards.
      - Polish the guess with SymmetricPolish class 'PC' (APC) or 'TR' (ATR), with opts.MaxChange 0.05, then PoincareSectionRegulation.
      - Record junction:
        - X (29x1), status, label, mean speed, energy, o and its partner offset;
        - distance to the computed couplet branch polyline (rows 1:22, inf-norm per column is fine, or the 2-norm PolylineDistances of CheckSymBranches; state which);
        - distance to the stored `SYM/<set>/S1/PC_<set>.mat` (APC) or `TR_<set>.mat` (ATR) polyline, the minimum of the junction and its RenameLegs 'both' image, and the nearest column index there.
      - For in-place groups (S0) a landing is not expected. If one happens, compare with the in-place pace `SYM/<set>/S0/PCIP_<set>.mat` if it exists, else record NaN.
   f) Return: for end type 'return', record the nearest column of the parent file (ASYM/<set>/<ray.parent>, read only) and its distance (rows 1:22).
   g) Image: RenameLegs(results, 'hind'). Residual <= 1e-9 per column. SymmetricPolish with the image class.
   h) Save into `SYM/<set>/<continuum>/`, using the temporary-then-move pattern of BuildSymBranch:
      - the computed branch under the computed ray's file name (e.g. `APCIPE1_10_20_1_ll0p8_dup3.mat`, `APC1_10_20_2.mat`);
      - the image under that name with the leading 'APC' replaced by 'ATR' (or the reverse) and '_hind' before '.mat' (e.g. `ATRIPE1_10_20_1_ll0p8_dup3_hind.mat`), so it never clashes with an asymmetrical ray name.
      - Variables, as BuildSymBranch: results, labels, speeds, section_info, polish_info, flags (all pieces), branch_id (file stem), gait_class, derived_from ('' or the computed file name), swap ('' or 'hind'), build = 'BuildCouplet', created.
      - Plus: source_ray (full path and ray struct), group (the CoupletRays entry), ray_columns (number of columns taken from the ray), offsets (1xN o) and partner_offsets, end_type, end_evidence (a short text: the flag, the last column's energy - ll, min duty, speed), junction (struct or []), pronking_return (struct or []).
      - The image gets its own offsets and junction (RenameLegs 'hind' of the computed junction, compared with the other stored branch: TR for an APC computation).
   i) Print a one-line summary: file, columns (ray + new), speed and energy ranges, label run-lengths, o range, end type, junction distances. Return the record.
3. `BuildSymInPlace.m`: `record = BuildSymInPlace(setName, branchId)`, branchId 'PCIP' or 'TLIP'.
   a) Source: `SYM/<set>/S1/PC_<set>.mat` for PCIP, `TL_<set>.mat` for TLIP. Use column 1 if its |mean speed| <= 0.01, otherwise column end if that qualifies, otherwise error 'BuildSymInPlace:NoZeroSpeedEnd'.
   b) X1: solve min ||[periodic residual(22); mean speed]|| from the source column's rows 1:22 with fsolve (Levenberg-Marquardt, the solver above). Require residual <= 1e-9 and |mean speed| <= 1e-9. X2: the same with an extra component energy - (E(X1) + 1e-3); if that fails, try E(X1) - 1e-3.
   c) Continue: NumericalContinuation1D_Quadruped_v2(X1, X2, P, 0.01, solver, runOptions), with DirectionCount 2, MaxIterationsPerDirection 1500, CoupletChangeGraceSteps 1e9, and the same search preset and logs.
   d) Keep columns in branch order, flipped so that energy increases from column 1 to column N. Post-process as in 2d, with class 'PC' for PCIP and 'symmetric' for TLIP.
   e) Record for every column the mean speed. If any |mean speed| > 1e-6, keep the branch but record the first such column (the continuation left the in-place family) and set a flag `left_in_place`.
   f) Zero-speed end: fit each of rows 1:22 of the source branch's three end columns (1:3 or end-2:end) by a quadratic in mean speed and evaluate it at speed 0. Before fitting, shift the event times of the other two columns by multiples of their period to within half a period of the end column's. That is X0; wrap its event times afterwards. Record the distance of X0 to the in-place polyline, and the distance of the source column itself.
   g) Image: RenameLegs 'hind', with class 'TR' (PCIP -> TRIP) or 'symmetric' (TLIP -> TLIP, saved with '_hind').
   h) Save into `SYM/<set>/S0/` as `PCIP_<set>.mat` and `TRIP_<set>.mat`, or `TLIP_<set>.mat` and `TLIP_<set>_hind.mat`. Use the variables of 2h, with seed_description (source file, column, speed; X1 and X2 energies), zero_speed_end (X0, the two distances) and left_in_place. Print a summary and return the record.
4. `CheckCouplets.m`: `report = CheckCouplets(setNames, outFile)` (setNames: a string array, or "all"). Write a text report to outFile, print it, and return pass flags and passAll. For each set:
   - Every couplet group from CoupletRays is either built (files present) or 'contained in' another built group (recompute the skip test). List each group: crossing energy/speed, computed file, end type and evidence, o range, junction or return data.
   - Every stored couplet file: periodic residual <= 1e-9 per column; couplet constraint (APC: td/lo of FL equal BL and of FR equal BR, mod T; ATR: FR with BL and BR with FL) <= 1e-10 per column, excluding columns whose polish status is 'rejected' (counted and listed by column); S0 files: |mean speed| <= 1e-6 in every column; section statuses good.
   - Each image equals RenameLegs(computed, 'hind') to 1e-8 per column with the tangent slide removed (CheckRename of CheckSymBranches).
   - Completeness of the images: every ray file of the group (members) lies within 1e-3 (max over its columns, distance to a polyline) of the computed branch, its image, or the RenameLegs 'both' mirror of either. Report the max and median per member.
   - Each landing: the junction polish status is 'polished'; |o| of the junction is within 1e-6 of 1/2; the junction lies within 1e-3 of the computed couplet branch and within 1e-3 of the stored PC (or TR) branch; the image junction lies within 1e-3 of the other stored branch.
   - PCIP/TLIP files: residual <= 1e-9; |mean speed| <= 1e-6 in every column and left_in_place false; Gait_Identification symmetryDefect <= 1e-10 per column (and pairDefect <= 1e-10 for PCIP/TRIP); the image check; zero-speed end: X0 within 1e-3 of the in-place polyline. List the label run-lengths with energy bands, the energy range, both stop flags, and the end columns' energy - ll and min duty.
   - A TLIP is required only at '10_20_1_ll0p8'. A PCIP is required at all four sets.

CONSTRAINTS:
- Only create the four new files above. Do not edit any existing file. Never write under ASYM, 3_Numerical_Search, 4_Solution_Management, 1_Dynamic_Frameworks, 2_Graphic_ToolBox, Legacy_S1, or SYM/<set>/S1/PC_*, TR_*, TL_* (read them only).
- No parfor, parpool or multithreading; no figures; no pauses.
- Create SYM/<set>/S0/, S0/_Rays/, S1/_Rays/ and _logs/ when missing.
- No new dependencies; no git commands that modify anything.
- Match the repo's MATLAB style (header comment with usage, local functions below), as in BuildSymBranch.m.

REPORT BACK: the files, a summary of each, the order of commands you expect me to run (e.g. CoupletRays per set, then BuildCouplet per group, BuildSymInPlace, CheckCouplets), and anything you were unsure about.
