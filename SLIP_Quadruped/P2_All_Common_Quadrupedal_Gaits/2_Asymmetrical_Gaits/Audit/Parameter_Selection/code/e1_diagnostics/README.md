# E1 diagnostics (2026-12-07 and 08)

These scratch scripts were used to test and understand the E1 event code of slices 11a.1 to 11a.3 (plan §4, Phase 11a). Run
them from the repository root, with the four code folders and `2_Asymmetrical_Gaits/Event_Maps` on the path. Their
`.mat` outputs went to a temporary folder and are not kept. `logs/` holds the text output of each run, including the
`CheckE1` run and the path runs.

| Script | What it does | Log |
|---|---|---|
| `e1base.m` | the push boundary of BIP at J 2 (columns 420–421), recorded before `ContactMargins_Quadruped_v2` was split out of `RuleBoundaryRefinement` | `e1base.txt` |
| `e1carry.m` | carries the two junction seeds to J 0.86–0.89 with zero speed and fixed energy (the basis of fix round 1) | `e1carry.txt` |
| `e1lost.m` | the BIP stretch, its Floquet crossings and its rejected columns at J 1.04 and 1.0425, ll 0.80, where the junction tracker loses the crossing | `e1lost.txt` |
| `e1bg2v.m` | BG2 at fixed speed 0.01 and 0.02 along J at ll 0.80 and 0.70: push margin, and distance to BIP (the basis of fix round 2) | `e1bg2v.txt` |
| `e1ll1.m` | the BG2 family through the speed-0.01 orbit at J 1.5925, ll 1: a small closed loop between two points of BIP | `e1ll1.txt` |
| `e1speeds.m` | BG2 at fixed speeds 0.03, 0.1, 0.3 and 1.0 carried down from J 2 at ll 1 | `e1speeds.txt` |
| `e1ll1b.m` | the fixed-speed BG2 carried from (J 1.0, ll 0.80) to ll 1, then up in J at ll 1. Its final print line has a bug, so the log ends in an error, but every evaluation before that line is printed | `e1ll1b.txt` |
| `e1piece.m` | continues BG2 upward in speed from the speed-0.01 orbit, to tell the main BG2 from a bubble back to BIP | `e1piece.txt` |

Slice 11a.2 (the curve):

| Script | What it does | Log |
|---|---|---|
| `e1vshift.m` | the E1 crossing in J at ll 0.70 and 0.80 at BG2 speeds 0.01, 0.005 and 0.0025, each from the 11a.1 orbit | `e1vshift.txt` |
| `e1vshift2.m` | the same at ll 0.70, chained in speed down to 0.0003125: each halving shrinks the shift by about 1.5 | `e1vshift2.txt` |
| `e1sheet.m` | carries the speed-0.01 orbit from ll 0.70 to (J 1.034, ll 0.80) in small steps and compares it with the 11a.1 orbit there: two orbits, g of opposite signs | `e1sheet.txt` |
| `e1sheet2.m` | lowers both orbits' speed to 0.000625 at (1.034, 0.80): they stay apart (energies 0.81491 and 0.81554); a third route gives the same low-speed orbit as the first to 1e-12 | `e1sheet2.txt` |
| `e1sheet3.m` | the E1 crossing in J at ll 0.80 on both orbits, speeds 0.01 to 0.0003125: from speed 0.005 down they agree within 1e-4 | `e1sheet3.txt` |
| `e1ll1v.m` | at ll 1, the crossing chained up in speed from the low-speed curve's last point, then the speed-0.01 orbit marched up in J | `e1ll1v.txt` |

Slice 11a.3 (E1 on the tree's BG2):

| Script | What it does | Log |
|---|---|---|
| `e1branch.m` | continues the BG2 families through the low-speed orbits at fixed parameters. At ll 0.80, the 11a.1 orbit lies on a small bubble between two BIP points, and the orbit carried from ll 0.70 lies on a winding, mostly pulling family. At ll 1, the 11a.1 branch reaches speed 1.58 without pulling (junction energy 1.0195, g +1.1e-3), and the 11a.2 curve's branch folds at speed 0.53 and mostly pulls (junction 1.0176) | `e1branch_ll0p80.txt`, `e1branch_ll1.txt` |
| `e1main.m` | defines the tree's BG2 by its orbit at speed 0.5, carried from a built set, and follows it down at fixed parameters (radius 0.01, 500 columns). At ll 0.80 it reaches BIP pushing at J 1.0 and turns back at speed 0.08–0.15 for J 1.034–1.10. At ll 1 it reaches BIP pushing at J 1.10–1.20 and turns back at J 1.24 and 1.30 | `e1main_ll0p80.txt`, `e1main_ll1.txt` |
| `e1main2.m` | the same from speed 0.3 at radius 0.02, stopped at the first speed-0 crossing or fold. It matches `e1main` at (1.0, 0.80) and (1.034, 0.80) and brackets the change at ll 0.70 (0.95–1.00) and ll 0.80 (1.020–1.025: a leg pulls near speed 0.07 before the branch turns back, at 1.030–1.034). Its stop flag never fired (an anonymous function captures the flag's value), so each run went on to 400 columns; the recorded columns stop at the right place | `e1main2_ll0p70.txt`, `e1main2_ll0p80.txt` |
| `e1speed.m` | times 30 continuation columns from speed 0.3 at (1.0, 0.80): 0.85–0.91 s per column at radius 0.01, 0.02 and 0.03, with or without a control callback | `e1speed.txt` |
| `e1fold.m` | (a) the descent at (J 0.969375, ll 0.70), which turned back at speed 0.040 while J 0.97 reaches BIP: a leg pulls from speed 0.077 on, then the branch turns back, so g is negative either way and the event does not move. (b) routes for carrying the speed-0.4 anchor from (1.0, 0.80) to (1.10, 1.0) (the basis of fix round 1) | `e1fold.txt` |
| `e1fail.m` | why evaluations failed at ll 1 for J ≥ 1.195: the carry is fine, but the descent's second seed at 1.04 × 0.4 does not solve in one step (residual 3e-3) | `e1fail.txt` |
| `e1seed.m` | at (1.20, 1.0), which seed ratios solve (all of 1.02–0.96, not 1.04), a chain of 0.002 speed steps up to 0.422, and the descent seeded below the anchor, which reaches BIP pushing (the basis of fix round 2) | `e1seed.txt` |

Path runs:
- `e1_ll0p70.txt` and `e1_ll0p80.txt`: the junction tracker (Floquet method).
- `e1v_*.txt`: the fixed-speed method.
- `checke1c.txt`: the eight checks of `CheckE1` and `RunE1('built')`.
- 11a.2: `checke1e.txt` and `checke1f.txt` (eleven checks after fix rounds 1 and 2); `e1curve_up_aborted.txt` (the first
  upward trace at speed 0.01, stopped when it mixed orbits near ll 0.80); `e1curve_down.txt` (the downward trace at
  speed 0.01, kept as `E1_curve_down_v0p01`); `e1curve_up2.txt`, `e1curve_down2.txt` (the traces at speed 0.000625,
  with the seed chain); `e1curve_check.txt` (`RunE1('curve_check')` and `RunE1('plot')`).
- 11a.3: `e1main_path_ll0p80.txt`; `e1main_path_ll0p70.txt` (the ll 0.70 path, then the first ll 1 path, which could
  not carry the anchor past ll 0.99); `checke1g.txt` (fourteen checks); `checke1h.txt` (fifteen checks after fix
  round 1, then the ll 1 path with the failed evaluations of `e1fail`); `e1main_curve_up.txt` (the first upward trace,
  stopped to rerun on the fixed code); `e1main_curve_up2.txt` (the upward trace); `checke1i.txt` (all sixteen checks
  after fix round 2, the ll 1 path and the downward trace).
