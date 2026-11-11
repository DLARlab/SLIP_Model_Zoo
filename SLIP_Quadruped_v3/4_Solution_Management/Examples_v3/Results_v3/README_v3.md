# Round 4 quadruped algebraic diagnostic artifacts

`QuadrupedalContinuationStudy_v3` writes
`Round4_Quadruped_Production_Study_v3.mat` here after an actual MATLAB run.
The historical filename is retained for compatibility. The artifact stores
plain numerical structures: solver counters, algebraically converged and
rejected continuation points, topology signatures, search observations and
Floquet step-grid diagnostics. Event times and gait labels are observed.

The study explicitly uses `UsePeriodicSolutionSolver=false` for anonymous
and struct residual compatibility. Its top-level and point reports therefore
record `independently_admitted=false`, `admission_mode='algebraic'` and
`scientific_target_completed=false`. Algebraic convergence and diagnostic
step-grid agreement do not establish the shared physical nine gates,
production Floquet convergence or a validated physical branch switch. The
two production/physical requirement flags remain false; diagnostic equivalent
fields preserve the numerical outcomes.

`ReuseSaved=true` returns historical numerical results with this honest scope
applied in memory. It does not rewrite the cached file unless an existing
explicit resume/save operation is requested. Historical saved claims are not
upgraded by loading them.

The MAT file is evidence only for the MATLAB version and platform recorded
inside it. Re-run the study instead of treating a cached artifact as a general
proof of convergence or independent physical admission on another platform.
Production research uses `PeriodicSolutionSolver_v3` and retains its complete
acceptance gates, effective profiles and replay evidence separately.
