# Principal PK-to-bounding investigation

This directory contains the executed MATLAB-native campaign and its unresolved
frontiers. Scientific completion requires both localized PK attachment and
connected coverage of the complete protected BG/BE velocity intervals. An
admitted root, a point count, a derivative failure, or an invocation deadline
does not meet that requirement.

The reusable entry point is `RunPKBoundingCampaign_v3`. It has been executed,
checkpointed, and resumed in native MATLAB R2025b. Every physical correction
uses `PeriodicSolutionSolver_v3`; no legacy contact schedule is imposed.
`Campaign_20261106/checkpoint.mat` stores the immutable principal parameters,
source identities, registered targets, action queue, failed frontiers, run
allocations, method identities, and plain shared-deadline/map-count snapshots.
`status.md` is a compact view of that checkpoint. Each invocation archives its
live MATLAB sources; each record says whether that epoch remained unchanged.
Early development experiments without a source archive are retained as such.

`ReportPKBoundingCampaign_v3` harvests closed ledgers into
`Campaign_20261106/Research_Status.md` and the existing GUI's `Viewing` catalog.
It performs no new scientific maps. After the last writer has closed,
`SealPKBoundingResearch_v3` checks every campaign checkpoint for an active
invocation or unfinished map, rechecks both protected hashes and repository
scope, and archives the current MATLAB/document sources under
`Campaign_20261106/Final_Integrity`. Each timestamped seal binds the published
MAT report and the checkpoint/source SHA256 identities. This integrity seal
does not qualify an attachment, endpoint or coverage claim.

Resume uses the same entry point and checkpoint. A fresh invocation receives
an explicitly recorded operational wall limit; it does not inherit an expired
historical grant. Limits are execution interruptions, never accepted physical
endpoints. Interrupted actions remain recoverable. Repeating a failed action
requires an explicit recovery reason and records its successor separately.

The protected legacy sources are read-only:

| Family identity | SHA256 | Full saved flight-apex velocity target |
|---|---|---|
| BG | `ccff690f6a6b468ee623259f68dfe71dc077dcf552e35869324bc39c132b2be0` | [4.1919281028023025, 20.34795418032946] |
| BE | `3ab8e1f47ea788a95faa541bed9bf02ad53b5e4107f5601a19f96f5464b87d0c` | [4.417640283426133, 20.410831878999865] |

`AuditLegacyBounding_v3` reconstructs circular scheduled all-swing intervals.
BG has one flight at columns 1–46 and 424–474, and two at 47–423. BE has one
at 1–51 and 390–443, and two at 52–389. The 330/265 initially nonpenetrating
columns remain predictors rather than accepted native trajectories. Legacy
leg order is BL, FL, BR, FR and is explicitly converted before geometry is
compared with native BL, BR, FL, FR. The exactly shared first column is
gathered with positive body pitch rate. A filename does not classify all its
records or establish a distinct physical component.

The legacy velocity minima/maxima occur at interior columns 25/403 (BG) and
11/372 (BE); final columns do not reach the maxima. Ordered pseudo-arclength
data, velocity folds and every resolved level intersection are therefore
needed for eventual coverage. Twenty evenly spaced apex levels are registered
per family at tolerance 1e-6, with maximum sampled velocity gap equal to one
level spacing. The separate twenty-level mean-speed modal audit is not a
substitute. Neither audit is presently a certificate of a continuous interval.

The current v2 continuation code stops at speed >25 while printing >15,
uses y < .3 times leg rest length, and changes residual acceptance from 1e-9
to 1e-6 at speed 15. The legacy files contain no historical termination
metadata. Those rules are not adopted as scientific endpoints here. The
registered forward predicate uses signed velocity at the declared physical
reference flight maximum; its zero boundary requires localization. Signed
mean drift is recorded separately with `OrbitSpeed_v3`, using the scalar
horizontal component of the full displacement vector.

Native gait labels, per-flight posture, primitive flight count, component
identity, legacy-family correspondence, and attachment evidence remain
separate fields. The requested convention is H for hind-pair-only synchrony
and F for fore-pair-only synchrony; historical H/F names retain their explicit
migration crosswalk. `FlightApexObservable_v3` records the selected physical
flight phase even for PK, where G/E posture is inapplicable. A grounded BL
mark is never silently substituted for a flight apex.

The original B.6505 control has negative signed velocity. Its fore/hind
spatial reflection is an invertible model action at the principal parameters;
native flow/reset/guard covariance controls passed. The reflected BL mark is
not inherited: actual forward apex maps locate a strict target BL mark before
fresh admission. The action is not a leg-permutation quotient in acceptance,
nor evidence of PK ancestry or of a BG/BE pitchfork.

All nine admission gates remain mandatory. The physical gate also audits
touchdown post-reset radial velocity and distinguishes localization failures
from well-localized outward directions. Equality retains its higher-order
qualification. Guard-interior diagnostics provide a sufficient canonical
arming-memory closure condition; near-surface memory equivalence is not
assumed. Acquisition matrices explicitly lack Floquet certification.

The live regressions are retained in `Tests_v3`. The theorem-assumption ledger
is [here](../../Docs_v3/Theorem_Assumption_Ledger_v3.md). The campaign status
and any viewing exports describe numerical evidence, not a computer-assisted
existence proof. No terminal physical obstruction, global nonexistence result,
complete principal BG/BE branch, or PK attachment is currently established.
