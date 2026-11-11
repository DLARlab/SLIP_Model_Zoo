# Full-PK near-unit cluster at one admitted trial energy

The source is the sealed admitted PK at actual energy 18.2708600000002.
It passed the shared nine gates and both fine replays before derivatives.
The [full physical checkpoint](../../Research_v3/PKBounding/Campaign_20261106/Physical12_PK_E1827086_20261106/checkpoint.mat)
contains both registered profiles with the same conditional native event
order chart as the separate B calculation. It retains physical12 and actual
energy11, every eigenvalue and native reliability flag, all stencil physical
audits, source/method identities and copied method sources. All native,
sampled physical, fresh-owner and source-epoch flags pass for both profiles.

The finer native energy11 values are approximately:

- -11.5991230000508 and -0.0862135267169577;
- -0.181984664812162 ± 0.983301455246575i;
- 1.00000115534733, 1.00000132581836 and 1.00000132616875;
- four near-zero values of order 1e-9.

All values are retained. The first near-unit candidate is predominantly
bilateral; the other two have fore-/hind-pair antisymmetric projections.
The finer energy eigenvector condition number is 34.08. The three smallest
singular values of `DP_energy11-I` are approximately 1.2774484e-6,
1.2771114e-6 and 4.4543261e-7. This is a three-candidate near-unit cluster
at an unverified test energy, not an exact corank-three assertion.

The [stored-stencil uncertainty audit](PKCriticalMultiplicity_v3.mat)
reads all six existing profile/candidate-step matrices, without new maps.
Every matrix has three values in the registered +1 window of radius .01.
The full energy11 operator 2-norm variation is 6.5171e-8, the spectral-set
Hausdorff variation is 2.0151e-8, and the conditional bounding-quotient4
operator variation is 1.0830e-8. The native maximum column h/h2 relative
estimates are approximately 6.7565e-7, 1.6880e-7 and 4.26e-8 at the three
registered candidate steps. These native estimates and Richardson-matrix
variations are distinct diagnostics; neither is a validated derivative
bound. No unproved convergence order is substituted for the raw errors.

Across integration profiles alone the lifted energy-operator difference is
1.8073e-8 and spectral-set difference is 2.3051e-9. The critical energy is
not known exactly, so root-location contributions to critical rank are not
certified. In particular, a single near-unit value in the bounding quotient
cannot establish simplicity in full energy11. Exact multiplicity, critical
coincidence, C2, a branch theorem and attachment remain unresolved.

There were 594 completed actual maps and zero unfinished maps. Profile1
closed after 247.376 seconds. Its runtime owner was ephemeral and could not
be serialized; an explicitly recorded successor allocated only the
remaining 952 seconds and executed profile2 without repeating profile1.
Profile2 closed after 602.117 seconds. Total phase wall time is 849.493
seconds, within the original aggregate 1200-second allocation. This is
two recorded owners under one aggregate budget, not one persisted handle.
