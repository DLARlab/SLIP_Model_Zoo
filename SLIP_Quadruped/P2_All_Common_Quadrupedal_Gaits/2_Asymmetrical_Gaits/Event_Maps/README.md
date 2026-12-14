# Event maps (plan, Phase 11a)

This folder maps where a feature of the bifurcation tree switches on or off in a plane of two parameters. Each
feature has an event. The event's test function g changes sign where the feature switches. The first plane is
(J, ll) at kl 10, ks 20; it contains the four built sets. Two events are mapped so far: E1 (slices 11a.1–3) and E2
(slice 11a.4).

![E1 and E2 in the (J, ll) plane](J_ll/Event_map.png)

## E1: the tree's BG2 comes down to bounding in place with every leg pushing

The push margin (`ContactMargins_Quadruped_v2`) of an orbit is the smallest over legs of three terms:
- the compression rate at touchdown;
- the extension rate at liftoff;
- the force over kl·ll at stance phases 0.02–0.98.

It is positive while every leg pushes. On the pushing side it has a flat floor (the force at phase 0.02), and past a
pull it drops steeply, so only the sign of g is used: every event is located by bracketing and bisection, never by
Newton.

### Which BG2 (slice 11a.3)

Near BIP's push boundary there are several BG2-type pieces: small bubbles between two BIP points, winding families
that mostly pull, and the tree's own BG2 (`e1branch` in the diagnostics). The low-speed orbits that slice 11a.2
followed belong to the side pieces, not to the tree's BG2. So E1 is measured on the tree's own branch:

1. *Anchor.* The BG2 orbit of a built tree at mean speed 0.4, the first column at that speed walking from the BIP
   junction (`E1MainStartState`).
2. *Carry.* The anchor is carried at fixed speed 0.4 in a straight line to the new (J, ll), in steps of 0.01 that halve
   on failure and double after two successes (`E1MainCarry`). A path near ll 1 goes through the waypoint (1.0, 1.0).
3. *Descent.* At fixed parameters, BG2 is continued from the anchor toward speed 0 (`DescendToRest_Quadruped_v2`,
   radius 0.02, at most 400 columns). The second seed is the orbit at 1.04, 1.02, 1.01, 0.99 or 0.98 times the
   anchor's speed, the first of these that solves. The descent either reaches speed 0, so BG2 joins BIP, or turns
   back at a speed above 0.
4. *Value* (`E1MainEvaluate`). If BG2 joins BIP, g is the smallest push margin along the descent, the junction
   included. If it turns back, g is minus the fold speed.

g > 0 means the tree's BG2 comes down to BIP with every leg pushing all the way. At the built set (1.0, 0.80) the
descent ends on BIP at energy 0.815520; the built tree's own junction is at 0.815522.

### Results (`J_ll/E1_main_*`)

E1 on the tree's BG2 (J), with the curve of slice 11a.2 for comparison:

| ll | E1 on the tree's BG2 | Just past E1 | 11a.2, low-speed orbits, extrapolated to speed 0 |
|---|---|---|---|
| 0.60 | 0.9431 | a leg pulls | 1.0292 |
| 0.668 | 0.9586 | a leg pulls | |
| 0.70 | 0.9691 (path, bracket 0.96875–0.969375); the curve gives 0.9715 at 0.7055 | a leg pulls | 1.0488 |
| 0.757 | 0.9946 | a leg pulls | |
| 0.80 | 1.0209 (path and curve, bracket 1.020625–1.02125) | a leg pulls | about 1.08 (1.0727 at speed 0.000625) |
| 0.83 | 1.0425 | a leg pulls | 1.0885 at ll 0.82 |
| 0.859 | 1.0665 | a leg pulls | |
| 0.883 | 1.0899 | a leg pulls | |
| 0.911 | 1.1192 | a leg pulls | |
| 0.937 | 1.1494 | turns back | |
| 0.962 | 1.1803 | turns back | 1.1571 at ll 0.96 |
| 0.985 | 1.2134 | turns back | |
| 1.0 | 1.2366 (path and curve, bracket 1.23625–1.236875) | turns back | about 1.19 |

* *Two ways to fail.*
  * Up to ll 0.91, a leg starts to pull on the way down, at speed 0.05–0.08, while the junction with BIP still pushes
    (junction margin +6e-4 to +1.3e-3).
  * From ll 0.94 up, the branch turns back before it reaches BIP, still pushing. At ll 1 the fold speed is 0.010,
    0.017 and 0.030 at 0.0003, 0.0009 and 0.0034 in J past E1, about the square root of the distance. So the fold appears
    at speed 0, at BIP itself, and moves up in speed as J grows.
* *The curve* runs from (0.9431, 0.60) to (1.2366, 1.0), smooth, with dJ/dll rising from 0.2 to 1.5. It was traced at
  5 evaluations per point, 70–150 s each.
* *Independent checks.* The three path brackets (ll 0.70, 0.80, 1.0) lie on the traced curve: at ll 0.80 and 1.0 the
  bracket is the curve's end point, and at ll 0.70 it is within 0.001 in J of the curve, interpolated between its
  points at ll 0.668 and 0.706.
* *Route dependence near E1.* At (0.969375, 0.70), just past E1, the descent pulls from speed 0.077 and then turns
  back at speed 0.040, while at J 0.97 it reaches BIP pulling. Both values are negative, so the event does not move.
* *Comparison with 11a.2.* The two curves cross near ll 0.92–0.93. Below that, E1 on the tree's BG2 lies 0.05–0.09 in J
  to the left of the low-speed curve; at ll 1 it lies 0.05 to the right.
* *The built sets.* (0.85, 0.65) and (0.85, 0.70) lie 0.10 and 0.12 in J inside E1; (1.0, 0.80) lies only 0.021
  inside; (2.0, 1.0) lies 0.76 outside.

### E1 on the low-speed orbits (slice 11a.2, superseded as the tree's E1)

11a.2 measured E1 on BG2 at a small fixed mean speed v (`E1Evaluate`) and extrapolated it to v = 0. The junction
cannot be followed by Floquet analysis up to the event: near it, the junction enters the BIP columns that the Floquet
analysis rejects around BIP's push boundary (`E1JunctionState`, `E1JunctionEvaluate` are kept as a cross-check
away from the event).
- *The crossing moves with v.* At ll 0.70 it is at J 1.0168, 1.0280, 1.0353, 1.0400, 1.0431 and 1.0452 for
  v = 0.01, 0.005, 0.0025, 0.00125, 0.000625 and 0.0003125: J0 − c·v^p with p ≈ 0.6.
- *At speed 0.01 there is more than one BG2 orbit*, with g of both signs; which one a continuation reaches depends on
  its route. From v = 0.005 down, two routes give the same crossing within 1e-4 in J.

The curve was traced at v = 0.000625 (`cfg.traceSpeed`) from a seed at ll 0.70 (`cfg.seedSpeeds`), and every fifth
point extrapolated to v = 0 by a power-law fit (`E1_curve_speed_fit.csv`, p = 0.54–0.65, residuals below 1e-4). It
is smooth from ll 0.60 to 0.98 and meets the 11a.1 paths, lowered to the same speed, within 1.4e-4. At ll 1 two
BG2-type orbits lie close together even at low speed. 11a.3 found why: these low-speed orbits lie on side pieces, so
this curve is where those pieces stop joining BIP pushing, not where the tree's BG2 does.

## E2: FG3 branches from the tree's BG2 (slice 11a.4)

At every built set, BG2 has a +1 Floquet crossing of its fore legs, the tree's BG2 → FG2_H edge
(`J_ll/E2_start_sets.csv`: speed 3.96, 4.05, 3.79 and 2.97 at (0.85, 0.65), (0.85, 0.70), (1.0, 0.80) and (2, 1)).
The daughter that leaves it with the fore legs split either climbs to high speed, which is FG3, or its fore split
comes back to zero and it returns to a bound. At the three new sets it climbs; at (2, 1) it returns at speed 0.34
(plan, §1.7m).

g at a new (J, ll) (`E2Evaluate`):

1. *Anchor.* The stored crossing at (2, 1) (`E2StartState('10_20_2')`): the critical orbit, the parent's bracket and
   its branch.
2. *Carry.* The crossing is carried in a straight line to the new (J, ll) (`E2Carry`, with
   `TrackCrossing_Quadruped_v2`), in steps of 0.05 that halve on failure, down to 0.00625, and grow again after two
   successes.
3. *Follow.* At fixed parameters, the daughter ray 'sB+ sF-' is switched onto and continued
   (`FollowDaughter_Quadruped_v2`, radius 0.05, pieces of 40 steps, at most 1500 columns) until its mean speed passes
   9 or its fore split (`ForeSplit`, the phase between the two fore legs' mid-stance) returns to zero.
4. *Value.* g = +1 if the daughter passes speed 9 (FG3). g = −1 if its fore split returns, below speed 2 (FG2) or
   above (other). A failed carry or switch, a continuation that stops for another reason, or the column limit gives
   no value; the tracer counts it as a failed evaluation.

Only the sign of g is used. An evaluation takes 4–70 min: a daughter that falls to low speed before it climbs needs
850–1060 columns, one that climbs at once about 210.

### Results (`J_ll/E2_*`)

*Paths* toward lower J at fixed ll (`RunE2('<name>')`, the names of `cfg.e2Paths`), in steps of 0.025, bisected to
0.0016. The shapes of the daughter on each side are those of the table under *Two mechanisms* below.

| ll | Start J | FG3 up to J | Returns from J | Shapes (FG3 side, other side) |
|---|---|---|---|---|
| 1.0 | 2.0 | 1.90625 | 1.9078125 | A, C |
| 0.98 | 2.0 | 1.8453125 | 1.846875 | A, C |
| 0.9 | 2.0 | 1.853125 | 1.8546875 | B, D |
| 0.80 | 2.2 | at least 2.0 | – | B; the path stops at its start (a false stop, below). Scratch paths (`e2path`, below): FG3 at J 2.0 and 1.9875, false stops at 2.025 and 2.05 |
| 0.70 | 2.4 | 2.396875 | 2.3984375 | B, D |
| 0.60 | 2.5 | at least 2.5 | – | B (falls to 0.57); two points only, J 2.5 and 2.4875 (`e2path`, below), so E2 lies past the map's edge and `RunE2('ll0p60')` was not run |

The brackets at ll 1 and 0.9 lie inside the screening solver's brackets (J 1.90–1.95 and 1.8–2.0; plan, §1.7).

*The curve* is traced up and down in ll from the brackets at ll 1 and 0.9 (`TraceEventCurve_Quadruped_v2`: step 0.04,
between 0.005 and 0.08; the corrector searches along the normal in steps of 0.02 up to 0.12 and bisects to 0.005).
The step also grows when the predictor lands within the accepted bracket (`GrowWithBracket`). Without that the step
stayed at its minimum, because the bisection tolerance is larger than a tenth of the minimum step. The map draws each
trace as its own line.

| Trace | Points | End |
|---|---|---|
| up from ll 1 (`E2_curve_up`) | 16 | the map's edge at (2.5, 1.174) |
| down from ll 1 (`E2_curve_down`) | 2 | lost at (1.806, 0.96), the corner below |
| up from ll 0.9 (`E2_curve_up_ll0p90`) | 3 | lost at (1.809, 0.957), the same corner |
| down from ll 0.9 (`E2_curve_down_ll0p90`) | 7 | stopped at (1.926, 0.843) |

- Up from ll 1, E2 rises to the right, by about 3.4 in J per unit of ll. Along all of it the FG3 side is shape A
  (lowest speed 2.88 at ll 1, 2.74 at the edge) and the other side shape C (highest speed 3.19 at ll 1, 2.88 at the
  edge; it returns at 0.29–0.33).
- Down from ll 0.9, E2 moves to higher J as ll falls (B on the FG3 side, D on the other). The step stayed between 0.01
  and 0.015: the bracket ends move by up to 0.0025 from point to point, so the tracer's error estimate stays near
  0.005 whatever the step. At about 3 h a point the trace was stopped after its seventh point. It has no `.mat` and
  `_ends` table; the map draws it from its progress file `E2_curve_down_ll0p90.csv`. Below ll 0.84 the paths at ll
  0.80, 0.70 and 0.60 stand in for it.
- The trace down from ll 1 ran before the `_ends` tables had the speed columns; its table has none.

*Two mechanisms.* The daughter's speed on its way (`minSpeed`, `maxSpeed` in the `_ends` tables) has four shapes
near E2:

| Shape | The daughter | Outcome | Seen at |
|---|---|---|---|
| A | dips from the crossing speed (2.84–3.03) to 2.74–2.90, then climbs | FG3 | ll 0.98–1.17 |
| B | falls to 0.44–0.57, then climbs | FG3 | ll 0.60–0.957 |
| C | first rises, to 2.88–3.26, then falls and returns at 0.29–0.34 | returns | ll 0.957–1.17, near E2 |
| D | falls from the crossing speed and returns at 0.34–0.39 | returns | ll 0.70, 0.90 and 0.94; at ll 0.98 and 1, for J from 1.925 and 1.975 on |

So the daughter's fate is decided twice. Near the crossing speed it climbs (A) or turns down (C, D); if it turns down,
near speed 0.5 it climbs after all (B) or returns. It returns only if both go down. Each of the two decisions has its
own boundary in the plane, and E2 is the edge of the region where both go down: from ll 0.96 up it is the first
boundary (A | C), at ll 0.70 and 0.90–0.957 the second (B | D, then B | C). This is read from the shapes; the parts
of the two boundaries that run on inside the FG3 region are not traced.

*The corner.* The two boundaries cross near (J 1.806, ll 0.96), where E2 turns from running toward lower J as ll grows
to running toward higher J. The tracer cannot follow the turn:

- the trace down from the ll 1 bracket found E2 at ll 0.96 (J 1.8045–1.8070) and then lost it;
- the trace up from the ll 0.9 bracket reached (1.809, 0.957). At its next three steps (0.03, 0.015 and 0.0075 along
  the tangent), every probe along the normal, up to 0.12, gave FG3, and the step fell below its minimum.

Both lost ends are marked on the map. Between ll 0.96 and 1.0 the curve is drawn as a straight segment; the path at
ll 0.98 puts E2 at J 1.846 (A | C), 0.010 lower in J than that segment, so the first boundary runs on down to the
corner.

*Points away from the curve* (`J_ll/E2_points.csv`, each carried from the nearest built set):

- (0.80, 0.65) and (0.80, 0.70), at the E1 end of the plane: FG3 (crossing speed 4.13 and 4.27).
- (0.80, 0.80), from (1.0, 0.80): the carry fails at J 0.8375, where no +1 crossing matches the direction and
  orientation of the carried one. Not explained.
- (2.10, 0.80), carried from (2, 1) through (2.1, 1.0): no value (a false stop).

*False stops.* The continuation's revisit check ('closed solution component detected') stops the daughter at every
point tried at ll 0.80 from J 2.025 up: 2.025, 2.05, 2.10 and 2.20, each about 135 columns in, while the daughter
falls from the crossing speed (2.84–2.90) through 2.45–2.55. At J 2.0 and 1.9875 it falls on to 0.52 and climbs to
FG3. The check also stopped one point of the first trace up from ll 1. A diagnostic continuation of two of these
daughters (`e2closed`) found no closed loop: at (2.10, 0.80) the branch is 3.6 away from its first column when it
stops and has come near no earlier column; at the other it turns back near speed 3.13. The check stops at once when
it matches the first column (`NumericalContinuation1D_Quadruped_v2`, `revisit_persistence` 2, fixed in the code), and
`FollowDaughter_Quadruped_v2` cannot turn it off. A false stop is a failed evaluation: the tracer retries from the
second-nearest solved point, but a path ends at its start. So at ll 0.80 E2 is known only to lie above J 2.0, and
between ll 0.843 and 0.70 the map has no point.

The scratch paths at ll 0.80 and 0.60 are `e2path` in `Audit/Parameter_Selection/code/e2_diagnostics`: a `RunE2`
path with another start J and end. The diagnostics of this slice (`e2proto`, `e2closed`, `e2path` and others) and
their logs are there too.

## Files

| File | What it does |
|---|---|
| `EventMapSettings.m` | folders, tracking, bracketing and tracing options, the speeds, the four sets and paths; `cfg.main` (anchor speed, carry steps, descent options), `cfg.mainPaths`, `cfg.mainCurve` |
| `E1MainStartState.m`, `E1MainCarry.m`, `E1MainEvaluate.m` | 11a.3: E1 on the tree's BG2: anchor from a built tree, adaptive carry, value at new parameters |
| `E1StartState.m`, `E1Evaluate.m` | 11a.1–2: E1 on BG2 at fixed low speed |
| `E1JunctionState.m`, `E1JunctionEvaluate.m` | the same on the BIP → BG2 junction (Floquet), as a cross-check |
| `FitSpeedPower.m` | least-squares fit of offset = a + c·v^p over a grid of p |
| `RunE1.m` | 11a.1: `'built'`, `'ll0p65'` (and the other paths), `'summary'`; 11a.2: `'curve_up'`, `'curve_down'`, `'curve_check'`; 11a.3: `'main_ll0p70'`, `'main_ll0p80'`, `'main_ll1'`, `'main_curve_up'`, `'main_curve_down'`; `'plot'` |
| `E2StartState.m`, `E2Carry.m`, `E2Evaluate.m`, `ForeSplit.m` | 11a.4: E2: the stored crossing, its adaptive carry, the daughter's outcome at new parameters, the fore legs' phase split |
| `RunE2.m` | 11a.4: `'start'`, the paths `'ll1'`, `'ll0p90'`, `'ll0p98'`, `'ll0p80'`, `'ll0p70'`, `'ll0p60'` (the names in `cfg.e2Paths`), `'points'`, `'curve_up'`, `'curve_down'` (from the ll 1 bracket), `'curve_up_ll0p90'`, `'curve_down_ll0p90'`, `'plot'` |
| `PlotEventMap.m` | the map `J_ll/Event_map.png` and `.pdf`, E1 and E2 (`RunE1('plot')` and `RunE2('plot')` both draw it); a trace stopped before it saved its `.mat` is drawn from its progress `.csv` |
| `CheckE1.m` | sixteen checks: the push measure, the four sets, both trackers, the curve tracer on a known curve, the power-law fit, and (12–16) the tree's BG2 at (1.0, 0.80), J 1.025 and 1.034, the carry to ll 1, and (1.20, 1.0) |
| `J_ll/` | 11a.3: `E1_main_path_ll0p70/ll0p80/ll1` (`.mat`, `.csv`, `_ends.csv` with outcome, junction energy and margin, fold speed, lowest margin and its speed), `E1_main_curve_up/down` (the same per bracket end). 11a.1–2: `E1_built_sets.csv`, `E1_path_*`, `E1_events.csv`, `E1_junction_path_*`, `E1_seed_ll0p70_v0p000625.mat`, `E1_curve_up/down.*`, `E1_curve_path_events.csv`, `E1_curve_speed*.csv`, `E1_curve_down_v0p01.*`, `E1_curve_up_aborted.csv` (not a result). 11a.4: `E2_start_sets.csv`, `E2_path_<name>` for five of the six paths (`ll0p80` holds only its stopped start; `ll0p60` was not run), `E2_points`, `E2_curve_up/down` (from ll 1) and `E2_curve_up/down_ll0p90` (`.mat`, `.csv`, `_ends.csv` with each bracket end's outcome, crossing and end speed, lowest and highest speed, columns and flag; `E2_curve_down_ll0p90` has only its progress `.csv`). The map `Event_map.png/.pdf`; `E1_map.png/.pdf` is the E1-only map of 11a.3 |
| `CheckE2.m` | nine checks: the crossings at the four sets, a zero-step carry, FG3 at (1.0, 0.80), FG2 at (2, 1), the carry to (1.9, 1.0), only J and ll may change, and (7–9) the tracer on synthetic curves: a circle closes, `CloseLoops` off, the step grows within the bracket |

The general functions are in `3_Numerical_Search/3_Event_Maps`:
- `TrackCrossing_Quadruped_v2`: follows a +1 crossing to new parameters.
- `TrackFixedSpeed_Quadruped_v2`: follows an orbit at fixed mean speed to new parameters.
- `FollowDaughter_Quadruped_v2`: switches at a +1 crossing onto one daughter ray and continues it at fixed
  parameters until it passes a speed, its measure returns to zero, it stops, or it reaches a column limit.
- `DescendToRest_Quadruped_v2`: continues an orbit at fixed parameters toward speed 0 and reports whether it joins
  BIP or turns back, with the push margin along the way.
- `BracketEvent_Quadruped_v2`: marches along a path and bisects the first sign change.
- `TraceEventCurve_Quadruped_v2`: follows a sign change in a plane of two parameters (tangent predictor, bracketing
  corrector along the normal, warm start from the nearest solved point, stops at the bounds or when the step falls
  below its minimum; `GrowWithBracket` also grows the step when the predictor lands within the accepted bracket).

Run from the repository root with the four code folders and this folder on the path, at most two MATLAB processes at
a time (each `-singleCompThread`):

```matlab
addpath('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps');
CheckE1;                                          % about 20 min
RunE1('main_ll0p80');                             % about 12 min; the curves start from its bracket
RunE1('main_curve_up'); RunE1('main_curve_down'); % one process each, about 75 min each
RunE1('main_ll0p70'); RunE1('main_ll1');          % independent checks, about 20 min each
CheckE2;                                          % nine checks, about 11 min
RunE2('ll1'); RunE2('ll0p90');                    % E2 paths, 1–3 h each; the curves start from their brackets
RunE2('ll0p98'); RunE2('ll0p70');                 % the other paths, 3–5 h each
RunE2('ll0p80'); RunE2('ll0p60');                 % ll0p80 stops at its start (false stop); ll0p60 starts in FG3
RunE2('points');                                  % four points away from the curve
RunE2('curve_up'); RunE2('curve_down');           % one process each, many hours (4–60 min per evaluation)
RunE2('curve_up_ll0p90'); RunE2('curve_down_ll0p90');
RunE2('plot');                                    % the map with E1 and E2
```

The diagnostics behind these findings are in `Audit/Parameter_Selection/code/e1_diagnostics` and `e2_diagnostics`.
