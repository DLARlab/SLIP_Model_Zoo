# Leg renaming and symmetric polish (Phase 2, 2026-12-08)

Phase 2 of `../../BUILD_PLAN_Symmetrical_Gaits.md` added two tools to `../../Sym_Build/`. This folder holds the
evidence that they work.

* `RenameLegs(results, swap)` swaps the hind legs, the fore legs or both, then re-anchors each column at its canonical
  apex. This is how a trot branch is made from a pace branch (S-D1).
* `SymmetricPolish(results, class, opts)` runs Newton on the periodic residual plus the event conditions of the class
  ('symmetric', 'PC', 'TR', 'APC', 'ATR'). It takes minimum-norm SVD steps and drops singular values below
  `RankTolerance` (1e-6) times the largest, so a column does not slide along its family.

## Check (`CheckSymmetryTools_phase2.txt`, all pass)

| Check | Result |
|---|---|
| Pace at (10, 20, 2, 1) renamed by the hind swap and by the fore swap | the same orbits: 5.2e-9 across the branch; along it, the two copies differ by up to 7.8e-7 (see below) |
| Renamed residuals; labels | ≤ 1.2e-12; all 451 PC/PC-W columns become TR/TR-W |
| Renamed pace vs the stored trot branch | median 9.4e-6, 95th percentile 1.8e-4 (max 0.036 where the trot is coarse) |
| Tölt with both pairs swapped | the same orbit, 4.0e-9 |
| Tölt with the fore legs swapped | lateral ↔ diagonal in all 556 columns |
| The 5 drifted legacy columns (`TL-A` on pace/trot branches) | back to PC/TR, pair defect ≤ 5e-15, residual ≤ 3.3e-13 |
| 100 random legacy columns polished with their own class | move ≤ 4.9e-11; 14 polished (each dropped one singular value), 86 already within 1e-12, 0 rejected |

## Fix round

In the first run (`logs/CheckSymmetryTools_round0.txt`, diagnosis in `logs/p2diag_round0.txt`), two checks failed:

* The polish moved columns that were already exact by up to 1.7e-5. Along the family the Jacobian has a singular
  value of about 1e-8, which is finite-difference noise (relative 2e-10 to 6e-10). The next one is at least 2e-5
  relative. The first cutoff (1e-10 relative) kept that noise direction, so the step slid along the family. The
  cutoff is now 1e-6.
* The hind- and fore-renamed pace differed by 3.4e-7 at the six lowest-speed columns. The hind-renamed columns there
  had to move to the other apex, and `PoincareSectionRegulation` polished them after the move. Both copies are exact
  (residual 5e-13), so they are points of the same branch slid along it. The check now removes the slide along the
  branch tangent before it compares.

Note on the shared regulator: re-anchoring a column at another apex can slide it along its family by up to about
1e-6. The column stays an exact solution of the same branch. This matters only for comparisons column by column, not
for labels or branches.
