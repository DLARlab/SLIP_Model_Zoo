# Symmetrical gaits

A gait is symmetrical (Hildebrand) when, in the hind pair and in the fore pair,
the right leg's touchdown and liftoff follow the left leg's by exactly half a
stride. `Gait_Identification` tests this on the event timings, on the circle,
within 1e-8 of a stride.

Abbreviations are unchanged from the earlier code:

| Abbreviation | Gait |
|---|---|
| `PC` | pace: ipsilateral legs (left pair, right pair) move together |
| `TR` | trot: diagonal legs move together |
| `TL` | four-beat gaits: tölt and the other lateral-sequence gaits, and the diagonal-sequence gaits (`info.footfallSequence` tells them apart) |
| `IP` | in place (\|mean speed\| ≤ 1e-6), after the pattern: `PCIP`, `TRIP-W`, `TLIP-A` |
| `-W`, `-A` | walking (`PC`, `TR`: not exactly two flight phases; `TL`: more than two legs on the ground at a time), ambling (`TL`: two) |

No solution of the asymmetrical study is symmetrical: the closest one has a leg
pair 1.7e-4 of a stride away from half a stride. The symmetrical branches of
this folder were computed in Phases 3 and 4 of the plan. Branches are saved as
`<abbr>_<kl>_<ks>_<J_pitch>.mat` (`BranchFileName`), as all newly computed
branches; symmetrical gaits have no continuum prefix.

The model is planar (both hind legs on one hip, both fore legs on the other), so
a pace orbit and a trot orbit are the same motion with the legs renamed, and so
are a lateral- and a diagonal-sequence four-beat gait
(`Audit/Identification/README.md`).

| Item | What it holds |
|---|---|
| `BUILD_PLAN_Symmetrical_Gaits.md` | the plan of the symmetrical study (independent of the asymmetrical plan) |
| `Audit/Identification/` | whether the identification defines the symmetrical gaits well: verdict, the Phase 1 fix and its check, scripts, logs (2026-12-08) |
| `Sym_Build/` | build and check code of the symmetrical study: `CheckIdentification.m` (Phase 1); `RenameLegs.m`, `SymmetricPolish.m`, `CheckSymmetryTools.m` (Phase 2) |
| `Audit/Symmetry_Tools/` | the Phase 2 check report and the diagnosis of its fix round |
| `Sym_Build/SymSets.m`, `BuildSymBranch.m`, `CheckSymBranches.m` | Phase 3: the four sets, the branch build (one branch per call) and its check |
| `10_20_2/`, `10_20_1_ll0p8/`, `10_20_0p85_ll0p7/`, `10_20_0p85_ll0p65/` | one folder per parameter set: `S1/` holds the moving branches (`PC_…`, `TL_…` computed; `TR_…`, `TL_…_hind` derived by a hind swap) and the moving couplet branch from pronking (`APC1_…`, image `ATR1_…_hind`); `S0/` holds the gaits in place (`PCIP_…`, `TRIP_…`, `TLIP_…` at ll 0.8) and the in-place couplet branches (`APCIP…`, `ATRIP…`); `S0/_Rays_Asym/`, `S1/_Rays_Asym/` copies of the asymmetrical rays they start from; `S0|S1/_Floquet/` and `S0|S1/_Rays/` the Phase 5 spectra, critical orbits and daughter rays; `_logs/daughters/` one record per parent and `symmetrical_daughter_edges.csv` the daughters of the set; `_logs/` the continuation logs and raw checkpoints, `CheckSymBranches_<set>.txt` the Phase 3 check |
| `Sym_Build/CoupletRays.m`, `BuildCouplet.m`, `BuildSymInPlace.m`, `CheckCouplets.m` | Phase 4: the couplet rays grouped by crossing, their continuation, the gaits in place, and the check |
| `Audit/Couplets/` | Phase 4: the check report for the four sets, diagnostics, contact rules of every branch, the Codex briefs |
| `Sym_Build/BuildSymDaughters.m`, `CheckSymDaughters.m` | Phase 5a: Floquet daughters of every computed `S0/`, `S1/` branch (through the shared `BranchDaughters_Quadruped_v2`) and their check |
| `Audit/Daughters/` | Phase 5a: the check report for the four sets, the notes (run times, the restricted set 4 pace in place, hand checks, edges, new daughters), scripts, logs, the Codex briefs |
| `Sym_Build/SpeedSignature.m`, `SortSymRays.m`, `CheckRayGroups.m` | Phase 5b.1: the speed-aware orbit signature, the sort of every 5a ray into groups (output `<set>/symmetrical_ray_groups.csv`, `<set>/_logs/ray_groups_<set>.mat`, cache `<set>/_logs/signatures/`) and its check (report `Audit/Daughters/CheckRayGroups_phase5b1.txt`) |
| `Sym_Build/BuildDaughterBranch.m`, `CheckDaughterBranches.m` | Phase 5b.2: continue each seed flagged `continue` or `extend` to a branch (stored in `S0/`, `S1/` with its hind image; table `<set>/symmetrical_daughter_branches.csv`, log `<set>/_logs/daughter_branches_<set>.mat`, raw checkpoints `<set>/_logs/daughters_5b/`) and its check |
| `Audit/Branches/` | Phase 3 notes (the walking pace at ll 0.65) |
| `Legacy_S1/` | the 72 legacy branches of the old `S1_Symmetrical_Gaits_1D` (pace, trot, tölt at (10, 20, 2, 1) and one parameter away), seeds only, with an inventory |
