# Admissibility audit (2026-12-01)

`Quadrupedal_ZeroFun_v2` only asks that a foot is on the ground at its
touchdown and liftoff events. It does not ask that a stance leg pushes
(leg force k(l - length) >= 0) or that a swinging foot stays above the
ground, so a solved orbit can pull on the ground. This audit integrates
every stored column once (`'skipSolve'`) and records, per column:

| Column | Meaning |
|---|---|
| `meanSpeed` | x displacement over the stride / T |
| `minLegForce` | smallest stance leg force; negative = the leg pulls (tension) |
| `minClearance` | lowest swinging foot; negative = below the ground |
| `minBody`, `minLegLength` | lowest torso height, shortest stance leg |
| `residual` | norm of the residual of the stored solution |

`admissibility_scan.csv` holds every column of the C1 and C2 branches and
of the stored files at the top of `P2_All_Common_Quadrupedal_Gaits`;
`summary.csv` counts columns with `minLegForce < -1e-4` (tensile) and with
`minClearance < -1e-4`. `AdmissibilityScan.m` is the script that wrote
them (run with the repository on the path: `AdmissibilityScan(1)`).

Findings:
* Every stored C1 and C2 column pushes (no tension), except `C2_BG2` column
  1 (-8.9e-4): the low-speed end of `C2_BG2` is where a stance leg's force
  first reaches zero. In `B2_10_20_2_G.mat` (which holds `C2_BG2` as columns
  761-1199) columns 220-761 pull, including the connection to
  `PK_B2_Parent` (columns 522-523) and the orbit of zero mean speed
  (column 372).
* `PIP_Delayed_Analytic_10_20_2` (columns 115-1586), `PK_B2_Parent` (all),
  `BIP_10_20_2` and `BS_10_20_2_BIP_Child` (most) pull on the ground.
* A swinging foot passes below the ground in mid-swing on every C1 branch
  except `C1_PK1` below dx 3.95, and on every C2 branch: the model swings
  the legs at rest length, which assumes they shorten in swing. This is
  reported, not used to reject orbits.

## Swing-leg retraction (added 2026-12-01)

`RetractionScan.m` records, for every column and leg, the leg angle rate
dalpha (relative to the torso) at the last swing sample before touchdown
(`tdRate`; `tdAbs` adds dphi). A leg retracts when it lands swinging back:
dalpha < 0. `retraction_scan.csv` holds every column, `retraction_summary.csv`
counts the columns where some leg lands with dalpha >= 0.

* C1: every column retracts, except `C1_PK1` column 1 (dx -0.007: moving
  backwards, where retraction has the other sign).
* C2: `C2_FN2` columns 510-1273 (dx 1.55-25.0, all four legs); `C2_FG2`
  columns 23-147 (dx 0.45-1.24, the fore legs, rate up to 0.38); `C2_HG2_H`
  columns 1-17 (dx within 0.01 of 0, rate up to 0.09). The other C2 branches
  retract everywhere.
* Gaits in place (PIP, spread PIP) land with dalpha = 0 or with legs
  swinging both ways: retraction has no direction there.
