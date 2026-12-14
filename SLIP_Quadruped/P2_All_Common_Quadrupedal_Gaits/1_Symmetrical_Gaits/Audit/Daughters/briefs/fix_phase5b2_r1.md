--resume --wait

Fix round 1 for slice 5b.2 (files `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build/BuildDaughterBranch.m` and `CheckDaughterBranches.m`; change only these two).

I ran `BuildDaughterBranch('10_20_0p85_ll0p65', 13)`. It built a 275-column branch `S1/PC-W_10_20_0p85_ll0p65.mat` (speed 0.0016 to 1.33, new: 0.088 or more from the stored pace) and its image `S1/TR-W_...`, and ended with end type 'jump'. That end is false:
- StateJump fired at column 275: state-step ratio 177, dE 0.0142, dT_rel 0.0032. At radius 0.05 and this speed, dE per step is about 0.014 everywhere, so the dE > 1e-2 pre-filter passes on every column.
- I continued past the cut: the next column is the walk-to-run change (label PC-W -> PC). There the stored apex wraps from phase 0.4998 to 0.0002 (relative to BL touchdown), and the state step |dX(1:13)| is 3.7 against 0.011 before. The speed-aware signature step is 0.0125, against 0.025 for the steps before and 0.016 to 0.03 after. So the orbit is continuous and only the apex chart changed; MatchApex did not align it.

FIXES:
1. BuildDaughterBranch.m, StateJump: confirm every candidate with the phase-invariant signature before cutting. Keep the dE/dT pre-filter and the state-step ratio > 50 test. Also require that the signature step ||SpeedSignature(R(:,j+1)) - SpeedSignature(R(:,j))|| (identity image, 24 rows) is more than 10 times the median signature step of the same neighbouring steps (up to 3 on each side, as for the state steps). Compute the signatures only for candidate columns and their neighbours, not for the whole branch. Store the signature ratio in the cut struct (field 'signature_ratio'). If the state ratio exceeds 50 but the signature ratio does not exceed 10, do not cut; the later TrackApex in PrepareRecord re-anchors the chart. This affects the follow loop and the raw replay in the same way.
2. BuildDaughterBranch.m, 'follows known branch': do not publish branch files for it. Give the row status "follows" (instead of "built"), with landing_file, landing_image, landing_column, landing_distance filled from the stop record, file and image_file empty. Keep the raw checkpoint (it holds the followed columns), add it to the row's message, and do not add anything to `known`. Remove the 'follows known branch' handling from the file-publishing path. CheckDaughterBranches.m: accept status "follows": load the raw checkpoint named in the message (or rebuild its path as `<set>/_logs/daughters_5b/g<id>_<seed stem>_raw.mat`), and recompute that every raw column and every seed column lies within 1e-3 (best image, speed-aware) of landing_file, and that the start distance of the last raw column is >= 0.05. In the report, "follows" rows show the followed file.
3. BuildDaughterBranch.m, ReadKnown (line 619 to 624): load 'group' only when whos reports it in the file. The Phase 3 and 4 branches have 'build' but no 'group', and every run printed "Variable 'group' not found" once per file.

Keep everything else as it is. Don't commit, push, stash or create branches. You cannot run MATLAB.

REPORT BACK: what you changed, function by function, and anything you were unsure about.
