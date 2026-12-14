# Phase 3 notes: the symmetrical branches at the four sets (2026-12-08)

The branches are in `../../<set>/S1/`; each set's check report is `../../<set>/CheckSymBranches_<set>.txt`.

## The walking pace at (10, 20, 0.85, 0.65)

At the first three sets, the walking-pace recipe (a legacy or earlier `PC-W` seed carried to the set) was found inside
the stored pace branch, so no separate file was written. At (10, 20, 0.85, 0.65) the carried seed failed the 1e-3
containment test, and the second seed could not be found at radius 0.05. `code/pcw1diag.m` and `code/pcw1diag2.m`
(logs in `logs/`) show that the seed is on the stored branch:

* It is 1.2e-3 (inf-norm) from the chord between stored columns 56 and 57, which are 0.065 apart. At that column
  spacing the chord itself can be that far from the curved branch.
* Its speed (0.4210) and period (1.7213) lie 47% of the way between those two columns (0.4177 → 0.4247 and
  1.7292 → 1.7125), matching its place on the chord (46%).
* A second seed exists at radius 0.02 and 0.01. The failure at 0.05 is local, not a sign of another family.

So the walking pace is part of the pace branch at all four sets.
