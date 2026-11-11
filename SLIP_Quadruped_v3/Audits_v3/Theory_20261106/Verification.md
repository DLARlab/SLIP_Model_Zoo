# Theory documentation verification, 2026-11-06

The mathematical audit changes are in the theory Markdown/LaTeX,
`Periodic_Solution_Solver_v3.md`, `V2_and_V3_Contact_Policies_v3.md` and the
new `Theorem_Assumption_Ledger_v3.md`.

Observed checks:

- `pdflatex` from TeX Live 2024 completed two draft passes and a final PDF
  rendering with exit zero. The final document has 14 pages (374,331 bytes),
  resolved citations/references and no reported overfull boxes. The complete
  page overview and the saltation/quotient/conditional-terminal proposition pages were visually
  inspected without clipping or overlaps. The PDF is
  `Periodic_Orbit_and_Bifurcation_Theory_v3.pdf` in this folder.
- A local Markdown-link existence check found zero missing targets after two removed
  historical JSON locators were changed to explicit provenance text.
- The Crandall--Rabinowitz original paper, Kong et al. saltation manuscript
  and Burden et al. event-selected manuscript were reopened from their
  linked primary sources. The audit does not extend their hypotheses to
  unproved reset/manifold settings.

The LaTeX check is rerunnable from the repository root (run twice):

```sh
pdflatex -interaction=nonstopmode -halt-on-error \
  -output-directory=SLIP_Quadruped_v3/Audits_v3/Theory_20261106 \
  SLIP_Quadruped_v3/Docs_v3/Periodic_Orbit_and_Bifurcation_Theory_v3.tex
```

These are document checks, not MATLAB conformance tests, physical admission,
trajectory replay, bifurcation verification or target-range coverage.
The campaign must record those outcomes independently.

Subsequent native MATLAB helper checks completed with exit zero:

- `GaitPairConventionRegression_v3`: two real saved-cycle fixtures verify
  the current H=hind-synchronized/F=fore-synchronized convention, using raw
  angle-spread fixture conditions and the explicit historical crosswalk.
- `ContactAndFlightObservableRegression_v3`: eight checks cover a downward
  incoming guard with outward reset, separate localization failure,
  compressive reset, equality requiring higher-order analysis, section
  interior/surface arming diagnostics and real retained PK/B flight-apex
  observables plus necessary contact viability. Both saved source hashes
  were unchanged. An initial run failed on the PK fixture's direct-orbit
  storage shape; the loader now supports both direct and wrapped orbit
  records, and the complete suite passed afterward.

The `.mat` receipts in this folder contain full diagnostics. These checks
observe the existing model and saved trajectories; they do not constitute
fresh nine-gate admission, attachment, a physical endpoint or coverage.

Further native receipts:

- `PKSaltationOrderAudit_A010_Complete_v3.mat` evaluates all 24 scalar reset
  orders at each actual simultaneous TD/LO cohort of the admitted matched
  +.10 PK. No ODE maps are executed. Finest product-order spreads are
  2.18e-9 (TD) and 1.54e-9 (LO); reset-step changes are 2.01e-9 and 1.65e-9.
  Distinct-leg cross-products are at most 7.51e-10. These floating-point
  checks support the exact-model row-support derivation conditionally;
  feasible neighborhood coverage, uniform remainders and open C1/C2
  regularity are not certified by a matrix tolerance.
- `../../Tests_v3/Evidence/FloquetContextOwnershipRegression_v3.mat` records
  the focused native ownership regression. An expired owner stops before
  any ODE call; a live one-coordinate B probe records 12 completed actual
  map entries including independent replay. Its noninvariant-subspace
  native reliability flag remains false. This checks ownership and resource
  accounting, not the validity of a one-dimensional spectrum.
- `../../Research_v3/PKBounding/Campaign_20261106/Spectrum_B0075_20261106/`
  contains the executed six-case bilateral8/energy7 grid. All native flags
  are reliable and its empirical coherence check passes. The energy7 value
  nearest +1 varies from 0.998428423744718 to 0.998428475024541; another
  value is approximately -11.5063620921. These are numerical restricted-block
  diagnostics, distinct from unrestricted physical12 and from a branching
  or attachment theorem.
- `Physical_Spectrum_B0075_v3.md` and `Physical_PK_Critical_Multiplicity_v3.md`
  record the executed unrestricted physical12/energy11 two-profile results,
  retaining native reliability/physical/ownership flags and all eigenvalues.
  The PK stored-stencil audit covers all six existing candidate-step/profile
  matrices with zero additional maps and finds three near-unit candidates;
  exact critical multiplicity remains unresolved.
- `Corrected_PK_Normal_Bracket_v3.md` and
  `PKNormalBracket_Qualification_v3.mat` record two independently corrected
  PK parent energies, complete nine/fine2/directional audits under one
  1800-second owner, and the conjunction of all reviewed interpretation
  gates. The opposite empirical eigenvalue intervals support a conditional
  numerical candidate bracket; no validated crossing or full corank1 claim
  is made.
- `../PK_Reset_Mechanism_20261106/README.md` records a zero-ODE saved-event
  table/plot. Near-zero rate jumps occur across every sampled longPK energy,
  while free fixed-length foot horizontal speeds are nonzero. The native
  ground-intersection velocity projection and the free-foot observable are
  distinguished explicitly. The plot was visually checked without clipping.
- `../Unfired_BG_Guard_20261106/Positive_Margin_Levels_v3.md` records three
  actual coupled margin levels, all shared nine gates and fine2, reaching
  1e-8 with separate selector/profile/interpolation uncertainties. Its
  conditional local-terminal criterion is synchronized with theory MD/TEX.
  The updated PDF was rendered twice and the new proposition page12 was
  visually checked. Native neighboring traces support the sampled strict
  outward-TD obstruction, while endpoint qualification remains false.
- The final sampled-reversal addition and first-activation clarification
  were compiled in two further passes with zero warnings/overfull boxes.
  All 14 pages were checked in an overview and pages7/8/12/13 were inspected
  individually after reflow. The J observation remains a trajectory-level
  hypothesis; it preserves signed amplitude and does not make the native
  rate projection invertible. The paired early/later pockets do not imply
  a unique whole-cycle guard minimum or a qualified terminal endpoint.
- `../../Tests_v3/Evidence/ExampleSharedAdmissionRegression_v3.mat` records
  the native public-example repair: known-B Refine=true passes nine gates
  with15 completed shared entries; replay-only Refine=false never infers
  admission. Physical-default anonymous callbacks refuse at zero maps,
  while explicit algebraic continuation and cached diagnostic Study scope
  preserve their operations without physical-admission claims.
- `../../Research_v3/PKBounding/Campaign_20261106/OutputNative_Coverage_Levels_20261106/native_level_qualification.mat`
  verifies all40 ledger cells, both native level3 results, both nine-gate
  admissions, both plain fine profiles and every source/result hash with
  zero audit maps. Each family still has19 unbracketed pending levels and
  historical family correspondence remains UNRESOLVED.
- `SignedRoute_FinalQualification_v3.mat` verifies the actual LONG-PK-derived
  signed acquisitions: +.00625 at E18.280167861541 and -.00625 at
  E18.2615093508769, retaining actual energy asymmetry. The negative uses
  original-frame unadmitted Newton progress and a passed fresh same-source
  .004 acquisition control; the final fresh/plainfine profiles remain
  unchanged. The old1200 and new600 owners both closed with zero unfinished
  entries. The600-owner B handoff control passed primary9 and exact
  state/period agreement but reached its deadline before plain fine
  qualification, so it did not execute the original-B-frame corrector.
  Additional actual-energy PK matching for the new signed points remains
  pending.
- The separate180-second known-root handoff closes in143.252195333s with18
  completed entries and zero unfinished. Its exact .001 control cache is
  byte-identical to the historical passed same-source/profile/method file,
  validated at zero maps; its historical owner is never coalesced with the
  fresh admission owner. The positive PK-derived point passes fresh shared
  nine-gate admission and plainfine2 in the unchanged original B frame.
  `CachedHandoff_FinalQualification_v3.mat` records the final readback.
  This establishes numerical original-frame handoff/adjacency with explicit
  known-root provenance, not independent Newton discovery, uniqueness,
  an intervening continuous path or an attachment theorem. All owned
  physical jobs are closed; no additional physical maps follow.
