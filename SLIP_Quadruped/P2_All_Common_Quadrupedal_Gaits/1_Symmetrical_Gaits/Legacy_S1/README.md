# Legacy symmetrical branches (seeds)

Copied on 2026-12-08 from the old repository, `SLIP_Quadruped/S1_Symmetrical_Gaits_1D` (read only there). The file
names and folders are kept. The old folder holds 81 `.mat` files, of which 72 are different: the branches at
(10, 20, 2, 1) were stored in up to five subfolders and are kept here once, at the top. The three still pictures
(`Amble.png`, `Tolt.png`, `Walk.png`) are copied; the three GIF animations (7 MB) are not.

These branches were computed with the old code. They are seeds only: every branch used in the build is solved again
with the repository's v2 code. `legacy_inventory.csv` lists, for each file, the parameters, the labels given by the
current `Gait_Identification` (with counts), the largest symmetry defect and residual, the range of the hind-to-fore
phase (fore minus hind mid-stance, in (−1/2, 1/2]), the speed range, and the flight counts and most legs on the
ground. Produced by `../Audit/Identification/code/s1inv2.m`.

Each branch is at fixed parameters. The base is P = [kl ks J ll osa lb krl] = [10 20 2 1 0 0.5 1]; the folders vary one
parameter from it.

| Folder | Gait | Varied | Values | Files |
|---|---|---|---|---|
| top | pace, trot, tölt | none | (10, 20, 2, 1) | 3 |
| `Pace/kl` | pace | kl | 5–9, 11–15 | 10 |
| `Pace/ks` | pace | ks | 10, 13, 15, 17, 22, 25, 27, 30 | 8 |
| `Pace/ll` | pace (PC), walking pace (PC-W) | ll | PC 0.5, 0.6, 0.8, 1.1, 1.3, 1.5; PC-W 0.5, 0.6, 0.8 and, in `PC-W/`, 1.1, 1.3 | 11 |
| `Trot` | trot | ks | 10, 13, 15, 17, 22, 25, 27, 30 | 8 |
| `Tolt/j` | tölt | J | 1, 1.1, 1.2, 1.3, 1.5, 3, 5, 10 | 8 |
| `Tolt/kl` | tölt | kl | 5–9, 11–15 | 10 |
| `Tolt/ks` | tölt | ks | 10, 13, 15, 17, 22, 25, 27, 30 | 8 |
| `Tolt/ll` | tölt | ll | 0.5, 0.6, 0.8, 1.1, 1.3, 1.5 | 6 |

What they show (details in `../Audit/Identification/README.md`):

* All 72 solve the model (residual ≤ 9.0e-10) and are symmetrical to 1.9e-9.
* The trot branches are the pace branches with the hind legs swapped (the model is planar).
* At ll 1 the pace runs from zero speed (−0.014) to 19.8 in one branch, walking (`PC-W`) up to 0.69–0.74 and then
  running. At ll 0.5, 0.6 and 0.8 the walking part (from zero speed to about 0.9–1.2) and the running part (from about
  0.9–1.2) are stored as separate branches (at ll 0.8: −0.023 to 0.865, and 0.898 to 16.05).
* The tölt branch at (10, 20, 2, 1) walks (`TL-W`, speed 0.33–0.84), ambles (`TL-A`, 0.84–3.40) and then runs with
  four flights (`TL`, 3.4–19.5). Its legs are about evenly spaced (hind-to-fore phase near 1/4), except in the amble,
  where the phase passes through 0 twice (speeds 0.75 and 2.17): there the tölt meets the pace.
* None of the four parameter sets of the asymmetrical study is stored. The nearest are ll 0.8 at J 2 (pace, tölt)
  and J 1 to 1.2 at ll 1 (tölt).
