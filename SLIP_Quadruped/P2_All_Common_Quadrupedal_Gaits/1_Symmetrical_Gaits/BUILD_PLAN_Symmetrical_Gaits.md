# Build Plan — Bifurcation structure of the symmetrical gaits

Status 2026-12-13 (revision 13): Phases 0 to 4 done; Phase 5a run at all four sets, with VS5 failing on 6 diagnosed
items (§4, Phase 5a results); Phase 5b slice 5b.1 done (the rays sorted with a speed-aware signature, VS5b.1 passes
at all four sets, 48 groups to continue); slice 5b.2 built at all four sets (VS5b.2 passes; three fix rounds used).
The 5a search on the new branches is done at sets 1–3 and at set 4 on every new branch except the 13 in-place pace
families, which wait on the user. VS5 fails on 28 items, all diagnosed: 6 at sets 1–3, and at set 4 the 13 unsearched
families, 6 energy folds, the 5a triple crossing and 2 rows of the shared ray-file flaw (§7, 2026-12-13). Phase 5a certifies pace → tölt at both expected speeds at
set 4 and finds new couplet daughters of the pace (APC0, APC2). Phase 4 found no road from pronking to the pace along the
PK daughter (§4, Phase 4 results). The identification defines a symmetrical gait
soundly, and since Phase 1 it labels gaits in place and counts legs in stance the same from any time origin, with no
stored label changed. Four points were to be fixed or decided first (§1.1): in this planar model a pace orbit is a trot orbit with
the legs renamed (kept as two gaits, S-D1), gaits in place get no label, `maxStance` can depend on the time origin, and
the walk suffix is not the duty factor. The 72 legacy
branches are copied to `Legacy_S1/` as seeds (§1.2). The pronking families of the asymmetrical trees already send
unexplored rays of couplet gaits (left legs together, right legs together) at all four sets (§1.3). These are the
expected road to the pace and trot. S-D1 to S-D5 are decided (§3).

Scope: the symmetrical gaits (Hildebrand: in each leg pair the right leg's events follow the left leg's by half a
stride), the gaits that join them to pronking, and their bifurcations, at the four parameter sets of the asymmetrical
study, P = [kl ks J ll osa lb krl]:

| Set | P | Folder (to be built) |
|---|---|---|
| 1 | (10, 20, 0.85, 0.65, 0, 0.5, 1) | `10_20_0p85_ll0p65/` |
| 2 | (10, 20, 0.85, 0.70, 0, 0.5, 1), the asymmetrical reference set | `10_20_0p85_ll0p7/` |
| 3 | (10, 20, 1.0, 0.80, 0, 0.5, 1) | `10_20_1_ll0p8/` |
| 4 | (10, 20, 2, 1, 0, 0.5, 1), the legacy set | `10_20_2/` |

This plan is independent of `BUILD_PLAN_Asymmetrical_Bifurcation_Tree.md` (repository root), which belongs to the
asymmetrical study and is not edited from here. Its data in `2_Asymmetrical_Gaits/` are read, never written.

## 0. Vision

The asymmetrical study roots one tree in pronking and bounding in place and reaches every common asymmetrical gait.
Here the same is done for the symmetrical gaits.

* **One tree per set, rooted in pronking.** Pronking in place (PIP) and pronking (PK) already have crossings whose
  rays are couplet gaits: APC (left legs together, right legs together) and ATR (diagonal legs together), in place and
  moving (§1.3). When the two couplets drift half a stride apart, a couplet gait becomes the pace or the trot. Expected
  road: PIP → APCIP → pace in place → pace → tölt (walk, amble, flying four-beat), and PK → APC → pace.
* **Every link computed with the v2 tools** (`FloquetAnalysis_Quadruped_v2`, `CriticalOrbitRefinement_Quadruped_v2`,
  `BranchSwitching_Quadruped_v2`, `BranchDaughters_Quadruped_v2`) and certified as in the asymmetrical study: a +1
  crossing on the parent, and a ray that lands on the stored daughter.
* **Gait types named by footfall, computed once per motion.** The model is planar, so a pace orbit is a trot orbit
  with the legs renamed (§1.1). Both stay gait types of their own (S-D1); one is computed and the other derived. Each new branch is reported by its label and by its
  invariants (hind-to-fore phase modulo half a stride, duty factors, flights, speed range).
* **The same two stages as the asymmetrical study**: a relaxed search (legs may pull, speed may be negative), then
  acceptance by the contact rules (S-D3).
* **Report new gait types**: branches that have no name in the legacy results or in the asymmetrical tree, and links
  between the symmetrical tree and the asymmetrical one.

## 1. Current status

### 1.1 Identification (Phase 0, 2026-12-08; `Audit/Identification/README.md`)

Codex reviewed the math of `Gait_Identification` and `PoincareSectionRegulation` (read only); each point was then
tested in MATLAB on the legacy branches and on timing fixtures.

Sound:
* The symmetry test (`halfApart` for both pairs) is invariance under swapping both pairs and shifting by half a
  stride. It holds under either single swap and any time shift.
* Labels do not depend on the apex: 304 orbits re-anchored at each of their 2–6 apexes gave no label change.
* PC, TR and TL never overlap and leave no gap.

To fix or decide:

| # | Point | Evidence | Action |
|---|---|---|---|
| I1 | Pace and trot are one orbit up to renaming the legs (planar model: both hind legs on one hip, both fore legs on the other). Likewise lateral- and diagonal-sequence four-beat gaits. | the trot branch at (10, 20, 2, 1) is the pace branch with the hind legs swapped, median distance 9.4e-6 | S-D1 |
| I2 | Symmetrical gaits in place get no `IP`; `BranchNameParts` cannot read `PCIP_…`. | legacy pace and trot start at speed −0.014, −0.017 | fixed (Phase 1) |
| I3 | `maxStance` drops cells shorter than 1e-8 of a stride, so a short triple support is counted from one time origin and not from another (`TL-A` vs `TL-W`). | fixtures | fixed (Phase 1) |
| I4 | The walk suffix: no flight for PC/TR (equivalent to duty ≥ 1/2), most legs on the ground for TL (`TL-W` possible at a fore duty of 0.2). | fixtures; on the legacy tölt the two agree | S-D2 |
| I5 | Columns that drift off the pace/trot subspace by more than 1e-8 are labelled `TL-A`. | 5 legacy branches, one column each (2.3e-8, 3.8e-7 checked) | fixed by `SymmetricPolish` (Phase 2) |
| I6 | TL can hold a two-beat orbit (paired touchdowns, unequal duties). Not an invariant subspace, so not expected along a branch. | fixture | `info.pairDefect`, `info.duty`, `info.lateralPhase` (Phase 1) |
| I7 | The stored apex can switch to its partner (half a stride later) along a branch; `LegacySymmetric` assumes wrapped event times (70 of 535,936 stored times are not). | review | Floquet treats it as a chart change; watch |

### 1.2 Legacy results (`Legacy_S1/`, README and `legacy_inventory.csv`)

The old `S1_Symmetrical_Gaits_1D` holds 72 different branches (pace, trot, tölt), all at (10, 20, 2, 1) or one
parameter away from it (kl 5–15, ks 10–30, ll 0.5–1.5, and for the tölt J 1–10). Every one solves the model with the
current code (residual ≤ 9.0e-10) and is symmetrical to 1.9e-9. What they show:

* **Pace** (trot = the same, legs renamed) at (10, 20, 2, 1): one branch from speed −0.014 to 19.8; walking (`PC-W`, no
  flight) up to 0.69–0.74, then running with two flights. At ll 0.5–0.8 the walking part (from zero speed) and the
  running part are separate branches.
* **Tölt** at (10, 20, 2, 1): walk (`TL-W`, speed 0.33–0.84), amble (`TL-A`, 0.84–3.40), then a flying four-beat with
  four flights (`TL`, 3.4–19.5). Its legs are about evenly spaced (hind-to-fore phase near 1/4), except in the
  amble, where the phase passes through 0 at speeds 0.752 and 2.172. There the tölt meets a pace orbit, so these are
  two candidate junctions pace → tölt. 10 of the 33 tölt branches have a column on an exact pace orbit.
* None of the four sets is stored. The nearest: ll 0.8 at J 2 (pace, tölt), J 1–1.2 at ll 1 (tölt).
* No gait in place is stored, and no link was ever computed.

### 1.3 What the asymmetrical trees already contain (read only)

In every edge table of `2_Asymmetrical_Gaits/<set>/bifurcation_tree_edges.csv`, pronking sends couplet rays, all
status `new` (never followed):

| Set | PIP crossings with APCIP/ATRIP rays (energy) | PK crossing with APC1/ATR1 rays (dx, energy) |
|---|---|---|
| 1 (ll 0.65) | 0.7478, 0.7542, 1.0415, 1.0670 | 4.9132, 12.602 |
| 2 (ll 0.70) | 0.8129, 0.8209, 1.1519, 1.1836 | 4.8191, 12.206 |
| 3 (ll 0.80) | 0.9461, 0.9579, 1.3848, 1.4317 | 4.6674, 11.613 |
| 4 (J 2, ll 1) | 1.2240, 1.2467 | 4.4341, 10.817 |

Each crossing has a 4-dimensional kernel (PIP keeps every leg permutation). The rays come in near pairs (APC and ATR are
again images under renaming). The PK crossing is the paper's point A, where the six asymmetrical daughters leave.

### 1.4 What this means

The symmetrical gaits are expected to hang on the asymmetrical tree through the couplet gaits, at four sets where
the asymmetrical tree is built and certified. The tölt is expected to branch from the pace at two points. What lies
beyond the tölt (for example gallops where the half-stride symmetry breaks), and whether the trot/pace in place exists
as a family of its own, is open.

## 2. Flaws of the framework for this work

| # | Flaw | Evidence | Fix |
|---|---|---|---|
| SF1 | Identification: no `IP` for symmetrical gaits; `maxStance` depends on the time origin; `BranchNameParts` does not read symmetrical names with `IP`. | §1.1 I2, I3 | fixed (Phase 1) |
| SF2 | Gaits that differ only by renaming the legs (PC/TR, APC/ATR, lateral/diagonal sequence) would be computed twice, and a ray may land on the image of a stored branch. `BranchDaughters` already matches rays to images under leg swaps. | §1.1 I1 | S-D1 (compute once, derive the other), Phase 2 `RenameLegs` |
| SF3 | The continuation solves the full residual and does not hold the symmetric subspace; near junctions a column can drift off it by up to 3.8e-7 and change label. | §1.1 I5 | `SymmetricPolish` (Phase 2); applied to every column in Phase 3 |
| SF4 | `BranchSwitching` splits the critical space by the leg swaps sB, sF and the mirror. The half-stride symmetry of a symmetrical orbit (swap both pairs and shift half a stride) is not a symmetry at a fixed time, so it is not used. A +1 crossing of the full-stride map that comes from a −1 of the half-stride map breaks the symmetry; one that comes from a +1 keeps it. The switching may mix the two in a kernel of dimension 2 or more. | review | check in Phase 4; fix if a daughter is missed |
| SF5 | No symmetrical branch at the four sets; the legacy branches stop near zero speed (|speed| about 0.01) instead of at a gait in place. | §1.2 | Phases 3, 4 |
| SF6 | The asymmetrical tree code (`2_Asymmetrical_Gaits/Tree_Build`) is specific to that tree and may not be changed from here. | task rules | new build code in `Sym_Build/` |

## 3. Decisions

### Taken (2026-12-08, from the task)

* **ST1.** A plan of its own, independent of the asymmetrical plan. Code, data and documents go in
  `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/`.
* **ST2.** The four parameter sets of the asymmetrical study (table above).
* **ST3.** Claude plans and reviews; Codex writes every code file; Claude runs every MATLAB test (Codex cannot run
  MATLAB); at most 3 fix rounds per slice. Nothing is committed without the user's word.
* **ST4.** Shared code (`1_Dynamic_Frameworks`, `2_Graphic_ToolBox`, `3_Numerical_Search`, `4_Solution_Management`)
  changes only after telling the asymmetrical session, and only if the asymmetrical labels stay the same (§5 VS1.2).
  `2_Asymmetrical_Gaits/**`, the asymmetrical plan, `3_Numerical_Search/3_Event_Maps/`,
  `RuleBoundaryRefinement_Quadruped_v2.m` and any `ContactMargins*` file are never written.

### Decided (2026-12-08, by the user)

* **S-D1 — pace and trot are different gaits, kept separately.** A pace moves the two legs of one side in synchrony,
  a trot the two diagonal legs. Each family is computed once. The other is made from it by renaming the legs: the swap
  of the hind legs, re-anchored at the canonical apex (Phase 2, `RenameLegs`). Both are stored and both appear in the
  tree. The same holds for the couplet gaits APC and ATR. In the tree, the derived copy's links are the renamed links
  of the computed copy, marked as derived.
* **S-D2 — walk suffix: as recommended.** The current suffixes stay. The duties, the hind-to-fore phase and the
  footfall sequence go into `info`. Revisit if a built branch shows the duty factor and the suffix disagreeing.
* **S-D3 — contact rules: as recommended.** The asymmetrical study's rules apply unchanged. The search allows pulling
  legs and negative speed (U1). Orbits whose swing leg does not retract are not accepted (U2). Pulling orbits found by
  the search stay in the tree, drawn grey (D3).
* **S-D4 — folders: as recommended.** Each set has `S0/` (gaits in place: couplet and symmetrical) and `S1/` (moving:
  couplet gaits, pace, trot, tölt), each with `_Floquet/` and `_Rays/`. The set folder holds
  `bifurcation_tree_edges.csv`, `bifurcation_tree_nodes.csv` and `_Tree/`. The asymmetrical PIP and PK are referenced
  in place, not copied.

* **S-D5 — lateral vs diagonal sequence: decided by the branch (the user, after Phase 1).** If the two sequences come
  from one entire branch, they are not told apart. If they come from separate branches, those branches get two names.
  - The column label stays `TL` for both sequences, so no shared code changes; `info.footfallSequence` records the
    sequence of each column. The name is chosen per branch, in Phases 3 and 6.
  - A `TL` branch continued to both ends whose columns are all one sequence gets its own name. The name is to be
    chosen when the first such branch turns up.
  - The legacy data (`Audit/Identification/logs/seqrun.txt`, `seqbranch.txt`): every tölt branch followed far enough
    holds both sequences, so all keep the one name `TL`.
    - The tölt at (10, 20, 2, 1) has equal hind and fore duties in every column. It is lateral sequence at speeds
      0.33–0.752 and 2.172–19.5, and diagonal (q 0.81–0.999) between them. It switches where q passes 0; with equal
      duties that orbit is a pace orbit, so the switches sit at its two pace junctions.
    - 32 of the 33 legacy tölt branches hold both sequences. The other one (ll 0.5) is lateral only, but it stops at
      q = 0.011, just short of its pace junction.
    - The other 5 single-sequence branches of the first count are pace or trot branches, each with one drifted `TL`
      column (§1.1 I5).
  - A hind swap maps lateral to diagonal (q → q − 1/2), as it maps pace to trot. The image of a tölt branch is a
    different branch: it meets the trot where the original meets the pace. Both images are `TL` by this rule. The
    tree tells them apart by the junction they leave from (S-D1: computed once, the other derived).

### Open

None.

## 4. Phases

**Phase 0 — identification and legacy inventory (done, 2026-12-08).** §1.1, §1.2; `Audit/Identification/`,
`Legacy_S1/`.

**Phase 1 — identification fix (Codex; shared code). Done 2026-12-08: VS1.1 to VS1.4 pass
(`Audit/Identification/README.md`, “Fix”).**
* Goal: the points I2 and I3, plus the measurements of I4 and I6, with no asymmetrical label changed.
* Files: `4_Solution_Management/Gait_Identification.m`, `BranchNameParts.m` (shared; tell the asymmetrical session
  first), a check script `1_Symmetrical_Gaits/Sym_Build/CheckIdentification.m`.
* Steps:
  1. In the symmetrical branch of `TypeOfGait`, add `IP` after the pattern when |mean speed| ≤ 1e-6 (`PCIP`,
     `TRIP-W`, `TLIP-A`); `info.inPlace` set; `info.key` without `IP`, as for the asymmetrical keys.
  2. For symmetrical orbits, `maxStance` from a circular sweep of all events that groups simultaneous events (within
     Tol, by single linkage, across the end of the stride too) and counts every cell between groups. A leg whose
     touchdown and liftoff fall in one group is in stance in every cell if its duty is above one half, in none
     otherwise. Asymmetrical orbits keep the old count: no asymmetrical label uses it, and the sweep would change
     `maxStance` on 12 stored asymmetrical columns. The flight count is unchanged.
  3. New `info` fields (no label change): `duty` (BL, FL, BR, FR), `lateralPhase` (Hildebrand: FL touchdown after BL
     touchdown, in [0, 1)), `footfallSequence` ('lateral' for q in (Tol, 1/2 − Tol), 'diagonal' for q in
     (1/2 + Tol, 1 − Tol), '' otherwise), `symmetryDefect` (largest distance of a pair from half a stride),
     `pairDefect` (the smaller of the pace and trot pairing errors).
  4. `BranchNameParts` reads `(PC|TR|TL)(IP)?(-W|-A)?`.
  5. Header comments updated.
* Check (`CheckIdentification`): before/after label table for every column of every stored asymmetrical branch
  (`2_Asymmetrical_Gaits/10_20_*/C*/` and `_Rays/`, read only) and of every legacy branch; the fixtures of
  `Audit/Identification/code/gifix.m` give the same label from any time origin.
* Done when: VS1.1 to VS1.4 pass.

**Phase 2 — symmetric polish and leg renaming (Codex). Done 2026-12-08: VS2 passes (`Audit/Symmetry_Tools/`).**
* Goal: every stored symmetrical column lies on its subspace to 1e-10, and branches can be compared modulo leg swaps.
* Files: `Sym_Build/SymmetricPolish.m`, `Sym_Build/RenameLegs.m` (swaps sB, sF and sB·sF), the check
  `Sym_Build/CheckSymmetryTools.m`. The defects per column come from `Gait_Identification` (`info.symmetryDefect`,
  `info.pairDefect`, Phase 1), so no separate defect function.
* Steps:
  1. `SymmetricPolish(X)`: Newton on the periodic residual plus the symmetry conditions of the orbit's class (the
     half-stride relations for all symmetrical gaits; the paired events for PC/TR; the couplets for APC/ATR), with
     minimum-norm steps so it does not move along the family.
  2. `RenameLegs(results, swap)`: the images under sB, sF and sB·sF, re-anchored at the canonical apex.
* Done when: VS2 passes on the five drifted legacy columns and on 100 random legacy columns (unchanged within 1e-8).

**Phase 3 — the symmetrical branches at the four sets (Codex for the script; runs by Claude). Done 2026-12-08: VS3
passes at all four sets (`<set>/CheckSymBranches_<set>.txt`).**
* Goal: pace, walking pace and tölt at each set, solved with the v2 code, each continued to its ends; the trot and
  walking trot derived from them by `RenameLegs` (S-D1).
* Path: set 4 directly from `Legacy_S1/` (re-solved). Set 3 from the legacy ll 0.8 branches, carried J 2 → 1.0
  (`ParameterInterimSearch_Quadruped_v2` and `NumericalContinuation1D_Quadruped_v2`, search rules). Set 2 from set 3,
  carried in J and ll, and set 1 from set 2 in ll.
* Each branch continued in both directions until it ends (zero speed, body-height stop, a closed loop, or 2,500
  columns); the reason recorded. Every column polished (Phase 2) and labelled.
* Code (Codex, one fix round; 2026-12-08), in `Sym_Build/`:
  - `SymSets.m`: the four sets and their recipes (seed file, class, seed speed: pace 3.0, walking pace 0.4, tölt 5.0;
    parameter moves).
  - `BuildSymBranch(set, id)`: one branch per call, so that at most two MATLAB jobs run at once. It continues with the
    asymmetrical C2 settings (radius 0.05, preset 'search', no retraction rule, no negative speed, 1,250 steps per
    direction), re-anchors and polishes every column, and stores the branch in branch order, low-speed end first.
    It writes `<set>/S1/<id>_<set>.mat` and its hind image (`TR…`, or `TL…_hind` for the tölt, which keeps its label).
    A walking-pace seed that lies on the stored pace branch is not built twice.
  - `CheckSymBranches(sets, outFile)`: VS3.
  - The fix round removed a sort by speed. Speed is not monotone along these branches (the legacy tölt runs 0.835 →
    0.838 → 0.752 → 2.172), so the stored order is the continuation's.
* Done when: VS3 passes.
* Result (`<set>/S1/`; each set also has the derived `TR_…` and `TL_…_hind`):

  | Set | Pace (one branch: `PC-W`, then `PC`) | Tölt (`TL-W` / `TL-A` / `TL`) | Tölt's low-speed end |
  |---|---|---|---|
  | 10_20_2 | 363 columns, speed 0.0033–19.79; `PC-W` to 0.732, `PC` from 0.746 | 792 columns, 0.307–19.52; to 0.838 / 0.750–3.39 / from 3.417 | numerical stop: the next section chart could not be reached |
  | 10_20_1_ll0p8 | 385, 0.0004–16.06; to 0.884 / from 0.896 | 939, 0.0016–15.87; to 0.882 / 0.888–3.99 / from 4.01 | zero speed |
  | 10_20_0p85_ll0p7 | 434, 0.0040–14.14; to 0.966 / from 0.976 | 886, 0.388–14.00; to 0.974 / 0.983–4.28 / from 4.31 | closed component (runs back onto itself) |
  | 10_20_0p85_ll0p65 | 467, 0.0046–13.16; to 1.016 / from 1.026 | 916, 0.414–13.04; to 1.021 / 1.030–4.41 / from 4.43 | closed component |

  - Every pace ends at zero speed (the next column has negative speed) and at the body-height stop. The walking pace
    is part of the pace branch at every set; at (10, 20, 0.85, 0.65) this was confirmed by hand
    (`Audit/Branches/README.md`).
  - At set 4 the rebuilt pace, trot and tölt match the legacy branches (median 2e-5 to 6e-5), and the tölt changes
    label at speeds 0.838 and 3.404 (legacy: 0.84 and 3.40).
  - Every column: residual ≤ 1e-12, symmetry defect ≤ 1e-12, pair defect ≤ 1e-12 on pace and trot. No column was
    rejected by the polish.
  - For Phase 4/5: the tölt's low-speed end differs from set to set: a numerical stop, zero speed, or a closed
    component. At sets 1 to 3 the tölt leaves `TL-W` at nearly the speed where the pace leaves `PC-W`.

**Phase 4 — the road from pronking, and the gaits in place (Codex for the script; runs by Claude).**
* Goal: follow the couplet rays of §1.3 and find where they meet the pace/trot; find the symmetrical gaits in place.
* Steps:
  1. Copy the APCIP/ATRIP/APC1/ATR1 ray files of each set from `2_Asymmetrical_Gaits/<set>/C0|C1/_Rays/` into
     `<set>/S0|S1/` (read only there). Of each APC/ATR image pair one is continued and the other derived (S-D1).
  2. Continue each couplet ray to its ends, with the offset between the two couplets as the measure. A couplet branch
     that reaches half a stride lands on the pace/trot: in place, or moving.
  3. At the zero-speed end of the walking pace (Phase 3), solve the orbit in place and continue the family in place
     in energy (as BIP in the asymmetrical C0), pulling allowed.
* Why the in-place rays cannot reach the pace in place (survey 2026-12-08, before the runs):
  - An orbit in place is time-reversal symmetric, and each couplet's stance is then centred on one of the two
    reversal instants. So the offset between the couplets is 0 (the rays) or 1/2 (the pace in place), and nothing
    in between.
  - A couplet family in place with a growing offset would need the reversal combined with the left-right swap. That
    family has equal couplet duties, and none of the stored rays is of that kind.
  - A tölt in place is possible for any hind-to-fore phase q: it is symmetric under time reversal combined with the
    fore–aft swap, which needs lb = 0.5, as at all four sets.
* **Results (2026-12-08; VS4 report `Audit/Couplets/CheckCouplets_phase4.txt`, notes in `Audit/Couplets/README.md`).**
  - **The road PK → APC → pace does not exist along the PK daughter, at any of the four sets.**
    - The moving APC1 branch from point A drifts away from pronking timing as expected.
    - Its offset peaks at |o| = 0.20 / 0.19 / 0.18 / 0.18 (sets 4 / 3 / 2 / 1) near energy 40–50, then turns back.
    - It ends where the torso drops below 30 % of the leg length, at speed 20.4 / 16.6 / 14.6 / 13.5.
    - The label goes APC1 → APC2 (one flight, then two). All four couplet duties stay equal.
    - Every column pushes and retracts (admissible).
    - At set 1 the same point A is reached from two parent files (`C1_PK1` and `C1_HG1`, energy 12.5995), and both
      rays lie on one branch.
  - **The in-place couplet rays keep offset 0 and end at rest or grazing**, as the reversal argument predicts:
    - **Families.** Each PKIP crossing sends two distinct families, E (extended swing) and G (gathered swing). Each
      family also has its APC/ATR image. The asymmetrical rays hold both families at 12 of the 14 crossings; at set 3
      crossing 1 and set 2 crossing 3 only E was stored.
    - **Ends.** The two lower crossings of each set end at rest (energy = ll, one couplet with duty 1). The two
      upper ones (sets 1–3) end where one couplet's duty goes to 0, at energy 0.75 / 0.84 / 1.03 (sets 1 / 2 / 3).
    - **Admissibility.** Every column pushes.
    - **Jumps in the stored rays.** Two asymmetrical rays jump to another orbit next to rest: set 3
      `APCIPE1_…_dup3` after column 49, set 1 `APCIPE1_…` after column 37.
      - The set 3 branch is cut there, at energy − ll = 6e-6.
      - At set 1 the crossing's `ATRIPE1` ray reaches rest without a jump, so that ray is the computed branch and
        `APCIPE1_…_hind` its image. The first build from `APCIPE1` is kept in `_logs/superseded/`.
  - **The pace in place (PCIP, and TRIP by the hind swap) is one family at every set.** The moving pace's zero-speed
    end lies on it (distance 3e-7 / 7e-7 / 1.3e-5 / 1.6e-5).
    - Set 4: the family runs with two flights from near grazing (energy 5.21, duty 0.056) down to the rest energy
      (energy 1, duty 0.5). It then walks (no flight) up to energy 9.91, where the torso-height stop ends it. The
      moving pace joins the flight part (energy 1.31). The flight part pushes; the walking part pulls.
    - Sets 1–3: walking only, from rest (duty 1) up to energy 8.2 / 9.5 / 12.4. Every column pulls except the 1–3
      at rest, so the walking pace's zero-speed end (energy 0.74 / 0.84 / 1.18) joins a pulling family.
  - **The tölt in place (TLIP, set 3 only)** has its four legs a quarter stride apart. It runs from just below rest
    (energy 0.7999, duty 0.97) up to 7.34, walking throughout, and pulls throughout.
    - The moving tölt's zero-speed end lies 1.2e-3 from it, against 0.021 for the tölt's last column itself.
    - Its four apexes have the same height, so it is stored in one apex chart (247 columns re-anchored).

| Set | Pace in place (columns, energy) | Tölt in place | In-place couplet crossings (energy → end) | Moving APC1 from PK |
|---|---|---|---|---|
| 4 | 725; flight 5.21 → 1, walk 1 → 9.91 (pulls) | — | 1.223, 1.246 → rest | 378 col.; v 4.34 → 20.4; max \|o\| 0.201; height |
| 3 | 146; walk 0.8 → 12.38 (pulls) | 340; 0.80 → 7.34 (pulls) | 0.946, 0.958 → rest; 1.384, 1.431 → grazing at 1.03 | 330 col.; v 4.56 → 16.6; max \|o\| 0.191; height |
| 2 | 135; walk 0.7 → 9.54 (pulls) | — | 0.812, 0.821 → rest; 1.151, 1.183 → grazing at 0.84 | 307 col.; v 4.71 → 14.6; max \|o\| 0.184; height |
| 1 | 137; walk 0.65 → 8.20 (pulls) | — | 0.747, 0.754 → rest; 1.041, 1.067 → grazing at 0.75 | 303 col.; v 4.81 → 13.5; max \|o\| 0.179; height |

  - **What this leaves for Phase 5:**
    - The couplet gaits must reach the pace another way, if at all: as daughters of the pace or trot, where the
      half-stride offset breaks (PC → APC with offset leaving 1/2).
    - The daughters of PCIP may link to the in-place couplet families or to PKIP.
    - The two crossings that lack their G ray may hide a family that neither study has.
* Code (Codex; brief 2026-12-08 and three fix rounds), in `Sym_Build/`:
  - `CoupletRays(set)` groups the asymmetrical couplet rays by crossing, and picks the one to continue: an APC ray,
    preferably the one in the edge table.
  - `BuildCouplet(set, k, member)` copies the rays to `S0/_Rays_Asym`, `S1/_Rays_Asym` (since Phase 5) and continues a ray in pieces of 150
    steps, up to 2,500 columns. A member already within 1e-3 of a stored branch or its mirror is skipped.
    - It cuts where the offset passes 1/2 (landing on pace/trot), back through 0 (return to pronking), or at a jump
      to another orbit.
    - It stores every branch in one apex chart and polishes every column with class `APC`/`ATR`.
    - It classifies the end: landing, return, rest, grazing, jump, height, speed, closed, column limit, or numerical.
    - It refines a landing to a pace orbit, derives the image by the hind swap, and saves the raw continuation
      first. `'FromRaw'` rebuilds both files from it.
    - Files: the computed branch under the ray's name (`S0/APCIPE1_<set>[_dupk].mat`, `S1/APC1_<set>.mat`), the image
      as `ATR…_hind.mat` (or `APC…_hind.mat`).
  - `BuildSymInPlace(set, 'PCIP'|'TLIP')` solves the pace (or tölt) in place at its zero-speed end, continues the
    family both ways with radius 0.01, and stores it in one apex chart (also `'FromRaw'`). Files: `S0/PCIP_<set>.mat`,
    `S0/TRIP_<set>.mat`, `S0/TLIP_<set>.mat`, `S0/TLIP_<set>_hind.mat`.
  - `CheckCouplets(sets, outFile)`: VS4.
* Done when: VS4 passes.

**Phase 5 — Floquet analysis and daughters (Codex for the build script; runs by Claude).**
* Goal: every +1 crossing on every computed symmetrical and couplet branch, refined, switched, its rays continued and
  matched. The daughters that match no stored branch are listed for Phase 5b.
* **Phase 5a — daughters (designed 2026-12-08, revision 9).**
  - **Parents:** every computed branch in `S0/` and `S1/`, that is every file without `derived_from`: PC, TL and
    APC1 in `S1/`; PCIP, TLIP (set 3) and the APCIP/ATRIP families in `S0/`. That is 8 to 15 parents and 2,000 to
    2,600 columns per set.
    - The images (TR, TRIP, `…_hind`) are not run. Leg swaps and the mirror are symmetries of the model, so the
      daughters of an image are the images of the daughters. Phase 6 derives their edges and marks them as derived
      (S-D1).
  - **Call:** `BranchDaughters_Quadruped_v2(parent, known, <S0|S1 folder>, opts)`, as the asymmetrical tree calls it.
    - Known folders: the set's `S0/`, `S1/` and the asymmetrical `C0/`, `C1/`, `C2/` (read only). A ray that lands
      on PIP, PK, a bound or a gallop is then certified against the asymmetrical tree.
    - Options for every parent:
      - Radius 0.02, 60 ray steps;
      - the `search` contact rules with RequireRetraction false;
      - MatchTolerance 1e-3;
      - SwapPlaneTrials 24;
      - Root `P2_All_Common_Quadrupedal_Gaits/`, so every name in records and tables is relative.
    - Speed range: moving parents use [0, 9], as the asymmetrical C1 parents do. Parents in place use all columns.
    - A parent can be rerun with other options, for example Radius 0.05 where a ray stays undecided.
  - **Output** (S-D4):
    - records in `<S0|S1>/_Floquet/`, rays in `<S0|S1>/_Rays/`;
    - per parent, `_logs/daughters/<stem>_daughters.mat`: edges, crossings, rays, failures, options;
    - per set, `symmetrical_daughter_edges.csv`. Phase 6 turns it into the edge table.
    - The Phase 4 copies of the asymmetrical rays move to `<S0|S1>/_Rays_Asym/`, and `BuildCouplet` writes them
      there from now on.
  - **Cost:** spectra take about 0.8 s per column (asymmetrical C1 logs). With the rays, that is about an hour per
    set. Two sets run at a time, single-threaded.
  - **Checked by hand:**
    - every kernel of dimension 2 or more;
    - every run of rejected spectra;
    - every undecided ray;
    - every new daughter: its labels, speeds, contact rules and nearest stored branch.
  - **Expected:**
    - At set 4, the pace has crossings at speeds 0.752 and 2.172 (± 0.02), each with a ray certified on the tölt
      (either sequence).
    - The PIP → APCIP and PK → APC links come from Phase 4 (VS4). A daughter has no crossing at its own junction, so
      Phase 5 cannot see them again.
  - **Questions it answers** after Phase 4 found no landing of the PK daughter on the pace:
    - Does the pace or trot have couplet daughters, where the offset leaves 1/2?
    - Where do the daughters of PCIP go? Its walking part pulls at every set, so the contact rules (S-D3) decide which
      links count.
    - Do the crossings of APC1 lead to the gallops or back to the pace?
  - **Results (2026-12-09, revision 10; `Audit/Daughters/README.md`, report `CheckSymDaughters_phase5a.txt`).**
    - **Run.**
      - It took 1.6–4.0 h per set at sets 1–3 and 4.8 h at set 4, plus 12.8 h for set 4's pace in place.
      - Set 4's pace in place was searched only up to apex height 2.3 (columns 183–719, the range of the other
        sets). Its long-flight part (columns 1–182, 18 crossing pairs) is not searched; a spectrum there hung at
        82 GB.
      - Since then every job runs under a 12 GB memory watchdog.
    - **VS5 fails on 6 items, all diagnosed, none in the check code:**
      - two tölt-side refinements of the pace/tölt point (sets 1, 2), each certified from the pace side;
      - a complex-pair artefact on the pace (set 3);
      - set 3's high-speed pace/tölt point: its refinement failed, but the geometry supports it;
      - a duplicate record of a triple crossing (set 4);
      - a ray file overwritten by a second crossing record in the same columns (set 4, shared-code flaw below).
    - **Expected set 4 pace crossings:** speeds 0.7506 and 2.1813, each with two rays certified on the tölt. Pace →
      tölt is certified at both speeds at sets 1, 2 and 4, and at the low speed at set 3.
    - **Pace → couplet gaits: yes.**
      - PC → APC0 at apex speed 0.64 / 0.71 (sets 1, 2) and PC → APC2 at 1.81 (set 4). These are new branches where
        the couplet offset leaves 1/2.
      - None at set 3.
    - **APC1 → the gallops, not back to the pace.** Its one crossing (apex speed 5.32 / 5.23 / 5.09 / 4.94) certifies
      on the asymmetrical C1_GG1 and C1_GE1 at all four sets.
    - **Daughters of PCIP: none reaches PKIP or the in-place couplets** within the ray length.
      - Its pace multiplier crosses 1 twice, close together. One crossing joins the stored moving pace: certified
        at set 4, by hand at sets 1 and 2 (on PC at 4e-8). At set 3 the two crossings almost merge, the junction
        is not recorded, and the edge rests on VS4.
      - The other crossing starts a second moving pace (all sets), which is not stored.
      - Set 4 also sends moving paces at apex heights 1.03–1.97.
      - In place, set 4 gives PCIP-W just above rest and branches APCIP0, APCIPE2, APCIPG2 and GIPN2/GIPG2/GIPE2,
        from double multipliers.
    - **Tölt daughters:** TL → GG0 (set 3, 0.21); TL → GE0 and GG0 (set 4, 0.82 and 0.84).
    - **Unresolved:** 5 crossings with no ray. Undecided rays: 2, 2, 0 and 44 at sets 1–4. All travel under 0.01,
      and at set 4, 38 of the 44 stay in place.
    - **Shared code, for the asymmetrical session (not changed here):**
      - `BranchDaughters_Quadruped_v2` identifies a ray file by (parent, columns, number), so two crossing records
        in one column pair overwrite each other's rays;
      - its parent test keeps slow moving rays from an in-place parent as "parent";
      - two evaluations ran away in memory (82 GB, 14 GB).
* **Phase 5b — new daughters (designed 2026-12-09, revision 11).**
  - **Goal:** answer what 5a left open. Where do the moving daughters go, and which daughters in place are distinct?
  - **What the 5a rays show** (census of every ray that is not certified: `Audit/Daughters/logs/p5b_census.txt`):
    - The two rays of a crossing are images of each other (median 1e-13 to 1e-5 apart), so a crossing gives one
      daughter, not two.
    - **Moving daughters** (mean speed at the ray's end):
      - APC0, 0.61 / 0.68 (sets 1, 2), and APC2, 1.78 (set 4);
      - GG0, 0.21 (set 3), and GE0, 0.77, and GG0, 0.76 (set 4);
      - the second moving pace from the pace in place: 0.06 / 0.07 / 0.09–0.11 (sets 1–3);
      - the set 4 paces from the pace in place: 0.18–0.57, 7 rays at four pairs of apex heights.
    - **The rest stay in place or creep:**
      - gallop rays (GE1, GG1) from the in-place couplet families, at |speed| ≤ 0.015 after 60 steps;
      - at set 4, many rays of the pace in place (labels PCIP, APCIP0/2, APCIPE2, APCIPG2, GIPN2, GIPG2, GIPE2, GN2)
        that travel less than 0.01.
    - **Why the slow paces stay "parent" or "undecided".** `OrbitSignature` (the 5a match) holds the period, the
      energy and the event phases, but not the speed. So a pace that moves slowly away from the pace in place stays
      within 1e-3 of it.
  - **Decisions (taken here):**
    - **Speed-aware signature:** the `OrbitSignature` rows plus the mean speed. A leg swap keeps the speed and the
      mirror negates it. Every match in 5b uses it.
    - **Continued:** every distinct new daughter that moves, and every distinct new daughter in place of symmetrical
      or couplet class.
    - **Listed only:** asymmetrical daughters that stay in place or creep (GE1, GG1, GIP…, GN2 from parents in
      place). They belong to the asymmetrical C0 tree and are passed to the asymmetrical session.
    - **The new asymmetrical branches** (GE0, GG0 from the tölt) are continued to their ends and matched against
      the asymmetrical tree. Their own daughters are not searched here (Phase 7).
    - **Set 4 pace in place above apex height 2.3** (columns 1–182) stays unsearched (cost; open).
  - **Slice 5b.1 — sort the rays** (Codex: `Sym_Build/SpeedSignature.m`, `Sym_Build/SortSymRays.m`, the check
    `Sym_Build/CheckRayGroups.m` for VS5b.1; brief `Audit/Daughters/briefs/brief_phase5b1.md`).
    - Checked by hand first (`Audit/Daughters/code/p5b_sigcheck.m`): with the speed row, the rays that 5a left
      undecided on the pace lie 8e-6 to 4e-5 from it, and the second moving paces lie 0.02 to 0.11 from it.
    1. Rays: every ray of every 5a record (`_logs/daughters/*_daughters.mat`), whatever its status.
    2. Known branches: every file in the set's `S0/` and `S1/` (computed and derived) and the asymmetrical branch files
       of `C0/`, `C1/`, `C2/` (read only). Their signatures are cached in `<set>/_logs/signatures/`.
    3. Per ray:
       - its label, class (symmetrical, couplet or asymmetrical) and speed at its end;
       - whether it stays in place (|speed| ≤ 1e-6 in every column);
       - its travel from the refined critical orbit, in the speed-aware signature.
    4. **Match** (as `MatchRay`, but speed-aware):
       - certified on a known branch (or an image of it) if the travel is ≥ 0.01 and the median distance is ≤ 1e-3;
       - new if the travel is ≥ 0.01 and nothing matches;
       - undecided otherwise.
       - The nearest asymmetrical ray (`C0|C1|C2/_Rays`, `S0|S1/_Rays_Asym`) within 1e-3 is also noted: a daughter
         that the asymmetrical tree has found too.
    5. **Groups:** rays that lie on each other (median ≤ 1e-3 under some image, a shorter ray as a prefix of a longer
       one) form one group, across parents and crossings of a set. A group is certified on a branch, new, or
       undecided.
    6. **Seeds:** for each new group, the member that travels furthest. It is flagged `continue` by the decisions
       above.
    7. Output: `<set>/symmetrical_ray_groups.csv` (one row per ray, with its group) and
       `<set>/_logs/ray_groups_<set>.mat`.
  - **Slice 5b.1 results (2026-12-09).** VS5b.1 passes at all four sets (`Audit/Daughters/CheckRayGroups_phase5b1.txt`;
    sort logs `Audit/Daughters/logs/p5b1_set*_first.txt`; the sort takes 8–18 min per set).
    - Pair rule changed (fix round 1): the two rays of a crossing are one daughter only where the crossing breaks a
      symmetry. At the APC1 crossing they are two daughters (GE1, GG1, certified on `C1_GE1`, `C1_GG1`). At the tölt
      crossings of the pace they are the two halves of TL, which do not lie on each other. The check now asks
      instead that every ray 5a grouped with an earlier ray of its crossing is in that ray's 5b group.
    - Every ray certified in 5a is certified again on the same branch. Of the slow paces from the pace in place, one
      per set is certified on PC (sets 1, 2: [72 73] / [76 77]; set 4: [672 673]) and the others are new (sets 1, 2:
      [67 68] / [71 72]; set 3: [91 92] and [104 105]).

    | set | rays | groups | certified | new | undecided | continue | extend | listed |
    |---|---|---|---|---|---|---|---|---|
    | 1 `10_20_0p85_ll0p65` | 32 | 21 | 6 | 14 | 1 | 5 | 0 | 10 |
    | 2 `10_20_0p85_ll0p7` | 27 | 20 | 6 | 13 | 1 | 4 | 0 | 10 |
    | 3 `10_20_1_ll0p8` | 32 | 22 | 4 | 16 | 2 | 5 | 0 | 13 |
    | 4 `10_20_2` | 78 | 56 | 7 | 43 | 6 | 29 | 5 | 15 |

    - **To continue (48 groups):**
      - moving (17): APC0 (sets 1, 2), APC2 (set 4); the second moving pace PC-W (sets 1, 2; two at set 3);
        GG0 (set 3), GE0 and GG0 (set 4); 7 paces leaving the set 4 pace in place at apex 1.04–1.99 (speed 0.18–0.57);
      - in place (31): two couplet daughters of the couplets in place at each of sets 1–3 and one at set 4 (travel
        0.33–0.37, 0.05–0.07 from every stored branch); PCIP-W at set 1; at set 4, 9 couplet and 14 pace daughters of
        the pace in place (5 of them `extend`: travel < 0.01).
    - **Set 4's pace in place crosses +1 26 times.** Most crossings come in pairs a few columns apart (195/202,
      266/273, 354/360, 467/471, 600/601), where a complex pair of multipliers meets +1 and leaves again (the model
      has no damping, so multipliers come in pairs μ, 1/μ). The daughters of such a pair may be short bridges between
      its two columns, so the landing rule below accepts a landing 0.01 from the start.
    - **Listed for the asymmetrical session (48 groups):** gallop rays (GE1, GG1) from the couplets in place that creep
      (|speed| ≤ 0.023), and at set 4 the GIP…/GN2 daughters of the pace in place. Each is ≥ 0.018 from the nearest
      asymmetrical ray, so none is a ray the asymmetrical tree already has.
  - **Slice 5b.2 — continue the seeds** (Codex: `Sym_Build/BuildDaughterBranch.m`, `Sym_Build/CheckDaughterBranches.m`;
    check `VS5b.2`; brief `Audit/Daughters/briefs/brief_phase5b2.md`).
    - Each seed flagged `continue` or `extend` is followed away from its parent, as `BuildCouplet` does: pieces of 150
      steps, radius 0.05 (0.01 in place), the `search` rules, up to 2,500 columns or 3 hours per seed (the limit is
      also enforced inside a piece, through the solver's stop hook).
    - Order per set (revised in fix round 2): by the seed's symmetry key, parents first — pronking, symmetrical in
      place, symmetrical moving, couplet in place, couplet moving, asymmetrical in place, asymmetrical moving — then
      by group. A seed within 1e-3 (median, speed-aware) of a branch built before it is skipped as contained.
    - Stop tests on every new column, in this order of precedence (fix rounds 2–3):
      - **landing:** the segment between two consecutive columns (any of the 8 images) comes within 1e-3 of a
        known branch's polyline (S0, S1, the asymmetrical C0–C2, the parent included, and the 5b.2 branches of
        groups built earlier), ≥ 0.01 from every image of the critical orbit, after the branch has departed from
        that branch (distance now ≤ 0.1 × its largest distance so far). The branch is cut at the segment's nearer
        endpoint. It stops only where it meets a branch it cannot be the parent of; a crossing of a branch it
        dominates (symmetry class rank pronking > symmetrical > couplet > asymmetrical, and in place > moving) is
        recorded and the branch goes on. A seed that never departs from a known branch stops as `follows known
        branch`. Measuring on segments matters: a step of 0.009 can cross a branch 2e-4 away while both columns
        are 8e-3 from it.
      - **junction:** a column whose label is of a more symmetric family than the seed, and really on it (class
        defect ≤ 1e-6, or |speed| ≤ 1e-6 for a rise to in place), ends the branch before it. The piece beyond is
        saved as a seed for that family (`_junction<k>.mat`).
      - **class exit and corner:** a symmetrical or couplet seed whose column's class defect exceeds 1e-6 has
        jumped onto a less symmetric branch; any seed whose consecutive signature steps turn by more than 60°
        (cosine < 0.5) has switched branches. Either is cut, the piece beyond is saved (`_exit<k>.mat`), and the
        continuation restarts from the last two good columns with radius/4, then radius/16 (at most 3 restarts).
        If that fails, the end is `class exit` or `branch switch`. On every other branch built so far the step
        cosine stays ≥ 0.935.
      - **state jump:** as in `BuildCouplet` (with a signature-step ratio > 10, so a chart break at a touchdown is
        not a jump).
      - **closure:** the solver's "closed component" stop is accepted only if the last segment lies within 1e-3
        of the branch's own polyline 30 or more columns (and 0.05 of arc length) back; otherwise it is recorded as
        unconfirmed and the branch goes on (at most 5).
    - Every column is polished with the seed's class (none for the asymmetrical class) where it is not already
      within 1e-10, then stored in one apex chart. Raw continuations are saved and reused: a rebuild replays the
      stop tests over them and continues only where the old end was a landing, `follows`, or an unconfirmed closure.
    - The landing, crossings, class exits, junction and unconfirmed closures are stored in the new branch's record
      and in the set table; stored branch files are not changed.
    - Files: `<S0|S1>/<label>_<set>.mat` (S0 if the seed stays in place), named by the seed's last label, with `_dup<k>`
      when the name is taken; the hind image is named as in Phases 3–4 (PC ↔ TR, APC ↔ ATR with `_hind`, otherwise
      `_hind`) and skipped if it equals the branch. Table `<set>/symmetrical_daughter_branches.csv`.
    - Then `BuildSymDaughters` runs on the new symmetrical and couplet branches, and `CheckSymDaughters` (VS5) on
      every parent.
  - **Cost:**
    - The sort needs one stride integration per column (about 20,000 per set; minutes).
    - 48 seeds to continue (estimate before 5b.1: 15). Many of set 4's 24 in-place seeds should end as contained or
      land at the other column of their pair. At about 30 min each: 10–25 h, two jobs at a time (one per set).
    - The 5a search on each new symmetrical or couplet branch: 1–2 h each.
    - Measured (2026-12-12): the round 3 builds took 14–36 min per set at sets 1–3 (round 2 raw checkpoints
      replayed) and 45 h at set 4 (33 branches, up to 2,415 columns; four stopped at the 3-hour cap). The 5a searches
      on the new branches took 2.0–3.2 h per set at sets 1–3, about 10 s per column. Set 4's new branches hold about 35,000 columns, 22,000 of them on the 13 in-place pace families.
* Done when: VS5 passes (the 6 items of 5a are documented above), and VS5b.1 and VS5b.2 pass.

**Phase 6 — the trees and the report (Codex for the tree script; documents by Claude).**
* Edge and node tables, a tree figure per set (as `_Tree/` of the asymmetrical sets), contact rules (S-D3) on every
  column, and a comparison of the four sets.
* A list of new gait types: label, invariants (q, duties, flights, speed range), parent, and whether it joins the
  asymmetrical tree.
* Done when: VS6 passes.

**Phase 7 — later.** One tree with both halves (the links found in Phases 4–5); the symmetrical gaits along the
paths of the asymmetrical event maps; lb ≠ 0.5, where the fore–aft mirror is lost.

## 5. Validation

| ID | Phase | Check | Pass |
|---|---|---|---|
| VS1.1 | 1 | fixtures of `gifix.m`, plus pace/trot under a hind swap, the tölt under a fore swap, and legs with duty within 1e-8 of 0 or 1 | each fixture gets one label, `maxStance`, flight count and sequence from 25 time origins (including 1e-9 shifts and one next to an event); duties 0.5 + 5e-9 at q 0.25 give `TL-A` (the triple support is shorter than Tol) and 0.5 + 1e-4 give `TL-W` |
| VS1.2 | 1 | labels of every column of every stored asymmetrical branch and ray, before vs after | identical |
| VS1.3 | 1 | labels of every column of the 72 legacy branches, before vs after | identical, except `IP` added where |speed| ≤ 1e-6 and `maxStance` changes at cells shorter than 1e-8 (listed) |
| VS1.4 | 1 | `BranchNameParts` | old names parse as before; `PCIP_…`, `TRIP-W_…`, `TLIP-A_…` parse |
| VS2 | 2 | `SymmetricPolish` | the 5 drifted legacy columns return to PC/TR with defect ≤ 1e-10 and residual ≤ 1e-10; 100 random legacy columns move ≤ 1e-8; the hind- and fore-renamed pace give the same orbits (1e-8) and lie on the stored trot (median ≤ 1e-4); `both` returns the tölt unchanged and `fore` swaps its sequence |
| VS3 | 3 | the symmetrical branches at each set (`CheckSymBranches`) | every column: residual ≤ 1e-9, symmetry defect ≤ 1e-10, and for pace/trot pair defect ≤ 1e-10, none rejected by the polish; each derived image equals the renamed computed branch (1e-8 across the branch); every recipe built or contained in a built branch; at set 4, inside the legacy speed range, pace, trot and tölt within median 1e-4 and 95th percentile 1e-3 of the legacy polylines, and along the tölt the first `TL-W` → `TL-A` at 0.84 ± 0.02 and the next `TL-A` → `TL` at 3.40 ± 0.02 |
| VS4 | 4 | couplet branches and gaits in place (`CheckCouplets`) | each crossing's couplet rays continued to a documented end, or contained in a built branch; every column residual ≤ 1e-9 and couplet constraint ≤ 1e-10 (polish-rejected columns listed); in place |speed| ≤ 1e-6; one apex chart per branch (step ratio to the neighbouring steps ≤ 20); each image equals the renamed computed branch (1e-8, slide removed, same apex); every stored ray of the crossing, cut at a jump to another orbit, lies within 1e-3 of one built branch or its mirror, apart from overhangs ≤ 1e-2 at its two ends; for each landing, the refined junction is a pace (trot) orbit with offset 1/2 within 1e-6, within 1e-3 of the couplet branch and of the stored PC (TR) branch; PCIP at every set and TLIP at set 3: |speed| ≤ 1e-6, symmetry (and pair) defect ≤ 1e-10, and the moving branch's zero-speed end (quadratic in speed from its three end columns) within max(1e-3, 0.1 × the end column's own distance) of the family, measured at the best apex |
| VS5 | 5 | daughters of every computed `S0/`, `S1/` branch (`CheckSymDaughters`) | each parent's spectra current (same `results` as the stored branch), every column of its range analysed or a repeat, runs of rejected spectra listed; every +1 crossing refined (`refined`, or `bracket` with \|g\| ≤ 1e-4) and switched; every ray certified (median ≤ 1e-3 to the named image of the stored branch, recomputed and equal to the recorded one within 1e-9), new, or undecided with the reason, and none failed; new and undecided rays listed with their labels, speeds and nearest stored branch; kernels of dimension ≥ 2 listed; the edge CSV holds every parent's rows; at set 4, two pace crossings at 0.752 and 2.172 (± 0.02), each with a ray certified on the tölt |
| VS5b.1 | 5b | ray groups (`SortSymRays`) | every ray of every 5a record is in exactly one group; every ray that 5a grouped with an earlier ray of its crossing in that ray's group (revised in fix round 1; was: the two rays of each crossing in one group); every ray certified in 5a certified again on the same branch or an image of it; the hand checks of 5a reproduced: sets 1, 2 pace in place [72 73] / [76 77] certified on PC or TR, [67 68] / [71 72] new, set 3 [91 92] new, set 4 [672 673] certified on TR; each cached signature equal to a fresh one (1e-12) on 3 columns per file; each new group has one seed and a `continue` flag that follows the decisions |
| VS5b.2 | 5b | continued daughters (`CheckDaughterBranches`) | every seed flagged `continue` or `extend` is built, or lies within 1e-3 of a branch built before it; each end documented; every column residual ≤ 1e-9 and class defect ≤ 1e-10 (symmetrical and couplet classes; polish-rejected columns listed and ≤ 1e-6); no corner (step cosine < 0.5); state steps > 20 × their neighbours listed as chart breaks or large steps (revised in fix rounds 2–3; was: step ratio ≤ 20); each image equals the renamed branch (1e-8); the seed ray within 1e-3 (median, speed-aware) of its branch; the first landing recomputed by segments against the branches that existed when the group was built equals the recorded end (none for other ends), each crossing within 1e-3 of a branch the daughter dominates; no missed junction; each class exit, corner, junction and closure recomputed from its saved evidence; build version current |
| VS6 | 6 | every edge of each tree | a status and evidence; no junction listed twice; the figures checked by eye; the new gait types listed with their invariants |

## 6. Execution

* Codex briefs are self-contained, with no `--model`/`--effort` and no secrets. Every diff is reviewed and every
  MATLAB check is run by Claude (Codex cannot run MATLAB). At most 3 fix rounds per slice.
* Computing resources (the user's limit, 2026-12-08). The machine (18 cores, 48 GB) is shared with the asymmetrical
  session and with the user's own MATLAB. Rules:
  - At most 2 MATLAB batch processes from this session at a time, each with `-singleCompThread` (about 1.5 GB each).
  - No `parfor`, `parpool` or multithreaded MATLAB.
  - Check the load before every long run (`uptime`, `ps -axo pcpu,rss,command | grep MATLAB`), and wait if free memory
    is below about 4 GB.
  - Long runs go in the background, so the four sets run two at a time. Logs go in `<set>/_logs/`.
* Before Phase 1 touches `Gait_Identification.m` or `BranchNameParts.m`, the asymmetrical session is told, and VS1.2
  is run before and after.
* Nothing is committed, pushed or stashed without the user's word; no branch switch (the folder is shared with the
  asymmetrical session).

## 7. Progress log

* **2026-12-08 — plan started (revision 1).**
  - Phase 0 done. Codex reviewed the identification math, read only, in one pass. Every claim was tested in MATLAB:
    the scripts are in `Audit/Identification/code/`, the logs in `Audit/Identification/logs/`.
  - The verdict is in `Audit/Identification/README.md`.
  - The 72 legacy branches are copied to `Legacy_S1/` with an inventory.
  - Found in the asymmetrical edge tables: the couplet rays from PIP and PK (§1.3).
  - Waiting for S-D1 to S-D4 before Phase 1.
* **2026-12-08 — decisions (revision 2).**
  - The user decided S-D1: pace and trot are different gaits, kept separately. Each is computed once and the other
    derived by renaming the legs.
  - S-D2 to S-D4 are taken as recommended.
  - S-D5 (whether to split TL into lateral and diagonal sequence) is added as open.
  - Phase 1 started.
* **2026-12-08 — Phase 1 done (revision 3).**
  - Codex built the change; one fix round. The first version counted a leg with duty within Tol of 1 as never on the
    ground. Now such a leg counts as in stance throughout.
  - Changed: `Gait_Identification.m` and `BranchNameParts.m` (shared; the asymmetrical session was told before), and
    the new `Sym_Build/CheckIdentification.m`.
  - The checks were run in MATLAB and all pass:
    - 13 fixtures at 25 time origins, 0 failures;
    - 109,551 stored columns (593 asymmetrical files, 72 legacy branches) before vs after: 0 changes of label, key,
      flights, symmetry or `maxStance`;
    - 9 name cases, 0 failures;
    - a pace in place and its hind-swapped image labelled `PCIP-W` / `TRIP-W`.
  - No stored column runs in place (smallest |speed| 3.4e-4), so `IP` appears only on new orbits.
  - S-D5 to be asked now.
* **2026-12-08 — S-D5 decided (revision 4).**
  - The user: if the two sequences come from one entire branch, there is no need to tell them apart; otherwise, two
    names.
  - Every legacy tölt branch followed far enough holds both sequences (`seqbranch.txt`), so `TL` stays one label and
    no shared code changes.
  - Phase 2 started.
* **2026-12-08 — Phase 2 done (revision 5).**
  - Codex built `Sym_Build/RenameLegs.m`, `SymmetricPolish.m` and the check `CheckSymmetryTools.m`, with one fix
    round. In the first version the SVD cutoff kept a direction along the family that is only finite-difference
    noise, so columns that were already exact moved by up to 1.7e-5. The cutoff is now 1e-6 relative. The check also
    compares the two renamed pace copies with the slide along the branch removed.
  - All checks pass in MATLAB (`Audit/Symmetry_Tools/CheckSymmetryTools_phase2.txt`):
    - the hind- and fore-renamed pace are the same orbits (5.2e-9 across the branch);
    - the renamed pace lies on the stored trot (median 9.4e-6);
    - the tölt is unchanged by swapping both pairs, and its sequence swaps with the fore legs;
    - the 5 drifted columns polish back to PC/TR (defect ≤ 5e-15);
    - 100 random legacy columns move ≤ 4.9e-11.
  - Seen in shared code, not changed: `PoincareSectionRegulation` can slide a column it re-anchors along its family
    by up to 7.8e-7. The column stays exact, so this only affects comparisons column by column.
* **2026-12-08 — Phase 3 done (revision 6).**
  - Codex built `SymSets.m`, `BuildSymBranch.m` and `CheckSymBranches.m`, with two fix rounds:
    - keep the continuation's column order instead of sorting by speed;
    - test whether a carried seed is contained before re-solving the second seed. The second round ran in a fresh
      Codex thread, because the first thread reported an active writer.
  - 8 computed branches and 8 derived images at the four sets; VS3 passes at all four.
  - Results in the Phase 3 table.

* **2026-12-08 — Phase 4 designed (revision 7).**
  - Survey of the stored couplet rays (read only): in place the couplets stay in step (offset 0), so the in-place
    rays cannot reach the pace in place; the moving rays from PK drift apart and are the road to the pace (Phase 4
    notes).
  - VS4 made precise; the Phase 4 brief sent to Codex.
* **2026-12-08 — Phase 4 done (revision 8).**
  - Codex built `CoupletRays.m`, `BuildCouplet.m`, `BuildSymInPlace.m` and `CheckCouplets.m`, with three fix rounds:
    1. the apex at a landing, a false landing at exact rest, every member of a crossing built, full columns for the
       identification;
    2. renamed image columns that cannot be re-anchored are kept, and the raw continuation is saved first;
    3. apex-invariant zero-speed distances, one apex chart per branch, a cut at a jump to another orbit, end
       overhangs in coverage, and rebuilds from the raw continuation.
  - All four sets built, then rebuilt from raw after round 3. Crossing 1 at set 1 was rebuilt from its jump-free
    `ATRIPE1` ray.
  - VS4 passes at all four sets (`Audit/Couplets/CheckCouplets_phase4.txt`):
    - chart step ratio ≤ 5.3;
    - interior coverage ≤ 5.7e-4, end overhangs ≤ 6.1e-3;
    - zero-speed ends within 1.6e-5 (pace) and 1.2e-3 (tölt).
  - Found: no landing of the PK daughter on the pace (offset peaks at 0.18–0.20); the in-place couplet families end
    at rest or grazing; the pace in place is one family at every set and pulls where it walks; the tölt in place
    exists at set 3 and pulls. Results in the Phase 4 notes.
* **2026-12-08 — Phase 5a designed (revision 9).**
  - Parents: the computed `S0/`, `S1/` branches; images get derived edges in Phase 6.
  - `BranchDaughters_Quadruped_v2` with the asymmetrical tree's options. Records and rays go to `_Floquet/` and
    `_Rays/` (S-D4), so the Phase 4 copies of the asymmetrical rays move to `_Rays_Asym/`.
  - VS5 made precise; the Phase 5a brief sent to Codex.
* **2026-12-09 — Phase 5a run (revision 10).**
  - Codex built `Sym_Build/BuildSymDaughters.m` and `CheckSymDaughters.m`, with one fix round (to the check).
  - All four sets built.
    - Set 4's pace in place is restricted to apex height ≤ 2.3, after a spectrum near its end hung at 82 GB.
    - A wider ray radius (0.05) was tried at set 1, then dropped: it cannot reach the certification length and it
      ran away in memory.
  - VS5 fails on 6 items, each diagnosed (Phase 5a results). Fix rounds 2–3 are not needed: none is in the check
    code.
  - Audit in `Audit/Daughters/` (README, report, scripts, logs).
  - Next: design Phase 5b (continue the moving daughters; sort the in-place ones by symmetry).
* **2026-12-09 — Phase 5b designed (revision 11).**
  - Census of every ray that is not certified (`Audit/Daughters/code/p5b_census.m`, log in `logs/`):
    - the two rays of a crossing are images of each other;
    - the moving daughters are APC0, APC2, GE0, GG0 and the paces from the pace in place;
    - the 5a signature has no speed, which explains the slow paces left "parent" or "undecided".
  - Decisions: a speed-aware signature; continue the distinct moving daughters and the distinct symmetrical or
    couplet daughters in place; list the creeping asymmetrical ones for the asymmetrical session.
  - Two slices: 5b.1 sorts the rays (VS5b.1), 5b.2 continues the seeds (VS5b.2). The 5b.1 brief was sent to Codex.
* **2026-12-09 — Slice 5b.1 done (revision 12).**
  - Codex wrote `SpeedSignature.m`, `SortSymRays.m` and `CheckRayGroups.m`. One fix round: the brief's pair rule was
    wrong (the rays of a crossing are one daughter only where it breaks a symmetry), so the check now uses the
    grouping 5a itself made. VS5b.1 passes at all four sets.
  - 48 groups to continue (17 moving, 31 in place) and 48 listed for the asymmetrical session (§4, Phase 5b).
  - The 26 crossings of set 4's pace in place are real: mostly pairs a few columns apart, where a complex pair of
    multipliers meets +1 (`Audit/Daughters/code/p5b_pcip4.m`).
  - Slice 5b.2 refined (landing 0.01 from the start, a 3-hour cap per seed, a table per set) and briefed to Codex.
  - Codex wrote `BuildDaughterBranch.m` and `CheckDaughterBranches.m`. Pilot (set 1, group 13, the second moving
    pace): 275 columns, speed 0 → 1.33, 0.088 or more from the stored pace, so a new pace branch. It stopped at a false
    jump: at the walk-to-run change (PC-W → PC) the stored apex wraps from phase 0.50 to 0.00, so the state step is
    177 times its neighbours while the orbit's signature step is half of theirs. Fix round 1: a jump must also show
    in the signature step (ratio > 10); a seed that follows a known branch is recorded, not stored. Pilot files set
    aside; sets 1 and 2 building.
  - Set 2 built all 4 groups (6965 s), and set 1 was stopped after 2 of 5. Three flaws and one check fault:
    - a missed landing: APC0 crosses the new walking pace between two columns, 1.9e-4 from it, but each column is
      8e-3 away, so the 1e-3 vertex test never fired;
    - a parent could stop where a daughter meets it;
    - set 1's APC0 jumped off its class at column 313 (defect 4e-12 → 0.02) onto an asymmetric branch, and the
      polish then stalled on the asymmetric columns;
    - the chart check fails where the apex passes a touchdown (walk-to-run change), though the signature is smooth.
  - Fix round 2: landing measured on segments; a branch stops only on a branch it cannot be the parent of
    (symmetry class, in place), and parents are built first; class exits are cut, saved and restarted with a
    smaller radius; raw checkpoints are reused; the check accepts chart breaks with a smooth signature. Round 1
    outputs of sets 1 and 2 set aside (raw checkpoints kept).
  - Set 2 found so far: a walking pace PC-W from the pace in place to speed 19.6 (run from column 253), 0.09 or
    more from the stored pace; APC0 links the stored pace (its column 83) to it (its column 193); two in-place
    APCIPE1 branches whose period grows (1.6 → 4.4) as they settle.
* **2026-12-10 — Slice 5b.2, round 2 runs (revision 12, continued).**
  - Round 2 code run at sets 1–3 (logs `Audit/Daughters/logs/p5b2_set*_r2.txt`); set 4 started. Sets 1 and 2 pass the
    check; set 3 fails on GG0.
  - Working as designed: set 2 APC0 lands on PC-W at column 399 (6.4e-5); set 1 APC0 leaves its class at column 313
    (onto GN0, piece saved) and restarts; set 3 PC-W leaves its class at column 900 (onto APC2) and restarts.
  - Found:
    - set 1 APC0 ended 'closed' after its restart, but the branch goes straight on (0.017 from the nearest column 30
      back): the solver's revisit test is not evidence of a closure;
    - set 1 PCIP-W ends where every duty reaches 1 (typed 'numerical');
    - set 3 GG0 meets a second tölt family at its column 42/43 (exactly tölt-symmetric, defect 1e-13, 0.08 from the
      stored TL in every image), turns onto it (step cosine 0.15) and follows it to the stored TL (TL column 34);
    - the check's jump rule fails on an aligned large step at the end of GG0's ray (cosine 0.99);
    - the 3-hour cap is tested only between pieces: set 3's second PC-W spent 6.4 h in one run; set 4's PCIP group
      29 spent 5.3 h polishing columns that were already within 1e-10.
  - Fix round 3 (the last): closures confirmed by the signature; end types 'full stance', 'junction', 'branch
    switch', 'unconfirmed closure'; a corner (step cosine < 0.5) is cut and restarted like a class exit; a column
    on a more symmetric family ends the branch as a junction and the piece beyond is kept as a seed; the time limit
    holds inside a piece; only columns outside 1e-10 are polished. Calibration: on every other branch built so far
    the step cosine stays ≥ 0.935.
* **2026-12-10 to 2026-12-12 — Slice 5b.2, round 3 runs (revision 13).**
  - The round 1 and 2 outputs were set aside and all four sets rebuilt with the round 3 code (build version
    `5b2-r3`; logs `Audit/Daughters/logs/p5b2_set*_r3.txt`). VS5b.2 passes at all four sets. The 86 stored branches
    are unchanged (md5); the shared code is unchanged by this session. Results: `Audit/Daughters/README.md`, Phase 5b.2.
  - Found: a second tölt family TL-W at set 3 (GG0 reaches it at a junction); walking paces PC-W born on the pace in
    place at sets 1–3, to speeds 18–23; APC0 joins the pace and PC-W at sets 1 and 2; at set 1 APC0 leaves its class
    into GN0/GE0; at set 4, 12 more in-place pace families, 7 moving pace families born on the pace in place, and a
    closed APC2 loop on which the tölt's GE0 and GG0 both end.
  - Gap: the closure test runs only when the solver reports a closed component. Set 4's APC2 loop (about 690
    columns) was not reported, so it ran 3.6 laps to the column limit. Its 5a search uses columns 1–690.
  - The 5a search ran on the 13 new branches of sets 1–3 (3–10 rays each, mostly new). Old 5a records listed rays as
    new that now lie on 5b.2 branches; the 16 parents concerned were matched again with `Reuse`. VS5 at sets 1–3 now
    fails only on 6 crossings that cannot be switched: the 4 known from 5a and 2 real crossings beside failed map
    columns (set 2 APCIPE1_dup4 528/529, set 3 PC-W 146/147).
  - Set 4's 5a search ran on GE0, GG0, APC2 (one lap), the 7 moving paces and the 10 in-place couplets (26.3 h):
    78 rays, 59 new, 19 undecided, 6 crossings not switched (GE0 1, APC2 2, the moving paces 3). Each moving pace
    family gives tölt (TL-A) and couplet (APC2) daughters, as the stored pace did; the in-place couplets give only
    in-place daughters. The 13 in-place pace families are not searched: about 22,000 columns,
    more than a week in one slot; at sets 1–3 the in-place parents gave mostly in-place asymmetrical rays. The user
    decides whether to search them.

* **2026-12-13 — Slice 5b.2, fold diagnosis, record refresh and VS5 (revision 13).**
  - The six set 4 crossings that are not switched are energy folds, not branch points: at each one the energy has
    its extremum at the flagged pair and one real multiplier passes through +1 (GE0 131/132, APC2 334/335 and
    485/486, PC_dup3 253/254, PC_dup5 381/382, PC_dup6 359/360). Refinement finds a kernel of M − I of dimension 1,
    as a fold gives. The two new items at sets 2 and 3 are not folds (energy monotone).
  - The first VS5 run listed 19 stale rays on five old set 4 parents (APCIPG1, ATRIPE1, PCIP, PC, TL). Their records
    were refreshed with `Reuse` (2.2 h in all). PCIP must keep its record's `Indices` 183:719: two tries without
    it ran the spectrum of column 720 again, which hangs with unbounded memory, and were killed (once by the system,
    once by the 12 GB watchdog).
  - VS5 fails on 28 items, all diagnosed (`Audit/Daughters/README.md`, VS5 verdict (5b.2)): 6 at sets 1–3 (4 from
    5a, 2 real crossings beside failed map columns); at set 4 the 13 in-place pace families without a record, the
    6 folds, PCIP crossing 13 [354 355] from 5a, and 2 rows of the shared ray-file flaw at the two column pairs that
    hold two crossings ([195 196], [601 602]).
  - Open: the user's choice on set 4's in-place pace families; the ray-file flaw and a direct closure test (both
    need shared or 5b.2 code); then Phase 6.
