Fix round 3 (the last one) for the Phase 4 files in P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build: BuildSymInPlace.m, BuildCouplet.m, CheckCouplets.m. Same constraints as before: only these three files; no shared-folder edits; no commits. Please be complete and careful, there is no further round.

I ran every build at sets 10_20_2, 10_20_0p85_ll0p7 and 10_20_1_ll0p8, then CheckCouplets on them. 10_20_2 passes everything. The other two fail for the four reasons below. Item 5 adds a rebuild-from-raw path so I don't have to repeat 30 to 60 minute continuations.

## 1. Zero-speed distance must not depend on the apex chart (BuildSymInPlace ZeroSpeedEnd; CheckCouplets CheckInPlaceColumns)

Evidence:
- TLIP_10_20_1_ll0p8.mat: stored zero_speed_end.distance 4.541 and source_distance 4.531, so CheckCouplets fails.
- The four apexes of an in-place tolt have the same height. PoincareSectionRegulation([X0; P]) lists 5 apex entries, with phase_to_BL_TD [0.4409 0.1909 0.9409 0.6909 0.4409].
- Re-anchored with Rule 'target' at each of those phases, the polyline distances to the branch are 4.541, 0.00121, 4.545, 4.428 and 4.55. The branch passes 1.2e-3 from X0, but in another apex chart.
- PCIP: canonical 6.9e-7 (the other apex gives 3.10).

Correct:
- One helper, used by both files: `distance = ApexInvariantDistance(point29, vertices22)`.
  - Run `[~, info] = PoincareSectionRegulation(point29)`.
  - For every entry k of info.apex.phase_to_BL_TD, re-anchor with `PoincareSectionRegulation(point29, struct('Rule','target','TargetPhaseBL',phase(k)))`, apply EventTimingRegulation to rows 1:22, and take the point-to-polyline distance in rows 1:22.
  - Return the minimum, and also the phase it used. Skip re-anchorings whose status is not canonical or shifted.
  - If none succeed, fall back to the plain distance.
- Use it for zero_speed_end.distance (X0 with P appended) and for source_distance (source end column 1).
  - Store zero_speed_end.apex_phase and zero_speed_end.source_apex_phase.
  - Set distance_metric to 'Euclidean point-to-polyline, rows 1:22, minimum over apex charts'.
- CheckCouplets recomputes the distance with the same helper, and does not trust the stored value. It also recomputes the source-end distance: load the source file named in seed_description.source_file and take its column seed_description.column.
- Pass rule: X0 distance <= max(1e-3, 0.1 * source distance). Reason: X0 is a quadratic extrapolation in speed. For the tolt it lands 1.2e-3 from the branch, while the source column itself is about 0.02 away. Print both distances and the rule.
- Since CheckCouplets cannot call a local function of BuildSymInPlace, duplicate the helper as a local function in each file.

## 2. Keep one apex chart along each stored branch (BuildSymInPlace and BuildCouplet; CheckCouplets and CheckRename)

Evidence, TLIP_10_20_1_ll0p8.mat, columns 93 to 94:
- The rows 1:13 inf-norm step is 0.615. The neighbouring steps are 0.00277, a ratio of 148, while the energy changes by only 6e-4.
- The four apex heights are equal (0.789895). The canonical tie-break switches from the apex at phase 0.2498 to the one at 7.5e-5 when the BL phase wraps.
- Re-anchoring column 94 with Rule 'target' at column 93's phase (0.2498) gives a step of 0.00277.
- The hind image has the same switch, plus many more after column 187.
- A chart switch inside a stored branch breaks plots, polyline distances and coverage.

Correct:
- New local helper `[R, switched] = TrackApex(R, skip)`, run after PoincareSectionRegulation on the computed branch. For the image, run it after RenameLegs, with skip = unanchored_columns.
- Loop j = 2..N, with j not in skip:
  - s = norm(R(1:13,j) - R(1:13,j-1), inf).
  - m = median of the up to 3 previous steps (j-3..j-1, as already tracked). For j = 2, use the next step.
  - If s > 10*m:
    - Take the apex table of column j and re-anchor at every listed phase with Rule 'target'.
    - Pick the candidate with the smallest rows 1:13 step to column j-1.
    - If that step is <= s/10, replace column j with it and add j to `switched`.
  - Continue the loop with the replaced column, so all later columns follow the new chart: each later column will again look like a switch and be re-anchored.
- Apply EventTimingRegulation as now, after tracking. Polish happens after tracking. SymmetricPolish must not re-anchor, so check that it doesn't. If it does, track again after the polish.
- Store `chart_switches` (the column indices re-anchored) in every computed and image record, and print the count in the summary line.
- CheckRename: when the image lists chart switches, compare each image column j with RenameLegs(computed) column j re-anchored at the image column's own start apex. Get that apex the way MatchApex does: `phase_to_BL_TD` of the entry with `is_start`, then Rule 'target'. Then apply the existing slide removal and the 1e-8 tolerance. Use the same comparison for all columns, since it is a no-op when the charts already match.
- CheckCouplets, new per-file check `passChart`:
  - The local step ratio is the rows 1:13 inf-norm step divided by the median of up to 3 neighbouring steps on each side.
  - It must be <= 20 for every column pair.
  - Report the maximum ratio, its column, and the chart_switches count.
  - Include passChart in passFiles.

## 3. Cut a branch at a true state jump (BuildCouplet FollowCouplet, DescribeEnd and the terminal test; CheckCouplets CheckMembers)

Evidence: APCIPE1_10_20_1_ll0p8_dup3.mat. All 54 columns come from the stored ray; the asymmetrical ray itself jumps.
- Between columns 49 and 50 the rows 1:13 step is 2770 times the neighbouring steps.
- The energy goes 0.80001 to 0.9396 and T goes 1.3785 to 1.9640.
- The duties go from [0.995 0.995 0.196 0.196] to [0.0115 0.0115 1 1].
- Columns 50 to 54 belong to another orbit. Their offset of -0.336 is meaningless, because the other couplet has duty 1.
- Effects: the file was saved with all 54 columns and end_type 'grazing', taken from column 54. Coverage of the member APCIPE1_10_20_1_ll0p8_dup4 against it also fails.

Correct:
- New helper `cut = StateJump(R)`. A state jump between j and j+1 needs all three of these:
  - after MatchApex of column j+1 to column j, the rows 1:13 inf-norm step is > 50 times the median of up to 3 steps on each side of j (excluding j itself);
  - abs(E(j+1) - E(j)) > 1e-2 or abs(T(j+1) - T(j))/T(j) > 1e-2;
  - it is the first such j.
  
  Return an empty struct when there is none, else struct with fields column (j), ratio, dE and dT_rel.
- FollowCouplet:
  - Run StateJump on the loaded ray and after every appended piece. On a cut, truncate the results to 1:j before running OffsetEvent.
  - After a cut in the loaded ray, the follow loop continues as usual from the last two kept columns, unless the end is terminal (next bullet).
  - A cut inside a newly appended piece ends the follow.
  - Store `state_jump` (the struct, or empty) in seedInfo and in the record.
- Terminal test, used in FollowCouplet and in DescribeEnd as 'rest': |E - ll| <= 1e-6, or (|E - ll| <= 1e-4 and max duty >= 0.99).
  - Grazing stays min duty <= 1e-3.
  - In DescribeEnd, after rest and grazing, add type 'jump' when state_jump is non-empty, before the stop-flag cases.
  - Column 49 of the example has E - ll = 1.0e-5 and max duty 0.9952, so it must come out as 'rest'.
- CheckCouplets CheckMembers: apply the same StateJump to each member ray (after regulation) and measure coverage only over columns 1:j. Print "cut at state jump column j (dE ..., dT_rel ...)".

## 4. Coverage must allow small overhangs at the ray ends (CheckCouplets CheckMembers)

Evidence: 7 member rays fail with a median distance of 1e-8 to 1e-5 but a max of 1.1e-3 to 6.1e-3. Every failing column is clamped to the stored polyline's first or last vertex:
- APCIPE1_10_20_0p85_ll0p7_dup4 vs the mirror of ..._dup3: only ray column 1, at E 1.151463 against the stored start at E 1.15136. Distance 5.9e-3, closest point segment 1, fraction 0.
- ATRIPG1_10_20_0p85_ll0p7 vs the mirror of ATRIPG1_..._hind: column 1, 1.49e-3.
- ATR1_10_20_1_ll0p8 vs ATR1_..._hind: column 1, 1.51e-3.
- APCIPE1_10_20_1_ll0p8_dup4 vs the mirror of ..._dup3:
  - column 1, 3.3e-3;
  - columns 50 and 51, at E - ll 1e-6 and 0, are 3.3e-3 and 6.1e-3 past the last kept vertex. That vertex is column 49 after the cut from item 3, at E - ll 1e-5.

Rays from the same PK crossing start at slightly different points on the pronking branch, and some reach rest a little further.

Correct:
- For each member column record the distance and whether its closest point is clamped: segment 1 with fraction 0, or the last segment with fraction 1.
- Interior (unclamped) columns: max <= 1e-3.
- Clamped columns must form a contiguous run at the start of the ray and/or at its end (after the state-jump cut), each with distance <= 1e-2.
- A clamped column anywhere else, or one above 1e-2, fails.
- Print the interior max, the overhang max and the overhang column counts at the start and end.
- Keep the rest of the coverage logic: the best single stored polyline or its 'both' mirror.

## 5. Rebuild from the saved raw continuation (BuildSymInPlace and BuildCouplet)

- `BuildSymInPlace(setName, branchId, 'FromRaw')`:
  - Load `<set>/_logs/<branchId>_<set>_raw.mat` (results, flags, seed_info) and skip the seed solve and the continuation.
  - Run the same post-processing: flip by energy, regulation, TrackApex, polish, record, zero-speed end, image, save.
  - Overwrite both outputs and set record.rebuilt_from_raw = true.
- `BuildCouplet(setName, groupIndex, memberName, 'FromRaw')`:
  - Load `<set>/_logs/<memberStem>_raw.mat` and skip the ContainingFile test and the continuation.
  - Apply StateJump to the raw results.
    - On a cut at j: truncate to 1:j, then rerun OffsetEvent on the truncated results. On a landing, right = the raw column event.column+1, which is <= j. Do not continue the branch.
    - Without a cut: use the event, right, jumps and stop flag stored in seed_info.
  - Then run PostProcess, overwrite both outputs, and set rebuilt_from_raw = true.
  - The end description must use the new terminal test and the 'jump' type.
- Without 'FromRaw' the behaviour is unchanged, apart from items 2 and 3.

## Also

- Keep the existing summary line and append "chart switches N" and, for couplets, "state jump at j" when present.
- Update the header comments for the new arguments and fields.

REPORT BACK: a diff summary per file; how TrackApex, StateJump and ApexInvariantDistance are written (inputs, outputs, edge cases: N < 3, all-equal steps with median 0, a failed re-anchoring); and anything you were unsure of. You cannot run MATLAB, so please re-read every changed function for syntax and for size mismatches (row and column vectors).

Second instance for item 3 (the dT test is what catches it): APCIPE1_10_20_0p85_ll0p65.mat, columns 37 to 38. T goes 1.3089 to 2.2621 (dT_rel 0.73), E goes 0.65001 to 0.65013 (dE 1.2e-4), and the duties go from [0.992 0.992 0.318 0.318] to [0.0144 0.0144 0.596 0.596]. The stored offset range reaches 0.5 only because of columns 38 and 39. After the cut, column 37 (E - ll 1e-5, max duty 0.992) must be 'rest'.
