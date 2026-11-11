# One admitted PK energy trial and paired directional acquisition

The experiment tested the unverified extrapolated energy 18.27086. It did
not assume that this value is critical. The unchanged admitted matched
+0.0125 PK was supplied to the existing coupled pronk periodic solver with
the new energy as an equation inside that solve.

The sealed [candidate](../../Research_v3/PKBounding/Campaign_20261106/Normal_Candidate_E1827086_20261106/candidate_admission_001.mat)
passed all nine service gates, independent replay, and both plain fine
replays at MaxStep .0005/.00025. Actual energy is 18.2708600000002, period
2.67762576755621, section vx 5.80943510322861, and full closure infinity
norm 1.128e-13. The complete principal physical vector is unchanged.

The [directional receipt](../../Research_v3/PKBounding/Campaign_20261106/Normal_Candidate_E1827086_20261106/normal_sector_001.mat)
retains all raw full13 DP/DR directions, projected4 matrices, return event
histories, feasibility checks, side/step/profile comparisons and all four
candidate eigenvalues. Steps are 4e-6, 2e-6 and 1e-6. The two actual profiles
use MaxStep .001/.0005 with RelTol 1e-12/1e-13 and AbsTol 1e-14/1e-15.
Every one of the 48 signed directional returns is finite, passes necessary
post-reset viability, and preserves the bilateral cohorts. Both actual
fore-pair-first and hind-pair-first cones occur for TD and LO.

The near-unit candidate ranges from 0.999998436013847 to 1.00000388922644
across the 12 matrices. The finest positive-side values are
1.00000181564713, approximately 9.7240e-8, and
-0.181985799111495 ± 0.983301625209453i. No eigenvalue is removed. The
nearest-value empirical envelope for the near-unit candidate is 3.380e-6;
this is not a validated eigenvalue bound. Its numerical eigenvector aligns
with the independently observed daughter odd direction to at least
0.999999999895 in the registered four-coordinate metric.

Projected matrix discrepancies are 0.0010258061 between signs,
0.0002565139 between steps, and 2.487e-7 between integration profiles. The
registered finite directional-match tolerance is 1e-2. That operational
match is weaker than a common derivative certificate. The near-unit range
straddles +1, and one energy trial supplies no parameter bracket or
transversality estimate. A critical point is therefore not localized.
The normal quotient interpretation remains conditional on the common
first derivative and invariant parent-return hypotheses in the theory
ledger. C2 regularity, attachment and a branching theorem remain open.

The first derivative attempt stopped before sector maps because the
compacted report held complete policy metadata while the sector service
required a runtime policy object. That failure is preserved in the
[checkpoint](../../Research_v3/PKBounding/Campaign_20261106/Normal_Candidate_E1827086_20261106/checkpoint.mat).
The successor reconstructed the complete exact RecordedReturnPolicy,
without defaults or changes to physics or acceptance. Admission used 39
actual maps and 125.916 seconds; the successor used 150 completed actual
maps, zero unfinished maps and 516.506 seconds. Total work is 189 maps and
642.422 seconds, within the original aggregate 1200-second allocation.
