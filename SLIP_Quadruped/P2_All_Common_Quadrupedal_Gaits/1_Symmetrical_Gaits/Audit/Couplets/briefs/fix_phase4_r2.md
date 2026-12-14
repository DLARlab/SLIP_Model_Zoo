Fix round 2 for the Phase 4 files in P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build (BuildSymInPlace.m, BuildCouplet.m, CheckCouplets.m). Same constraints as before.

A real MATLAB run of `BuildSymInPlace('10_20_1_ll0p8','PCIP')` failed:
  Error using BuildSymInPlace>CheckSections (line 227)
  Branch TRIP_10_20_1_ll0p8.mat column 142 has section status polish-failed.
  Error in BuildSymInPlace (line 81)
The computed PCIP branch itself was fine. Continuation: 146 columns. Its own regulation gave every status canonical or shifted. Stops: "numerical issues" and "corrector left the tracked apex". Column 142 is next to the second end, where the log reports irregular apexes. The hind-renamed image of that column could not be re-anchored. RenameLegs then leaves the renamed column at the source's apex, which is still an exact orbit: renaming legs is an exact symmetry, and residualAfter is checked separately. Everything computed was lost because the error came before saving.

1. Image sections (BuildSymInPlace and BuildCouplet).
   - For the derived image only, accept a column whose RenameLegs poincareStatus is 'polish-failed' when its residualAfter is <= 1e-9. Such a column stays at the computed column's apex, which RenameLegs already does.
   - Record these columns in the image record as `unanchored_columns` (indices), and print their count in the summary.
   - Any other bad status ('no-apex', 'integration-failed', NaN residual) is still an error.
   - The computed branch's own sections stay strict.
2. Save before risky post-processing (BuildSymInPlace and BuildCouplet).
   - Right after the continuation finishes (before regulation, polish and image), save the raw continuation output to `SYM/<set>/_logs/<id>_raw.mat` with variables results, flags and seed info.
   - If a later step throws, the expensive continuation is not lost. Note it in the error message: "raw continuation saved to …".
   - An optional way to rerun only the post-processing from that file is welcome, but not required.
3. CheckCouplets.
   - For image files, section status 'polish-failed' is allowed exactly in the columns listed in `unanchored_columns`, and those columns must still have residual <= 1e-9.
   - CheckRename already compares with RenameLegs of the computed file, which leaves the same columns at the same apex, so no change there.
   - Report the count of unanchored columns per image file.

REPORT BACK: diff summary per file.

Second instance, same cause: `BuildSymInPlace('10_20_2','PCIP')`, 725 columns (stops: numerical issues; torso height < 30% of leg length), failed with "Branch TRIP_10_20_2.mat column 720 has section status polish-failed." near the height-stop end.
