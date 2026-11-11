# Regression evidence outputs

All 41 closed historical output files are preserved unchanged at `/private/tmp/SLIP_Intermediate_Hold_20261110/tests-evidence`. Exact original paths, bytes, SHA-256 and unchanged device/inode identities are recorded in `../../Audits_v3/Store/tests-evidence-hold.json`. This is temporary external holding; preserve that directory before removing it.

Run `PhysicalContinuationEntryRegression_v3` before its `PerturbedContinuationRecoveryRegression_v3` fallback: the public entry writes the current-host report before the fallback reads it. Calling the recovery helper alone requires that fresh report or an explicitly restored historical input. The physical-secant test takes two explicit native source files and creates its own output. No retained core test requires the old Floquet output; its historical reader is also held externally.

The retained reusable conformance/support sources remain in `Tests_v3`; 44 scenario-specific scripts are indexed separately by `../../Audits_v3/Store/scenario-tests-hold.json`. Output directories remain available. No tests were rerun or certified passing by this cleanup, and no scientific container was altered or deleted.
