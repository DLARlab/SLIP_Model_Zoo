# E2 diagnostics (2026-12-09 and 10)

These scratch scripts were used to build and test the E2 event code of slice 11a.4 (plan §4, Phase 11a). Run them from
the repository root, with the four code folders and `2_Asymmetrical_Gaits/Event_Maps` on the path. Their `.mat`
outputs went to a temporary folder and are not kept. `logs/` holds the text output of each run, including the
`CheckE2` runs, the path runs and the curve traces.

| Script | What it does | Log |
|---|---|---|
| `e2stored.m` | the Floquet crossings stored for BG2 at the four built sets, with the speed at each | `e2stored.txt`; `e2fields.txt` (the fields of the stored Floquet file) |
| `e2fg2h.m` | the stored FG2_H daughter at the four sets: columns to speed 9, lowest and highest speed, fore split; and the rays switched from BG2 at (1.0, 0.80) | `e2fg2h.txt` |
| `e2proto.m` | the prototype of one E2 evaluation: carry the crossing, switch onto 'sB+ sF-', follow it to speed 9 or until the fore split returns. At (1.0, 0.80) the daughter reaches FG3 at column 239; at (2, 1) it returns at speed 0.34 at column 331 | `e2protoA.txt`, `e2protoB.txt` |
| `e2rec.m` | the fields of the stored crossing record, and a check that a zero-step carry leaves the crossing unchanged | `e2rec.txt` |
| `e2inspect.m` | the ends and evaluations of the downward trace from ll 1, which was lost at (1.806, 0.96) | `e2inspect.txt` |
| `e2closed.m` | follows the daughter at two points where the continuation stopped with 'closed solution component detected', and prints each column's speed, fore split and distance to the earlier columns. At (2.10, 0.80) the branch is 3.6 away from its first column when it stops and has come back near no earlier column; at the fifth point of the first upward trace it turns back near speed 3.13. Neither is a closed loop | `e2closed.txt` |
| `e2path.m` | brackets E2 along J at fixed ll as `RunE2`'s path jobs do, but from any start J and to any end. At ll 0.80, because `RunE2('ll0p80')` stops at its start (2.2, 0.80): from J 2.05 (the same false stop), from 2.0 (FG3 at 2.0 and 1.9875) and from 2.025 (the same false stop). At ll 0.60, two points: FG3 at J 2.5 and 2.4875 | `e2path080s.txt`, `e2path080b.txt`, `e2path080c.txt`, `e2path060s.txt` |

Checks, paths and traces (`RunE2` jobs unless named):
- `checke2.txt`, `checke2_pass.txt`: the eight checks of `CheckE2` after the build; `checke2_r2.txt`: all nine after fix
  round 2; `checke2_r3.txt`: all nine on the final code, after fix round 3 (11 min).
- `e2ll1.txt`, `e2ll0p90.txt`: the first two paths.
- `e2curveup.txt`: the first upward trace from ll 1, on the code before fix round 2. Its step stayed at its minimum, it
  hit one false 'closed component' stop, and it was stopped at k = 31, J 2.137; its progress file is
  `logs/E2_curve_up_run1_progress.csv`. `e2curveup2.txt`: the upward trace kept as `E2_curve_up` (16 points, to J 2.5).
- `e2curvedown.txt`: the downward trace from ll 1, lost at (1.806, 0.96).
- `e2curveup090.txt`: the upward trace from ll 0.9, lost at (1.809, 0.957).
- `e2curvedown090.txt`: the downward trace from ll 0.9, stopped after its seventh point at (1.926, 0.843), at about
  3 h a point; its progress file is `Event_Maps/J_ll/E2_curve_down_ll0p90.csv`.
- `e2path098.txt`, `e2path070.txt`: two of the paths added in fix round 3. `e2path080.txt`: the ll 0.80 path, stopped
  at its start by the false check. `RunE2('ll0p60')` was not run (see `e2path`).
- `e2plot_r3.txt` (after fix round 3) and `e2plot_final.txt`: `RunE2('plot')`. Its warnings name the trace drawn from
  its progress file, the ll 0.80 path (start failed) and the missing ll 0.60 path.
