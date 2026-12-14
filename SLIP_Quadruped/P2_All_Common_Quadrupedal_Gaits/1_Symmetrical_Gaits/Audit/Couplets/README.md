# Phase 4 notes: couplet branches and gaits in place (2026-12-08)

The branches are in `../../<set>/S0/` (in place) and `../../<set>/S1/` (moving). The stored asymmetrical rays they
start from are copied to `S0/_Rays_Asym/` and `S1/_Rays_Asym/` (in `S0/_Rays/` and `S1/_Rays/` until Phase 5, which uses those folders for its own rays). The raw continuations are in `../../<set>/_logs/*_raw.mat`.
The VS4 report for all four sets is `CheckCouplets_phase4.txt`.

## How it was run

1. `code/phase4set.m` ran `BuildSymInPlace` (PCIP everywhere, TLIP at set 3) and `BuildCouplet` on every member of
   every crossing group, two sets per MATLAB job (`logs/phase4_A.txt`, `logs/phase4_B.txt`).
2. `CheckCouplets` on three sets then failed for four reasons that are not physical (`logs/CheckCouplets_before_round3.txt`):
   - **Apex chart.** The tölt in place has four apexes of the same height. Its zero-speed distance, measured in
     another apex chart, read 4.54; at the right apex it is 1.2e-3 (`code/tlipcheck3.m`).
   - **Apex switch.** The canonical apex of the tölt in place switches between columns 93 and 94: the step is 148
     times its neighbours, while the energy changes by only 6e-4. Re-anchored at the previous apex, the step equals
     its neighbours (`code/chartcheck.m`).
   - **Jumps.** Two stored asymmetrical rays jump to another orbit next to rest (`code/jumpscan2.m`, `code/dup3check.m`):
     - set 3 `APCIPE1_10_20_1_ll0p8_dup3` after column 49: energy 0.80001 → 0.9396, T 1.379 → 1.964;
     - set 1 `APCIPE1_10_20_0p85_ll0p65` after column 37: T 1.309 → 2.262.
     
     The offsets −0.34 and 0.5 seen in those files came from the jumped-to columns.
   - **Coverage.** It failed only where a duplicate ray reaches past an end of the built branch, by up to 6e-3: at
     the pronking end (rays of one crossing start at slightly different points) or at rest (`code/coverdiag.m`).
3. Codex fix round 3 (`briefs/fix_phase4_r3.md`):
   - apex-invariant distances;
   - one apex chart per branch (`TrackApex`);
   - a cut at a state jump;
   - end overhangs ≤ 1e-2 in coverage;
   - `'FromRaw'` rebuilds.

   `code/phase4fix.m` rebuilt every branch from its raw continuation (`logs/phase4fix_A.txt`, `logs/phase4fix_B.txt`).
4. VS4 then passed at three sets. At (10, 20, 0.85, 0.65) one ray of crossing 1, `ATRIPE1`, failed coverage
   (`logs/CheckCouplets_before_ll0p65_group1_rebuild.txt`, `code/cover65.m`, `logs/cover65.txt`).
   - It lies within 3.7e-8 of the built image over 37 columns.
   - Unlike the computed `APCIPE1` ray, which jumps after column 37, it goes on smoothly to exact rest. Its last four
     columns (energy − ll from 1e-6 to 0) lie 0.008–0.0105 past the cut end, just over the 1e-2 overhang bound:
     as the duty tends to 1, the liftoff times move fast.
   - The crossing was therefore built from `ATRIPE1` (image `APCIPE1_…_hind`). `APCIPE1` is then contained. The
     first build and its raw file are in `../../10_20_0p85_ll0p65/_logs/superseded/`.
   - Known reporting flaw in `CheckCouplets` (not changed, the fix rounds are used up): when no stored file covers a
     ray, the "closest" file it names can be one whose vertices the whole ray clamps to (interior max 0). The verdict
     is unaffected: such a reference cannot pass unless the whole ray lies within 1e-2 of one end vertex.

## Contact rules (`code/pushranges.m`, `logs/pushranges.txt`)

* Every couplet branch pushes at every column. The moving APC1 branches also retract at every column.
* The walking pace in place pulls everywhere except its rest columns, at all four sets.
* At set 4 the pace in place with flights (energy 1 → 5.21) pushes.
* The tölt in place at set 3 pulls throughout.

The search allows pulling (S-D3); acceptance by the contact rules comes in Phase 6.

## Shape of the gaits in place (`code/pcipshape.m`, `logs/pcipshape.txt`)

* **Set 4, pace in place.**
  - Column 1 is near grazing: energy 5.21, duty 0.056, two flights.
  - The energy falls to the rest energy 1 at column 598, where the duty is exactly 0.5.
  - From there the family walks up to energy 9.91, with duty 0.70.
* **Sets 1–3, pace in place.** It starts at rest with duty 1 and walks up in energy, with duty falling to about 0.71.
* **Set 3, tölt in place.** The four legs land a quarter stride apart, with duty 0.97 → 0.71 as the energy rises
  from 0.7999 to 7.34.

## Couplet families (`code/membercover.m`, `code/raysurvey*.m`)

* Each crossing on PKIP sends an E family and a G family (extended and gathered swing). Each family also has its
  APC/ATR image.
* The members of a group that are images of the computed ray lie within 3e-3 of it. A distinct family lies 0.26–0.36
  away.
* At set 3 crossing 1 and set 2 crossing 3, only the E family was stored by the asymmetrical study.
