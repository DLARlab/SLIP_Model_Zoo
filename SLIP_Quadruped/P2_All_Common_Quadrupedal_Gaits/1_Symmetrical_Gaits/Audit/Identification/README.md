# Are the symmetrical gaits well defined? (2026-12-08)

Check of `4_Solution_Management/Gait_Identification.m` and `PoincareSectionRegulation.m` for the symmetrical gaits:
the math reviewed by Codex (read only, no file changed), every claim then tested here in MATLAB on the 72 legacy
branches of `../../Legacy_S1/` and on timing fixtures.

## Verdict

**The test for a symmetrical gait is sound, and the label does not depend on the apex the section picks.** The classes
PC, TR and TL never overlap and leave no gap. Four points must be fixed or decided before the search, and three more
need care during it.

1. **Pace and trot are the same orbits in this model (decision S-D1).** The model is planar: BL and BR sit on one hip,
   FL and FR on the other, with the same parameters. Swapping the two hind legs (or the two fore legs) turns every pace
   orbit into a trot orbit with the same torso motion. The stored trot branch at (10, 20, 2, 1) is the stored pace branch
   with the hind legs swapped: median distance 9.4e-6, 95 % below 1.8e-4, column spacing 0.05
   (`logs/s1swap2.txt`). In the same way a lateral-sequence and a diagonal-sequence four-beat gait are one orbit
   (both are labelled TL). What the model can tell apart is the hind-to-fore phase q, taken modulo half a stride, together
   with the duty factors of the hind and fore legs. PC and TR remain useful as names of one labelling.
2. **Symmetrical gaits in place have no label (fix).** Asymmetrical labels get `IP` when |mean speed| ≤ 1e-6;
   symmetrical labels never do. The legacy pace and trot branches start just past zero speed (−0.014 and −0.017 at column 1,
   0.006 and 0.003 at column 2), so each leaves an orbit in place that would be labelled like a moving one. In addition
   `BranchNameParts` does not read a name such as `PCIP_10_20_2.mat` (`logs/s1tl.txt`).
3. **`maxStance` can depend on where the stride starts (fix).** `StanceStructure` drops cells shorter than 1e-8 of a
   stride before it counts the legs on the ground. A triple support shorter than that is counted or not, depending on the
   time origin. The same exactly symmetric timings give `TL-A` from one origin and `TL-W` from another. The cases
   duties 0.5 + 5e-9 (`TL-A` although every leg is on the ground more than half the stride) and a triple support of 1e-3
   of a stride (`TL-W` from both origins) are in `logs/gifix.txt`. Only a triple support shorter than 1e-8 of a stride is
   affected, so in practice it moves a label by at most one column at a boundary.
4. **The walk suffix is not Hildebrand's duty factor (decision S-D2).**
   - For PC and TR, `-W` means no flight. For equal duties that is the same as duty ≥ 1/2.
   - For TL, the suffix comes from the most legs on the ground: 3 or more is `-W`, 2 is `-A`, 1 is none.
     `TL-W` is possible with a fore duty of 0.2, and `TL-A` with no flight at all (q 0.25, duty 0.3).
   - On the legacy tölt branch the two definitions agree, because its legs are about evenly spaced (q ≈ 0.25):
     `TL-W` has duty 0.50–0.71, `TL-A` 0.24–0.50, `TL` 0.09–0.23 (`logs/s1tl.txt`).

During the search:

5. **Drift off the pace/trot subspace.** PC and TR need the paired events equal within 1e-8 of a stride. Five legacy
   pace or trot branches each have one column labelled `TL-A` between neighbours labelled PC or TR, all near the
   fast end. The two checked are 2.3e-8 and 3.8e-7 off (`Pace/kl/BD1_11_20_2_PC.mat` column 441 of 450,
   `Trot/BD1_10_25_2_TR.mat` column 452 of 458). The tolerance is right; those orbits are not accurate enough. Every
   stored symmetrical column must report its symmetry defect, and columns that exceed 1e-9 must be polished.
6. **TL is not always a four-beat gait.** Paired touchdowns with unequal hind and fore duties (q = 0, duties 0.4 and
   0.3) give `TL-A` although the gait has two beats. Such an orbit is not in an invariant subspace, so it should not
   persist along a branch; reporting q and the duties with each label shows it if it occurs.
7. **The stored apex can jump by half a stride along a branch.** A symmetrical orbit has its apexes in pairs with equal
   height; the tie goes to the apex followed soonest by BL's touchdown. Where a BL or BR touchdown passes the apex, the
   stored state switches to the partner apex (it is the same orbit with both pairs swapped). The Floquet analysis treats
   such a column as a chart change (a gap). `LegacySymmetric` in `PoincareSectionRegulation` assumes event times wrapped into
   [0, T); 70 of 535,936 stored event times (legacy symmetrical plus the asymmetrical trees) are not, so an apex choice
   could differ there. This has not been seen to change a label.

## Evidence

| Check | Result | Log |
|---|---|---|
| Legacy branches load and solve | 72 branches (unique files), residual ≤ 9.0e-10, symmetry defect ≤ 1.9e-9 | `../../Legacy_S1/legacy_inventory.csv` |
| Label at every apex | 304 orbits re-anchored at each of their 2–6 apexes (40 columns each of PC, TR, TL): no label changes | `logs/s1checks.txt` |
| Pace with legs relabelled | solves the model (residual 4.8e-13) and lies on the trot branch (median 9.4e-6) | `logs/s1swap2.txt` (the first comparison of `logs/s1checks.txt` and `logs/s1swap.txt` compares at the wrong apex: there the fore-swapped pace is the trot shifted by half a stride) |
| Odd single columns | 5 pace or trot branches have one `TL-A` column (the two checked drift 2.3e-8 and 3.8e-7 off PC/TR); 10 of the 33 tölt branches have one column on an exact pace orbit (the two checked: paired events within 2e-12), e.g. `Tolt/kl/BD1_12_20_2_TL.mat` column 52 | `logs/s1checks.txt`, `../../Legacy_S1/legacy_inventory.csv` |
| Tölt branch at (10, 20, 2, 1) | TL-W 0.33–0.84, TL-A 0.84–3.40, TL 3.4–19.5 (speed); q crosses 0 (pace) at speeds 0.752 and 2.172 | `logs/s1tl.txt` |
| Timing fixtures | the counterexamples of points 3, 4 and 6 reproduce | `logs/gifix.txt` |

## Fix (Phase 1 of `../../BUILD_PLAN_Symmetrical_Gaits.md`, built and checked 2026-12-08)

Points 2 and 3 are fixed. Points 4 and 6 now have measurements in `info`, and the labels are unchanged. Points 1, 5
and 7 are handled in Phases 2 and 3 of the plan.

The change touches only the symmetrical branch of `TypeOfGait`, the leg count of `StanceStructure` for symmetrical
orbits, and `BranchNameParts`. The asymmetrical code path is unchanged, including its flight count and `maxStance`.

1. `IP` for symmetrical gaits: `PCIP`, `TRIP-W`, `TLIP-A` (pattern, then `IP`, then the suffix), and " in Place" in
   the name. `info.key` stays `pattern + suffix` without `IP`, so a seed search treats a gait in place and the moving
   gait as one. Asymmetrical keys keep their `IP`.
2. For symmetrical orbits, `maxStance` comes from a circular sweep. Events within Tol of each other form one group
   (single linkage, also across the end of the stride), and stance is counted between groups. A leg whose touchdown
   and liftoff fall in one group is in stance throughout if its duty is above one half, and never otherwise.
   Asymmetrical orbits keep the old count: no asymmetrical label uses it, and the sweep would change `maxStance` on
   12 stored asymmetrical columns.
3. New fields in `info`, with no label change:
   - `duty` (BL, FL, BR, FR);
   - `lateralPhase` (Hildebrand's phase: FL touchdown after BL touchdown, in [0, 1));
   - `footfallSequence`: 'lateral' for q in (Tol, 1/2 − Tol), 'diagonal' for q in (1/2 + Tol, 1 − Tol), and ''
     for pace and trot;
   - `symmetryDefect` (largest distance from half a stride);
   - `pairDefect` (the smaller of the pace and trot pairing errors).
4. `BranchNameParts` reads `(PC|TR|TL)(IP)?(-W|-A)?`.

Check (`../../Sym_Build/CheckIdentification.m`, report `logs/CheckIdentification_phase1.txt`):

| Check | Result |
|---|---|
| 13 timing fixtures at 25 time origins (including shifts of 1e-9, one next to an event, pace/trot under a hind swap, the tölt under a fore swap, legs with duty within 5e-9 of 0 or 1) | label, `maxStance`, flights, sequence and duty the same from every origin; 0 failures |
| Every column of every stored branch, before vs after: 593 asymmetrical files (77,293 columns) and the 72 legacy branches (32,258 columns) | 0 changes of label, key, flight count or symmetry; 0 changes of `maxStance` |
| Name parser, 9 cases | 0 failures |
| A pace orbit in place (`pcip_orbits.mat`, speed −4.8e-17) and its hind-swapped image | `PCIP-W` and `TRIP-W`; both names parse (`logs/pcip_label.txt`) |

No stored label changes, because no stored symmetrical column runs in place (the smallest |speed| is 3.4e-4) and the
asymmetrical folders hold no symmetrical column (`logs/ipcount.txt`). The baseline is `labels_before_phase1.mat`,
made with the code at HEAD by `code/labelbase.m` (`logs/labelbase_before.txt`).

## Code

`code/` holds the scripts that produced the logs (run from the repository root, with the repository's folders on the
path): `s1inv2.m` (inventory), `s1checks.m`, `s1swap.m`, `s1swap2.m`, `s1tl.m`, `gifix.m`; for Phase 1,
`labelbase.m` (the before-change labels; run with the HEAD copy of `Gait_Identification.m` first on the path) and
`ipcount.m`.
