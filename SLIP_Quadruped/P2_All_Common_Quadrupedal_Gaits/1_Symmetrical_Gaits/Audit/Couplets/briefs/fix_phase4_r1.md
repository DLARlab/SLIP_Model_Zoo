Fix round 1 for the Phase 4 files you wrote in P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build (BuildCouplet.m, CheckCouplets.m, CoupletRays.m; BuildSymInPlace.m only if item 6 needs it). I ran a survey in MATLAB; the findings below come from real data. Same constraints as before: only these files; no edits elsewhere; no figures; no parallel code.

1. Apex flip at the landing (BuildCouplet RefineLanding/Junction; CheckCouplets CheckLanding).
   - Problem: PoincareSectionRegulation stores a couplet (APC/ATR) orbit at its highest apex. Near the pace, the two apexes of the stride have nearly equal height, and the higher one swaps exactly where the offset passes 1/2. So columns j and j+1 of the bracket are very likely stored at different apexes. Interpolating their rows 1:22 then mixes two charts, and the canonical junction may be at the other apex from column j, so its distance to the couplet polyline is large even when the branch does pass through it.
   - Fix: get the apex phase of column j from `[~, info] = PoincareSectionRegulation(left)`, i.e. `info.apex.phase_to_BL_TD(info.chosen)`. Re-anchor column j+1 at that apex with `PoincareSectionRegulation(right, struct('Rule','target','TargetPhaseBL',phase))`.
     - Then shift its event times to within half a period of column j's, interpolate, and polish (class PC or TR, MaxChange 0.05).
     - Keep that polished orbit as `junction.X_chart`, the chart of column j. Compute `couplet_distance` from X_chart to the couplet polyline.
     - Then re-anchor canonically for `junction.X`, which is used for the PC/TR comparison, as now.
   - If the re-anchored column j+1 still differs from column j by more than 5 times the median column step of the branch (inf-norm, rows 1:13), use fraction 0 (the guess is column j). Record `junction.guess = 'column j'`; otherwise record 'interpolated'.
   - In CheckLanding, couplet distance = the minimum over X_chart (when present) and X.

2. Landing detection (BuildCouplet OffsetEvent).
   - Remove the rule "|o_j| = 1/2 exactly is a landing". WrapPhase maps +1/2 to -1/2, so the sign rule already catches such a column.
   - The real case it breaks: a ray ending at rest at '10_20_0p85_ll0p65' has o = 0.5 at its last column only because one couplet's duty is 2e-11. That would be a false landing.
   - A landing or return also requires min duty > 1e-3 in both bracket columns (from Gait_Identification info.duty, which needs the full 29x1 column). Otherwise the bracket is recorded as a jump.

3. One ray per crossing is not enough.
   - At each pronking crossing there are distinct couplet families, not only images. For example:
     - '10_20_0p85_ll0p7', crossing C0_PKIP1 [28 29]: APCIPE1 and APCIPG1 are both APC, and neither is the 'both' mirror of the other (distance 0.31; they differ in leg swing, extended vs gathered).
     - '10_20_2' [56 57]: ATRIPG1 is not the hind, fore or both image of APCIPE1 (distance > 0.3).
     - Other rays of a crossing are images (hind, fore or both) of the chosen ray within about 3e-3.
   - Fix:
     a) `BuildCouplet(setName, groupIndex, memberName)`: optional third argument, a file name from `groups(groupIndex).members`; default the group's computed ray. Build that ray, with its own class as the computed class and the other class for the image. The computed file keeps the ray's file name; the image is named as now (leading APC<->ATR swapped, '_hind').
     b) Skip test: a ray is contained if its column min(10, N) is within 1e-3 of any stored file in the same S folder, computed or image, or of that file's RenameLegs 'both' mirror. This uses the same WithinPolyline test, on the raw and canonical column. The image's 'both' mirror is the fore image of the computed file, so no separate fore test is needed.
     c) Store `member` (name, class, number) in both records.
     d) In the REPORT BACK, give the run order: for each group k, `BuildCouplet(set, k)`, then `BuildCouplet(set, k, m)` for every member m. Members already covered return 'contained in ...'.
   - CheckCouplets:
     - Coverage is per member ray: each member must lie within 1e-3 (max over its columns, polyline distance, after canonical re-anchoring as now) of some stored file in the same continuum folder, computed or image, or its 'both' mirror. Report the covering file and max/median per member.
     - A group passes coverage when all its members pass.
     - Keep the image-pair check (CheckRename) for every computed file.
     - Drop the assumption that each group has exactly one built pair.

4. CheckCouplets CheckInPlaceColumns, line 529: `Gait_Identification(R(1:22, j))` passes 22 rows; it needs the full column `R(:, j)` (the parameters are rows 23:29).

5. In both BuildCouplet and CheckCouplets, call Gait_Identification and ContactAdmissibility only with full 29-row columns (check every call).

6. BuildSymInPlace: no change unless you find the same 22-row issue there (I did not).

REPORT BACK: the diff summary per file, the updated run order, anything unsure.
