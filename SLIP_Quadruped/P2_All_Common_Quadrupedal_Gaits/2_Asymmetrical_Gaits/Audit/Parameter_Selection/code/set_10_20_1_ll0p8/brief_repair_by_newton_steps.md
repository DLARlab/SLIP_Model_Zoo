TASK: Make the column repair of the tree build robust. Repo `/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped`, T = `P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Tree_Build`.

PROBLEM
`T/private/RepairColumns.m` re-solves columns with a residual above `cfg.residualTolerance` (1e-9) from starts shifted along the branch. That works for some columns and not for others: stage `BG2_H` of `10_20_1_ll0p8`, traced from the stored FG2_H, stops at column 701 with 2.45e-9. Cause: where a bound passes pitch 0, one singular value of the orbit equations is only 1e-5 to 1e-4. The Levenberg-Marquardt steps in that direction are damped below `TolX`, so the solver stops at a residual of about 1e-9.

CHANGES
1. `T/private/RepairColumns.m`: replace the shifted solves by Newton steps with the position along the branch held fixed. For a column above the tolerance:
   - t = the unit direction along the branch, as now (difference of the neighbours, event times modulo the period);
   - repeat at most `cfg.repairSteps` = 8 times: J = central-difference Jacobian of `Quadrupedal_ZeroFun_v2(X, P, 'skipSolve')` over the 22 unknowns with step 1e-6; d = -[J; t'] \ [f; 0]; X = X + d; stop when the residual is at most 1e-12;
   - keep the column when its residual is at most `cfg.residualTolerance`, `SolutionAccepted_Quadruped_v2` accepts it and it lies within `cfg.repairDistanceLimit` (1e-3) of the original; print the line as now. Otherwise leave the column unchanged.
   Intermediate residuals may rise once before they fall; do not stop on a rise.
2. `T/private/TreeBuildSettings.m`: `cfg.repairSteps` in place of `cfg.repairShifts`; correct the comment.

TESTED (prototype outside the repository)
Residual before -> after, distance moved: FG3 column 574 1.1e-9 -> 4e-13, 4.7e-4; loop columns 350, 354, 360, 362, 363, 364, 614, 615, 756 (3e-10 to 1.3e-9) -> below 1e-12 in 2 or 3 steps, at most 9.1e-5.

CONSTRAINTS
- Only these two files. Columns at or below the tolerance are returned bit for bit, so nothing changes for the stored branches.
- Same style as the folder; `mlint -id` and `git diff --check` clean. MATLAB does not start here; I run everything. No commit, push or branch.

REPORT BACK: what changed, commands and results, deviations, anything you are not sure about.
