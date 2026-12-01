# Dynamic frameworks

The quadrupedal SLIP model that every solver, continuation and Floquet
routine evaluates.

| File | Contents |
|---|---|
| `v2/Quadrupedal_ZeroFun_v2.m` | The model in use. `residual = Quadrupedal_ZeroFun_v2(X, Para, 'skipSolve')` integrates one stride from the solution `X` (13 states and 9 event times, the rows 1–22 of a branch file) with `Para = [kl ks J ll osa lb krl]` (rows 23–29) and returns the residual of periodicity and of the event conditions; that residual is what `fsolve` drives to zero. `[residual, T, Y, P, GRFs, Y_EVENT] = ...` also returns the time, the states, the phases, the ground-reaction forces and the states at the events. Swing legs, torso and stance legs are integrated phase by phase with an ODE solver; the morphological parameters (`ll`, `osa`, `lb`, `krl`) can be varied as well as `kl`, `ks`, `J`. Without `'skipSolve'` the event times are first corrected so the feet meet the ground (`EnforceEventTimingQuad`). |
| `v2/Func_alphaB_VA_v2.m`, `v2/Func_alphaF_VA_v2.m` | Angle rate and acceleration of a hind / fore stance leg, used by `Quadrupedal_ZeroFun_v2`. Generated with the Symbolic Math Toolbox by `SystemDynamics_Projection.m`; do not edit by hand. |
| `SystemDynamics_Projection.m` | Symbolic derivation by projection: bipedal and quadrupedal swing and stance dynamics. Its section "Quadrupedal Stance Phase Dynamics: Front and Back Only" writes the two `Func_alpha*_VA_v2` files. |
| `SystemDynamics_Lagrangian.m` | The same dynamics derived with the Lagrangian method (swing legs and torso, stance legs, stance-leg length); the functions it writes are not used by v2. |
| `QuadrupedalSystemDynamics.mlx` | Live script of the derivation. |

The derivation scripts are run by hand (they clear the workspace); nothing
else in the repository calls them.
