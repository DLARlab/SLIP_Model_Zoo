# Contact execution in v2 and strict v3

Audit revision: 2026-11-06. Historical experiment outcomes below retain
their original scope. Their old G/E spread descriptors and one-flight
publication rules do not supersede the present phase-specific classification
and connected-family coverage contract.

> Cleanup note (2026-10-11): this report preserves its historical scientific scope. Selected final evidence is indexed in [Scientific_Evidence](../Audits_v3/Scientific_Evidence/README.md). Per-probe intermediates and campaign scripts were removed; historical claims do not imply a retained complete rerun workspace. The unchanged original report is also in the evidence bundles.


The current target remains **`v3-autonomous-first-directed-root-compressive-stance`**. The user selected this target after inspecting the prescribed-contact alternative. No compatibility-model dataset was published into P1 or P2.

## What stays the same

Under the explicit `v2-exact` conversion, the continuous equations, body/leg angle convention, spring forces and touchdown/liftoff angular-rate resets agree. The state changes from legacy leg order `[BL FL BR FR]` to native `[BL BR FL FR]`; physical parameters become the native ten-entry vector. This is a coordinate conversion, not a reason to change an angle or force sign.

For leg angle `theta = phi + alpha`, signed hip offset `s`, hip height `h = y + s*sin(phi)` and uncompressed leg length `l0`, both formulations use the event surface

```
g = h - l0*cos(theta) = 0.
```

During swing, `g` is the virtual foot's height. During stance, the fixed-foot leg length is `r = h/cos(theta)` and compression is `c = l0-r`. A negative `g` during stance is ordinary compression for a downward-pointing leg; it must not be confused with swing-foot penetration.

## How execution differs

| Condition | v2 prescribed-event shooting | Strict v3 autonomous contact model |
|---|---|---|
| Event times | The supplied event-time vector determines each integration endpoint and contact interval. The outer solve normally solves the coupled `[X;E]` problem; event times are genuine unknowns there. | The simulator locates event times from the evolving state. Contact times are outputs rather than supplied integration endpoints. |
| Touchdown | Execute at the supplied TD time; the shooting residual requires the foot surface to vanish there. | Enable TD only for a swing leg; execute its first downward crossing, `g=0` with `Dg*F<0`. |
| Liftoff | Execute at the supplied LO time, with its event-surface equality. | Enable LO only for a stance leg; execute its first upward crossing, `g=0` with `Dg*F>0`. |
| Earlier crossings | The prescribed schedule can pass through another surface crossing before the selected event. | An earlier enabled directed crossing changes the contact sequence immediately. |
| Between events | The production residual checks scheduled event surfaces and relative state closure. It does not enforce the complete strict v3 path inequalities. | Accepted states must have nonpenetrating swing feet, compressive stance, valid lengths and hip/torso geometry, mode/guard consistency and downward leg orientation. Current orientation checks apply to swing as well as stance. |
| Period/section | The supplied per-call `E(9)=tAPEX` determines the terminal shooting section; the outer coupled solve may adjust it. The maintained v2 Floquet layer additionally checks downward apex orientation and timetable consistency. | The return is an actual downward apex. The principal BL-marked chart selects the last downward apex before the next BL touchdown and preserves its declared BL occurrence count. |

The strict simulator does **not** clamp negative spring force to zero or silently skip an inconvenient contact. ODE trial stages may temporarily leave the physical domain while locating a root; accepted hybrid states are checked separately.

## Why the copied branches do not replay unchanged

The independent native MATLAB audit checked nine complete scheduled trajectories spanning BG, BE, FG, FE, HG, HE, GG and GE. Every checked trajectory had **compressive sampled stance** and inward radial motion at its scheduled touchdown. Every one also had virtual swing-foot penetration; two had upward-pointing swing legs. Thus the observed failure is not evidence that those copied stance trajectories themselves require tensile springs.

Strict v3 encounters an earlier swing-foot crossing instead. A downward-moving swing foot need not produce a compressing leg after the fixed-foot reset. If `(vh,wh)` is hip velocity, then at touchdown the correctly reset stance leg has

```
rdot_after = wh*cos(theta) - vh*sin(theta)
gdot_after = cos(theta)*rdot_after.
```

The incoming swing `gdot` also depends on its independent angular velocity. It can be negative while `rdot_after` is positive. In all sixteen retained direct native failures, the earlier touchdown was located correctly, its reset gave zero horizontal foot velocity, and the resulting leg immediately extended beyond rest length. That explains the tensile-stance rejection. Reversing the reset sign would break the fixed-foot constraint; accepting the resulting tension would change the target model.

The scheduled and autonomous systems therefore solve different periodic-orbit problems. A lossless format conversion cannot make a path satisfying one contact contract satisfy the other. The current recovery work seeks **different, corrected strict-v3 cycles**, using legacy branches as predictors and symmetry information. An accepted daughter, its continuation, and its attachment to a parent remain separate numerical claims.

Evidence: native contact derivation (historical intermediate removed), [complete source preservation and direct strict failures](Legacy_P1_Seed_Recovery_and_Model_Compatibility_v3.md), and native equation/reset differential replay (historical intermediate removed). The differential replay is an explicitly separate diagnostic, not admission into the strict network.

## Viability, event localization and chart recovery

The radial-rate formula above is a strict local viability test at an exact
zero-compression touchdown. For `cos(theta)>0`, strictly positive
`rdot_after` implies positive stance guard derivative and tensile length for
all sufficiently small positive time; the declared positive-duration stance
cannot follow. A zero radial rate requires higher-order analysis. A small
negative compression in a sampled numerical trace is not by itself proof
of that mechanism: first check the located root, reset side, event batch,
oriented crossing slope and step/tolerance refinement. The model neither
inserts an instantaneous TD-to-LO event nor suppresses an earlier TD to
preserve a legacy schedule.

Guard arming is explicit numerical execution memory in the live detector,
carried locally across reset and section boundaries. On a section strictly
inside every enabled guard's admissible domain by more than ArmingTolerance,
the enabled flags are canonically armed. Near protected surfaces a state-only
return needs additional memory-closure evidence. Live restart contexts contain
handles and must not be serialized as checkpoint state; retain plain
diagnostic flags and immutable configuration identities instead. See the
[theory audit](Periodic_Orbit_and_Bifurcation_Theory_v3.md) and live
[event regression contract](../Tests_v3/README.md).

A one/two-flight change, apex/contact coincidence, velocity fold or a failed
restricted event-order derivative can be a chart boundary. None alone is
a physical endpoint. A connected physical family remains connected through
such changes if neighboring corrected/admitted solutions and chart
transitions establish the path. Retain pointwise flight counts and use
qualified C1/C2 segments under the current naming convention, without
claiming attachment to PIP from the flight count.

## Current labels and historical identity

Report these fields separately: legacy source-family identity, full-cycle
native synchronization label, primitive flight count, phase-specific
posture, physical component ID and attachment evidence. Current native
labels are PK (all four synchronized), B (both bilateral pairs), H (hind
pair only), F (fore pair only) and G (neither); comparisons use modes, raw
body-relative angles and rates over the primitive cycle. Historical H/F
labels from the opposite convention need an explicit crosswalk rather than
silent overwrite. A complete physical-event half-period exclusion is
separate from instantaneous synchronization.

Gathered/extended posture uses the individual body-relative angle signs at
the declared reference flight's maximum height: gathered hind positive and
fore negative; extended the opposite. Retain mixed/uncertain diagnostics and
posture for every flight. Use an interior apex when present, otherwise an
explicitly identified flight-side boundary maximum. The old aggregate of
three flight samples can be mixed for an otherwise valid B cycle and must
not reject physical admission.

Count circular positive-duration all-swing intervals from event modes.
Legacy P1 placement and the old suffix2 timing heuristic do not establish
one-flight membership. Compare legacy row-one velocity with native velocity
at the physically corresponding flight apex, documenting the match; a
grounded BL-marked apex is not an interchangeable observable. Signed mean
speed is the scalar schema displacement divided by period and is reported
separately. The [assumption ledger](Theorem_Assumption_Ledger_v3.md)
records the limits of these numerical claims.
