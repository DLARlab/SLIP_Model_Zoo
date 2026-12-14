# Parameter selection for C2 (2026-12-03 and 04)

Which parameters [kl ks J ll] keep C1 as it is at (10, 20, 2, 1) and give C2 the
expected links? Result, reasons and decisions: §1.7 and D6–D10 of
`BUILD_PLAN_Asymmetrical_Bifurcation_Tree.md`. Always osa 0, lb 0.5, krl 1.
Speeds are mean speeds (not apex `dx`).

| File | Content |
|---|---|
| `screening.csv` | 594 sets, seeds from the old scans (`SLIP_Quadruped/S2_Asymmetrical_Gaits_1D`) |
| `margins_10_20_0p85_ll0p65.csv` | 54 sets around the proposed one; BG2 carried over from it at fixed speed. Replaces `screening.csv` where both have a set: 12 cells there had a bad BG2 seed |
| `series_10_20_J_ll1.csv` | (10, 20, J, 1), J 0.9–2.2 in steps of 0.05: where each link changes |
| `fallback_path_ll_then_J.csv` | from (10, 20, 2, 1) to ll 0.65, then down in J |
| `trees_0p85_ll0p65.txt`, `trees_0p9_ll0p7_and_1p8.txt`, `tree_5p5_15_0p975_ll1.txt` | the traced links at the candidates |
| `tree_10_20_0p85_ll0p7.txt`, `trees_0p85_ll0p67_to_0p75.txt` | the same at longer legs: ll 0.70, and 0.67, 0.68, 0.69, 0.75 |
| `candidate_orbits_10_20_0p85_ll0p65.mat`, `candidate_orbits_10_20_0p85_ll0p7.mat` | 29 × N orbits (X, E, Para) at the two sets: seeds for Phase 10. `FG2_slow` (both) and `HG2_slow` (0.65 only) are the slow half-bounds, the stretch that retracts; `GE2_loop` (0.70 only, 29 × 64) consecutive orbits of the loop of gallops `C2_GE2`, from a continuation with the repository's code (residual below 1e-12; plan §1.7l) |
| `bg2_multipliers_low_speed.csv` | the multipliers of BG2's two leg pairs, and the determinant that changes sign at a +1, for every stored column below mean speed 4.3 at both leg lengths |
| `slow_fore_halfbound.csv` | the slow half-bound with spread fore legs at 25 sets (J 0.85–1.02, ll 0.55–0.825): where it retracts, and whether it is one branch with FG2 |
| `trees_J0p95_1p0_ll0p75_0p8.txt` | the traced links at J 0.95 and 1.0, ll 0.75 and 0.80 |
| `joined_fore_halfbound_J0p9_1p02_ll0p75_0p8.txt` | FG2 and its gallops at the sets where the slow half-bound is part of it |
| `candidate_orbits_10_20_1_ll0p8.mat`, `tree_10_20_1_ll0p8.txt` | seeds and traced links of the third set, (10, 20, 1.0, ll 0.80) |
| `hg2_pulling_stretch_10_20_1_ll0p8.mat` | third set: the 62 orbits between the push boundaries of `C2_HG0_L` and `C2_HG2_H`, legs pulling in 57 of them (repository's code) |
| `low_speed_gallop_paths.csv` | the slow gallop of (10, 20, 2, 1), carried along parameter paths: 447 sets with its speed range, leg force, spread of both leg pairs, and the range in which every leg pushes and retracts |
| `low_speed_gallop_orbits.mat` | that gallop, 29 × N, at J 2.0 / ll 1.0, 1.8 / 0.96, 1.6 / 0.92, 1.4 / 0.88 and 1.0 / 0.80 (`gallop_J2_ll1`, …); (10, 20) everywhere |
| `low_speed_gallop_and_BG2.png` | its speed range and BG2's lowest speed with every leg pushing, along two paths |
| `bounding_in_place_paths.csv` | bounding in place (BIP) carried along six paths, 178 sets: the energy range in which every leg pushes, and the junction to BG2 |
| `bounding_in_place_orbits.mat` | BIP, 29 × N, at (10, 20, 2, 1) and (10, 10, 2, 1) |
| `tree_10_10_2_1.txt` | the traced links at (10, 10, 2, 1), with BIP |
| `swing_stiffness_map.csv` | 397 sets with softer swing springs (kl 10, ks 4–16, J 1.1–2.5, ll 0.55–1.0), same columns as `screening.csv` |
| `leg_length_references.md`, `leg_length_references.csv` | leg length over hip-to-shoulder length of animals, robots and earlier models, with sources |
| `candidate_orbits_10_20_2.mat` | seeds of (10, 20, 2, 1) for `10_20_2/` (plan, Phase 10.8): PK1, BG2_low and the crossings on C1's BG, BE and on BG2, from the traces in `code/j2_traces` |
| `checks_2026-12-06.txt`, `checks_2026-12-07.txt` | the output of `CheckC0C1`, `CheckC2` and `CheckTree` at every built set: after the 0.80 repair (three sets), and after the J 2 build (four sets) |
| `s3_gallop_survey.csv` | the 121 gallop branches of the old survey `S3_Galloping_Gaits_Para_Varing` (script `code/s3survey.m`): parameter ranges, labels, speeds and residuals; seeds for Phase 11a |
| `code/` | the scripts that made these; `code/low_speed/` the search for half-bounds and gallops at low speed (plan §1.7i); `code/set_10_20_1_ll0p8/` the seeds of the third set and the proposed repair of nearly singular columns (`brief_repair_by_newton_steps.md`, not applied; plan §1.7j); `code/low_speed_gallop/` the slow gallop, BIP and the sets with softer swing springs (§1.7k); `code/fast_gallops/` the two gallops added at ll 0.70 (§1.7l): `export_gallops.py` takes the screening solver's orbits (from `code/low_speed/g3.py`, `gn2.py`), `gal1.m` continues them with the repository's code (`GE2_loop` is its first 64 columns), `gal3.m` the daughter search on both. Scratch paths are written into them |

Criteria (columns of the CSV files): `C1_order_intact` — both bounds start at A,
BG has HG before FG, BE has FE before HE; `F_gait_leaving_BG2` — FG3 runs to
high speed, FG2 returns to low speed; `HG1_ends_on` — C1's BG (as at
(10, 20, 2)) or C0; `BG2_low_end` — `v=0`: reaches zero speed with every leg
pushing, `pull`: stops at a push boundary. `unresolved` and `other` mean the
trace gave no answer or another one; they do not prove that a link is absent.

How far to trust it: the traces come from a separate solver of the v2 equations
(`code/slip.py`, `code/cont.py`), not from the repository's pipeline. It
reproduces the certified C1 edges and the C2 links at (10, 20, 2). The orbits in
the `.mat` file were checked with `Quadrupedal_ZeroFun_v2`,
`ContactAdmissibility`, `Gait_Identification` and `FloquetAnalysis_Quadruped_v2`
(`code/chk.m`, `code/chk2.m`). At ll 0.65 and 0.70 the whole tree has since been
computed and certified with that pipeline: `../../10_20_0p85_ll0p65`,
`../../10_20_0p85_ll0p7`, `../../Tree_Build`; every junction lies within 0.02 of the trace.

Leg length at (10, 20, 0.85): the tree is the same from 0.65 to 0.70, except
that HG2 stays above mean speed 3.2 up to ll 0.69 and at 0.70 also runs down to
0.51, where its legs stop retracting. At 0.75 HG2 ends at a push boundary (mean
speed 0.67) instead of reaching C1's BG.

The seeds at ll 0.70 were made with `code/export.py`, `export2.py` and
`export3.py` after setting ll to 0.70, the heights of pronking in place to
0.705–0.80 and the lower end of the BG window to mean speed 4.1.

The scripts are a record, not a tool: they read `scan.pkl` and `seeds.pkl`, which
`scanall.py`, `grid.py`, `seedl.py` and `tri.py` build from the old scans, and
some paths point to a scratch folder that no longer exists.
