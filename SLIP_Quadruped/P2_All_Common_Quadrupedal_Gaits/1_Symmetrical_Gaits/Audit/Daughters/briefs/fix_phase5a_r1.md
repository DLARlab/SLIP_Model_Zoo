--resume --wait

Fix round 1 for Phase 5a. I ran `BuildSymDaughters('10_20_2', "S0/APCIPE1_10_20_2.mat")` and `CheckSymDaughters("10_20_2")`: both ran without errors and the report is as intended, apart from two points in `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build/CheckSymDaughters.m`. Change only that file; the full builds are running now, so do not touch BuildSymDaughters.m or BuildCouplet.m.

1. CheckCrossings (around line 175): the 'check by hand' flag uses `kernel_dimension >= 2`, but `kernel_dimension` counts the kernel of M - I including the parent's own tangent. The crossing I ran had kernel_dimension 2 and switch_status '1 branch(es) found (critical space dimension 1)' (format from BranchSwitching_Quadruped_v2.m line 234: sprintf('%d branch(es) found (critical space dimension %d)', numel(rays), c)). So every ordinary crossing gets flagged. Correct: take the critical-space dimension c from switch_status with a regexp on 'critical space dimension (\d+)'; if that is absent, use kernel_dimension - 1 (NaN stays NaN). Flag 'check by hand' when c >= 2, with the text 'critical space dimension <c>'. Add c to the crossing's report line (keep kernel dimension too).
2. A crossing that switched but sent no ray (n_rays == 0, status '0 branch(es) found ...') passes silently. Keep it passing, but add it to 'check by hand' as '<parent> | crossing <k> columns <cols> | no ray found'.

No other changes. Report back the diff in words.
