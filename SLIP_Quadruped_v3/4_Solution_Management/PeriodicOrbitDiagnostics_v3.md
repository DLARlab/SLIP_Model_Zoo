# Periodic-orbit diagnostics

`PeriodicSolutionSolver_v3` remains the physical admission service. The
functions below audit an admitted result or calculate a restricted linear
diagnostic. They do not provide another periodic solver or acceptance path.
Supply the caller's existing `NumericalRunContext_v3`; these functions never
create or renew a deadline.

| Function | Input and result | Scope |
| --- | --- | --- |
| `PeriodicOrbitFineReplay_v3(orbit,report,ctx,options)` | One `.0005` or `.00025` plain native apex return; returns `[fine,replayed]`. | Requires the actual nine-gate source report. Seals the raw native return before subsequent audits. |
| `PronkCircularSwingAudit_v3(source,options)` | Saved principal-pronk orbit or trajectory source; stationary features across the circular flight containing the section. | Exact ballistic/harmonic formulas are checked separately against the saved prefix and tail. Empirical root isolation and uncertainty; no validated all-roots certificate. |
| `PronkForwardFirstGuard_v3(orbit,circular,ctx)` | The same source and its circular audit. | Compares the first incoming algebraic guard root with the actual enabled native touchdown word. |
| `PKPairSaltationAudit_v3(options)` | Explicit `SourceFile`, optional `ExpectedSHA`, fresh `OutputFile`, `RunContext`. | Native principal-PK scalar/pair reset, guard and rectangular physical-chart factors. No ODE or return map. |
| `PKVariationalSelectionAudit_v3(options)` | Explicit `SaltationFile`, `OutputFolder`, `RunContext`. | Native smooth variational integration along the separately admitted source. Retains all normal4, LR8 and energy7 actions and values. |
| `PKFullPhysicalOperatorAudit_v3(options)` | Explicit `SourceFile`, `SaltationFile`, `VariationalFile`, `RunContext`, optional fresh `OutputFile`. | Reuses three qualified variational profiles to form full section12 and energy11 actions. No crossing predicate is required or inferred. |
| `VerticalPronkLinearMap_v3(h,p,ctx,options)` | Analytic vertical-family definition, native kernel controls and a direct two-by-two linear ODE. | Restricted raw energy-leaf coordinates `(vx, common angle, common angular rate)`. No admitted vertical orbit or child branch is produced. |

## Fine replay and raw custody

For each canonical profile, use a fresh raw MAT path in an existing folder:

```matlab
[fine,replayed] = PeriodicOrbitFineReplay_v3(orbit,report,ctx,struct( ...
    'MaxStep',0.0005, ...
    'RawOutputFile',fullfile(outputFolder,'fine_500_raw.mat'), ...
    'ExpectedPrimitiveFlightCount',1, ...
    'PronkGuardAudit',true));
```

The function writes a pre-call descriptor at `RawOutputFile + ".prepared.mat"`
before evaluating the map. It atomically writes the actual returned trajectory
and event history immediately after the map returns, before energy, viability,
classification or optional audit work. The final facts contain both identities,
configured settings, actual simulator defaults, return limits and owner
snapshots. Returned native multiplicity, policy and event signatures are
retained in the diagnostic replay object, including primitive-two sources.
The replay section is the quadruped's native body apex (`dy=0`); a source on
another section requires an explicitly compatible replay workflow.

An exception after the native return produces `fine.passed=false` and retains
the raw identity. An integration that throws before returning has no fabricated
raw result. Inspect `failure`, `raw_replay_result_returned`, the pre-call
descriptor and the inherited map journal. A raw replay object has no independent
periodic-admission status.

`PronkGuardAudit=true` is restricted to the exact principal-pronk single-flight
chart. Other gaits can use the generic fine replay with this option disabled.
An optional `AdditionalAudit(replayed,ctx)` must return plain facts with a
scalar logical `passed`; opaque objects and callbacks in those returned facts
refuse qualification. The callback's runtime closure is not serialized.

## Native operator intake

Pair and full-operator source files contain `orbit`, `report`, `record`, and
the two actual `fine` receipts. They must describe a separately qualified
principal PK source with complete native BL1 return policy and determined
execution memory. The full operator also requires both distinct canonical
fine profiles and all three qualified native variational profiles.

The default variational analyses use two integration profiles and two local
Jacobian steps. `MaxAnalyses=1` leaves two profiles queued. Without a same-source
nonlinear Richardson comparison, set `RichardsonFile=''`; retain an explicit
odd reference direction when tracking a particular mode. The default diagnostic
does not require a tracked mode and retains every eigenvalue.

The full operator compares all 24 scalar orders at each of two cohorts, hence
576 products. This is a selection superset; it does not assert that every order
combination is physically feasible. A common-return interpretation remains
conditional on the recorded native guard, domain, section, memory and itinerary
persistence hypotheses. Numerical matrix agreement is not a validated C1
neighborhood, exact multiplicity, stability theorem or bifurcation theorem.

## Vertical-pronk restriction

The linear diagnostic supports uniform radial/swing stiffnesses and rest
lengths, zero swing rest angles, centered balanced geometry and finite positive
pitch inertia. With unit body mass/gravity, let `K=sum(k_l)`, common length
`ell`, and swing frequency `sqrt(k_s)/ell`. The declared analytic family requires
`ell < h < K*ell^2/2`, which gives positive minimum hip height during stance.

The source definition is unadmitted. Before using a candidate unit mode for
acquisition, independently qualify the actual all-guard vertical orbit, both
plain fine replays, and the native energy-leaf finite-difference action. At a
cosine-factor root, the restricted map can have zero, positive-unit and
negative-unit modes simultaneously. Keep all of them; a simple isolated
bifurcation theorem does not follow from that factor.
