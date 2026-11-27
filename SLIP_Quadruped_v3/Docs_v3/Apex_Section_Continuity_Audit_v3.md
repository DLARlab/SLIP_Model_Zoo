# Apex section continuity audit

**DRAFT — mathematical and source audit, 14 November 2026.** This document proposes a new, opt-in local return-policy epoch. It is not an implementation, a certificate for a chosen numerical neighborhood, or a diagnosis of an observed quadruped continuation failure. No MATLAB evaluation, scientific MAT decoding, or new numerical experiment was performed for this audit. Historical admissions and their recorded policies retain their original meaning.

The proposed correction is to keep one **fixed local return chart for an entire correction and its qualification**. Its reference state, mode, gauge, scales, initial-domain radius, return-state radius, and return-time window are immutable. The map is evaluated on admissible nonperiodic trials before a closure residual is formed. After a point is fully admitted, an outer algorithm may construct a new chart with a new identity. This supports a conditional local continuity theorem; it does not supply a globally continuous apex selector.

## 1. Claim types and the question being answered

The labels below are used deliberately.

| Label | Meaning in this audit |
|---|---|
| Definition | A declared mathematical object or proposed policy contract. |
| Source fact | Behavior inspected in the linked current source. |
| Assumption | A hypothesis which must be justified on the stated domain. |
| Conditional proposition | A conclusion proved here from the listed assumptions. |
| Numerical evidence | Finite observations; these do not verify a uniform neighborhood theorem. |
| Open obligation | A condition or integration task not established by this audit. |

The question is whether nearby shooting trials can use the same, single-valued local apex return without reselecting its phase according to a changing global event order. It is not whether every nearby trial is physically admissible, whether Newton converges, or whether a gait branch continues through every contact or grazing boundary. These are separate questions.

The existing [periodic-orbit theory](Periodic_Orbit_and_Bifurcation_Theory_v3.md#assumption-a-regular-itinerary-neighborhood) already conditions return regularity on a persistent eligible itinerary, transverse events, and appropriate treatment of simultaneous contacts. This audit makes the selector and its domain explicit. The source distinction among geometry, detection, and return policy is described in [Poincare and cycle definitions](Poincare_and_Cycle_Definition_v3.md).

## 2. What the current implementation defines

**Source facts.** [PoincareSection_v3](../4_Solution_Management/PoincareSection_v3.m) defines a scalar surface and crossing direction. Its built-in apex is

\[
h(x,p)=\dot y=0,\qquad \dot h=\ddot y<0.
\]

The negative derivative is an orientation/transversality inequality, not an additional equality equation. A section retraction which sets the vertical velocity to zero is not physical time evolution and need not preserve energy. The name `Apex` alone is insufficient geometry authority: the section object permits custom functions and options. A new policy must pin the actual supported geometry and coordinate convention.

[PoincareMap_v3.evaluate](../4_Solution_Management/PoincareMap_v3.m) retracts the input, checks its section admissibility and direction, initializes the policy, then enumerates section candidates while physical guards and resets remain active. A candidate includes time, physical and canonical states, right-continuous mode, section derivative, physical event history, coincidence information, and signatures. Policy assessment occurs before the periodic closure residual. Thus the current code already separates return selection from residual minimization.

[BLMarkedApexReturnPolicy_v3](../4_Solution_Management/BLMarkedApexReturnPolicy_v3.m) additionally requires that the initial and selected apex be the last downward apex strictly before the next BL touchdown. It determines that mark using a first-apex lookahead. It counts the prescribed number of BL touchdowns in the accumulated physical history and, by default, requires mode closure. The implementation explicitly calls changes of apex identity, coincidence, and lost transversality chart boundaries. It does not promise global continuity and does not repair a lost mark by minimizing closure.

Consequently, the source-backed concern is a **domain and phase-selection limitation**: an event-ordering boundary can separate two otherwise transverse apex choices, or reject a trial on which a different local chart could be defined. This is not proof of a defect in the underlying continuous orbit, and it is not evidence that any particular stored BG/BE failure was caused by this selector.

The detector has its own finite-tolerance lifecycle: it leaves and rearms the section before stopping on its next crossing, carries physical restart-arming context through rejected candidates, and obeys finite event/time/crossing bounds. An abstract theorem about zeros of `dy` does not by itself verify this three-phase numerical detector. [Map implementation](../4_Solution_Management/PoincareMap_v3.m), [section implementation](../4_Solution_Management/PoincareSection_v3.m).

## 3. State, gauge, and domain

**Definition.** Write the complete execution state as \(z=(x,q,m,p)\): continuous physical state \(x\), discrete contact mode \(q\), any physical memory \(m\) needed to determine future evolution, and physical/continuation parameters \(p\). A reduced representation is valid only when its omitted memory is determined by a declared lift on the relevant domain. In particular, a continuous state and mode are not automatically a complete Markov state near protected guards.

Separate two different kinds of “anchor.” A fixed chart reference \(a_*\) is a comparison datum. Physical stance or restart memory belongs to the trial execution and must be lifted consistently with that trial. Freezing a numerical reference does not authorize freezing physically state-dependent memory to an unrelated old value.

Let \(L(u,p)\) be the actual independent-coordinate lift into the section, and let \(\Gamma\) be a fixed, continuous translation-gauge reduction and chart extraction. The domain is a neighborhood in the **actual lifted trial manifold**. For an LR-restricted corrector this may be a relative neighborhood in that manifold, rather than an open ball in every ambient nongauge coordinate. A result restricted to exact simultaneous bilateral contacts is not a result for perturbations that split those contacts.

Fix a positive diagonal metric \(D\), a reference \(a_*\) in the chosen reduced coordinates, a section mode \(q_*\), an input radius \(\rho_0>0\), a return radius \(\rho_1>0\), and a positive return-time window

\[
I_*=[T_* - \eta,T_*+\eta],\qquad 0<\eta<T_*.
\]

Initial trials satisfy the declared lift/section/domain conditions, \(q=q_*\), and

\[
\|D^{-1}(\Gamma L(u,p)-a_*)\|<\rho_0.
\]

Return candidates are compared with the **same fixed reference**, not with the current trial:

\[
t-t_0\in\operatorname{int}I_*,\qquad
\|D^{-1}(\Gamma x(t)-a_*)\|<\rho_1.
\]

Dimensions and units of \(D\), the gauge and the selected coordinate list must be recorded. If the implementation uses different input and return coordinate metrics, both require explicit identities. Recomputing scales from each trial, comparing a return with that trial to select the smallest residual, or changing the reference after a Newton step changes the objective. Horizontal gauge reduction must act consistently on all translation-dependent memory, not just the body position.

A state ball alone does not exclude a periodic orbit's visits at \(2T_*,3T_*,\ldots\). The registered rule is the chronological FIRST eligible hit in the frozen time window and state ball. Its local continuity requires an isolated selected root and stable rejection of every earlier candidate. The window limits the candidate pool; it is not a certificate that the entire window contains only one eligible hit. Later candidates are not examined after acceptance.

## 4. Registered cycle eligibility for the first BG1/BE1 experiment

**Proposed contract, explicitly distinct from the old BL mark.** Root's finite registration for the current one-cycle BG1/BE1 references is:

1. Enumerate downward apex candidates in chronological order and select the FIRST one in the frozen return space-time neighborhood satisfying the registered eligibility predicates.
2. Require its right-continuous mode to equal \(q_*\).
3. Require exactly one physical BL touchdown in the half-open interval \((t_0,t]\), using the existing physical event identity. Stop and arming records are not physical touchdowns and are excluded.
4. Remove the old requirement that this apex be the last one before the next BL touchdown, and remove that lookahead. No replacement condition places the touchdown at a preferred phase within the cycle.
5. Preserve downstream full nongauge closure, discrete closure, explicit M6 checks, all nine admission gates, primitive-period checks, and two canonical fine integrations. A unique local hit is not an admitted periodic orbit.

The one-touchdown count is a **registered occurrence**, not a theorem that every future source must have that count. Other source types require an explicit positive integer \(N\). Away from contact at the two section endpoints, an ordinary full cycle can have this count irrespective of where the touchdown lies inside it. Its stability still requires that no endpoint crossing, event creation/loss, or physical-history ambiguity changes the count.

Initial-domain validation and return eligibility are defined on admissible **nonperiodic** trials. They must not require small closure, Root convergence, a preferred gait label, or a minimum-residual candidate. If no candidate qualifies, or eligibility/ordering at the selected crossing is unresolved, the chart is unavailable. The map stops at the first accepted candidate and records `later_hits_not_examined=true`; it does not scan later hits or claim uniqueness over the entire configured window. A later eligible hit would not invalidate the first-hit definition. The corrector must not silently widen its window, change \(q_*\), choose the best residual, or switch policy.

One BL touchdown and mode closure do not by themselves prove complete primitive-cycle identity. This is why the independent primitive and full physical/fine qualification remains mandatory. The distinction is already made in [theory, Proposition 3](Periodic_Orbit_and_Bifurcation_Theory_v3.md#proposition-3-fixed-points-and-complete-periodic-executions).

## 5. Conditional local C0 result

The next two results are elementary derivations supplied here. They specify sufficient hypotheses rather than certify that a selected numerical radius satisfies them.

### Lemma 1: a continuously isolated oriented root

Let \(v\) denote trial coordinates and parameters in a neighborhood \(U\). Suppose \(H(t,v)\) is jointly continuous on \([a,b]\times U\). Suppose, uniformly for \(v\in U\), that \(H(a,v)>c>0\), \(H(b,v)<-c<0\), and \(t\mapsto H(t,v)\) has exactly one zero in \((a,b)\). Then its zero \(\tau(v)\) is continuous. A convenient sufficient uniqueness condition is a uniform bound \(\partial_t H\leq-\kappa<0\) on this reset-free terminal interval.

**Proof.** Existence follows from continuity and the endpoint signs. For any sequence \(v_n\to v\), compactness gives a convergent subsequence of \(\tau(v_n)\). Joint continuity makes its limit a zero of \(H(\cdot,v)\). The strict endpoint signs exclude the endpoints, and uniqueness identifies the limit as \(\tau(v)\). Every convergent subsequence has this same limit, so the full sequence converges. This proof does not require differentiation with respect to \(v\). Under the stated derivative bound, a local root-displacement estimate also follows by integrating the monotonicity inequality. \(\square\)

### Proposition 1: a fixed local hybrid apex return is continuous

Assume the following on a possibly smaller neighborhood of a reference trial and its finite return execution.

**A1 — well-posed phases.** Each realized phase has a unique flow with continuous dependence on elapsed time and trial data. A familiar sufficient condition is a locally Lipschitz vector field in state with appropriate uniform continuous parameter dependence. The execution is deterministic, admissible, finite on the interval, and non-Zeno there.

**A2 — stable event transitions.** The realized finite physical itinerary and its guard eligibility persist. Each relevant event-time map is continuous; a sufficient local construction uses isolated transverse guard hits, strict separation from competing enabled events, continuous resets, and admissible post-reset entry. Away from event neighborhoods, there are strict margins from unrequested domain exits or intruding guards. Physical reset maps need not be invertible.

**A3 — terminal isolation.** A reset-free neighborhood of the selected apex lies strictly inside \(I_*\). On that neighborhood \(H(t,v)=h(x(t;v),p(v))\) satisfies Lemma 1, with downward orientation. The accepted state lies strictly inside the frozen return ball. Every earlier candidate has a strict, locally stable rejection predicate, including candidates before the window and earlier in-window candidates outside the ball or with ineligible mode/count/domain. No new earlier eligible hit can intrude through grazing, candidate birth, or an eligibility/window/ball boundary. This concerns the finite prefix through the selected hit, not all later hits in the window.

**A4 — stable cycle predicates.** The selected mode, physical event count over \((t_0,t]\), endpoint contact exclusion, and required memory interpretation are locally stable. Initial-domain membership also has strict margins. For the registered first-eligible-hit algorithm, every earlier candidate's rejection must remain stable. The unique zero in Lemma 1 is local to the selected root's small terminal interval, not a global-window uniqueness certificate.

**A5 — consistent coordinates and execution.** The lift, gauge and extraction are continuous, with the same fixed configuration throughout. The numerical detector, when used, must represent the intended hit without changing its identity through rearming, contact ownership or tolerance rules. A1–A4 concern the mathematical execution; A5's numerical part is an additional implementation obligation.

Then the FIRST eligible return time and reduced return value

\[
\tau(v),\qquad P(v)=\Gamma x(\tau(v);v)
\]

are continuous on a sufficiently small neighborhood where this chart is defined.

**Proof.** Compose the first continuous phase with its continuous event-time map and continuous reset. Induction gives continuous post-event data after each of the finitely many transitions. Compose with the final phase on the terminal reset-free interval. This gives joint continuity of \(H\) and of the terminal continuous state in local event-to-event coordinates. Lemma 1 supplies continuous terminal hit time; composition with the final phase and \(\Gamma\) supplies continuous return state. Strict local isolation, discrete eligibility margins and stable rejection of the finite earlier prefix ensure that the same hit remains the first accepted candidate after shrinking the neighborhood. No later-hit inspection is required. No closure equality or inverse reset is used. \(\square\)

This proof does **not** assert that an entire hybrid trajectory is jointly continuous in ordinary fixed-time Euclidean coordinates across a moving reset. A reset jump can move across the observation time. The proof uses continuous event-time/post-reset maps and a terminal interval free of resets. It also does not establish continuity across the boundary of the chart's domain.

The theorem concludes that some neighborhood exists under its hypotheses. A chosen radius and window remain numerical trust-domain controls unless uniform analytic or validated bounds are actually established. Saved transversality values, finite perturbations, and fine integrations are valuable evidence but do not certify all intervening trials. Closeness to a qualified point is necessary for a local experiment; it is not a proof of A1–A5.

## 6. C1 needs stronger hypotheses, especially at contact cohorts

**Conditional proposition.** If the phase flows, guard functions, resets, lift and gauge are \(C^r\), \(r\geq1\), on their relevant common domains, every realized event is transverse, and the event itinerary and terminal selection persist as above, then the isolated-event return is \(C^r\). For an event equation \(g(\varphi(t,v),p(v))=0\), the implicit-function theorem gives

\[
D_v\tau=-\frac{D_v[g(\varphi(t,v),p(v))]}{\partial_t[g(\varphi(t,v),p(v))]}
\quad\text{at }t=\tau(v).
\]

The denominator must be nonzero. In the autonomous, state-only case this reduces to \(-Dg\,D_v\varphi/(Dg\,f)\), with the appropriate parameter terms included when parameters vary. Compose the variable-time phase and reset derivatives finitely many times. This is a forward calculation; inverse resets are unnecessary. It is the same conditional argument used in [theory, Proposition 2](Periodic_Orbit_and_Bifurcation_Theory_v3.md#proposition-2-local-return-regularity).

**Simultaneous-contact limitation.** A fixed atomic batch or a synchrony manifold can have a well-defined relative return. If nearby admissible perturbations split its order, separate branch compositions must be analyzed. C0 across those strata needs compatible limiting states and admissibility, not just a deterministic priority at exact coincidence. Classical C1 additionally needs compatible first derivatives on the actual common domain. When only continuous finite selection with suitable smooth extensions is available, a piecewise or Bouligand derivative may be appropriate; one smooth Jacobian must not be inferred from batching alone.

Burden, Sastry, Koditschek and Revzen prove piecewise differentiability for a particular event-selected class, including a local Poincare construction. Their hypotheses involve transverse event surfaces and appropriate smooth extensions; they do not automatically classify arbitrary reset systems or prove classical C1 at all simultaneous contacts. The paper also explains why general hybrid transitions need additional care. [Primary paper, sections 3–4](https://arxiv.org/html/1407.1775v3), [author PDF](https://www.birds.eecs.umich.edu/assets/pdf/2016-Burden-Revzen-SIADS.pdf).

Apex transversality alone does not regularize the intervening hybrid cycle. Nor do an accepted numerical Root Jacobian, finite difference stability, or a reliability flag prove differentiability. No regularity statement here establishes a nonsingular periodicity Jacobian, solver convergence, a bifurcation type, or a smooth global branch.

## 7. Analytic counterexample to global BL phase selection

**Original analytic example; not a quadruped model or an observed BG/BE failure.** Consider one fixed autonomous system with a conserved fifth state \(\mu\):

\[
X(\theta,\mu)=\bigl(\cos\theta,\sin\theta,-\tfrac12\cos2\theta,
\sin2\theta,\mu\bigr),\qquad
\dot X=(-X_2,X_1,X_4,-4X_3,0).
\]

On these orbits \(\dot\theta=1\). The section \(h=X_4=0\) has downward crossings
\(\theta_A=\pi/2\) and \(\theta_B=3\pi/2\), each with \(\dot h=-2\). Define a BL touchdown guard

\[
g_{TD}(X)=X_2\cos X_5-X_1\sin X_5
\]

with positive direction, and a liftoff guard with \(X_5\) replaced by \(X_5+\delta\), for fixed \(\delta=0.4\). Enable the appropriate guard in each mode, toggle its BL mode bit, and leave the continuous state unchanged at reset. Touchdown occurs at \(\theta=\mu\pmod{2\pi}\), liftoff at \(\mu+\delta\). Both guards are transverse. The other mode bits stay fixed. The parameter \(\mu\) is a state coordinate with zero derivative, not a change of the underlying model between trials.

For \(\mu=\pi/2-\varepsilon\), with small positive \(\varepsilon\), the downward apex immediately before touchdown is \(B\) in the preceding cycle. For \(\mu=\pi/2+\varepsilon\), it is \(A\). At both selected representatives the BL mode is swing; each selected representative returns to the same mark after one touchdown and time \(2\pi\). The limiting continuous representatives are

\[
X_B=(0,-1,\tfrac12,0,\pi/2),\qquad
X_A=(0,1,\tfrac12,0,\pi/2),\qquad \|X_A-X_B\|=2.
\]

Thus a smooth family of continuous periodic orbit images, with smoothly moving physical event times, has a discontinuous **global marked representative** in the ideal strict-before selector. At the separating value touchdown coincides with apex; the old mark is undefined. The hybrid modes at moving event times are not claimed uniformly continuous in the ordinary fixed-time discrete topology.

For the actual positive `TimeTolerance`, there is a finite refusal band: the two accepted components have different selected apex identities, separated by a chart boundary/HOLD. It would be false to describe the numerical implementation as an everywhere-defined function having evaluated a jump at the coincident point. The exact conclusion is that the phase-selection rule has no single valid marked representative continuous through this boundary. An arbitrary Euclidean interpolation of representatives is not a marked flow-hit selector.

This is compatible with Proposition 1. The example loses uniform apex/contact separation at the boundary, so it violates that proposition's domain assumptions. It also warns that a new fixed-mode chart is not guaranteed to cross every physical contact boundary. It demonstrates why global rephasing and local return continuity are different claims. A separate production-class lifecycle harness may test this example; no native harness result is claimed here.

## 8. Boundary, memory and label obligations

The following refusals must remain distinguishable: invalid initial section/domain, wrong chart mode, unresolved canonical memory, contact at section, grazing/lost orientation, loss of the registered event count, no isolated selected hit, unresolved selected-crossing eligibility/ordering or earlier-candidate intrusion, exit from the fixed state/time neighborhood, physical integration failure, detector rearming failure, and resource termination. A failed trial must retain its original failure evidence. A better selector cannot make a tensile or otherwise inadmissible physical execution admissible.

Right-continuous contact ownership defines which reset state is recorded. It does not prove C0 across a contact moving through the section. The statement in [cycle definitions](Poincare_and_Cycle_Definition_v3.md#sectionevent-coincidences-and-boundary-ownership) that a contact may move through apex should be read as a bookkeeping allowance for a potentially valid continuous orbit, conditional on appropriate domain/transition regularity. A fixed \(q_*\) chart generally ends at that mode boundary.

[GuardInteriorArmingAudit_v3](../4_Solution_Management/GuardInteriorArmingAudit_v3.m) checks a sufficient strict interior condition for the canonical enabled-guard flags. It explicitly does not contain the live restart context. [PeriodicSolutionSolver_v3](../3_Numerical_Continuation/1_Root_Solving/PeriodicSolutionSolver_v3.m) records initial/returned memory evidence separately from its nine admission gates. Therefore all-nine success does not imply M6 success, and M6 success does not prove arbitrary restart-memory equivalence or a uniform neighborhood theorem. The new experiment must keep its explicit M6 gate.

A chosen section can change section-relative event words, phase-dependent contrasts and labels. The local chart's downward apex is not automatically the canonical one-flight apex observable used for a physical speed/label comparison. Preserve that canonical observable and its complete flight evidence separately; retain both section-relative and cyclic event diagnostics. Do not relabel a chart apex as a flight apex solely because `dy=0`, and do not infer an alias, graph edge, or physical uniqueness from close states or repeated NativeIDs.

## 9. Frozen correction protocol and source integration

**Proposed protocol.** Construct the new policy once from a fully qualified source and an explicit pure configuration. Anchor properties should be constructor-only/read-only. Each evaluation creates its own policy state; it may accumulate candidates but cannot mutate the reference configuration. Keep that same configuration through every residual call, finite difference, rejected line-search step, Broyden update, primary fresh replay, and both fine integrations. Only the outer algorithm, after all qualification passes, may construct the next policy object. A new chart is a recorded transport, not a retrospective change to old admissions.

Minimum configuration authority includes: schema/class/name; actual apex geometry/direction and coordinate indices; gauge/lift and physical parameter roles; reference physical and canonical states; \(q_*\); memory interpretation and arming settings; fixed positive scales; separate input/return radii; return-time window; registered BL count and half-open event ownership; chronological first-eligible selection and explicit later-hits-not-examined scope; numerical map/section limits; source identity and qualification evidence; and explicit selected-crossing ambiguity/boundary refusal rules. Unsupported custom geometry or missing configuration must fail closed.

| Current seam | Source-backed requirement for a new policy epoch |
|---|---|
| [ReturnPolicyBase](../4_Solution_Management/ReturnPolicyBase_v3.m) | Its minimal candidate validation covers index, modes and history. The new policy must validate its additional time/state/geometry evidence explicitly. |
| [PoincareMap](../4_Solution_Management/PoincareMap_v3.m) | Extended live context is currently injected specifically for BL policy. Any needed new context/capability must be explicit; subclassing BL merely to obtain context would misstate the policy. Candidate data already supplies much of the required plain evidence. |
| [PeriodicSolutionSolver](../3_Numerical_Continuation/1_Root_Solving/PeriodicSolutionSolver_v3.m) | Fresh replay preserves `map.ReturnPolicy`. Preserve the exact frozen configuration, with no automatic reanchor after Root convergence. |
| [PeriodicOrbitFineReplay](../4_Solution_Management/PeriodicOrbitFineReplay_v3.m) | Restore the same complete configuration for both independent fine profiles. Only the declared integration profile changes. |
| [RecordedReturnPolicy](../4_Solution_Management/RecordedReturnPolicy_v3.m) | It currently supports four explicit policy classes and rejects name-only/incomplete descriptors. A new exact configuration case and roundtrip are required; old cases/defaults remain unchanged. |
| [EssentialBranchSolutionFile](../4_Solution_Management/EssentialBranchSolutionFile_v3.m) | Its corresponding exact policy whitelist needs the new plain configuration schema. Storage must preserve the map definition rather than merely a policy name. |
| [MatchingReturnSection](../4_Solution_Management/MatchingReturnSection_v3.m) | Complete configuration equality is intentional. Recentered configurations differ. Keep this matcher strict; do not ignore anchor fields to manufacture old/new identity. |
| Root/mode search and continuation | The owning corrector must expose only \(q_*\) for this chart. A neighboring-mode or new-chart search is a separate declared experiment. Preserve physical10, owned/free energy and external continuation-parameter roles. |
| GUI and thin-record replay | A new policy requires complete retained configuration and supported restoration. A name-only thin record must refuse rather than silently reconstruct BL or event-cycle behavior. |

These are implementation obligations, not changes made by this document. A new object must not reuse the old BL name or claim byte-equivalent semantics. Historical code epochs and recorded policies remain available for interpreting old evidence.

## 10. Directed chart transitions and noninvertible resets

**Definition.** A directed transition \(H_{\beta\alpha}\) follows an admissible execution from a patch of section \(\alpha\) to a uniquely isolated hit on section \(\beta\), with its own declared event/mode domain. It exists only where that forward execution and hit exist. Retraction onto `dy=0` is not such a transition.

If the old and new references lie on the same geometric apex surface but identify the same occurrence, a coordinate identity may be available on an explicitly verified overlap. If the occurrence changes, forward phase transport must be established. Neither closeness nor an unchanged gait label proves the required overlap. A family of usable local return charts is not automatically a smooth manifold atlas with invertible transition functions.

Continuous or smooth resets can lose information: the reset \((a,b)\mapsto a\) has no inverse recovering \(b\). Forward continuity in Proposition 1 is fully compatible with such loss. Therefore following flow through a reset does not by itself produce a local inverse, a diffeomorphism, or Floquet conjugacy. The obstruction to backward propagation through general resets is also stated in [Burden, Ohlsson and Sastry, section 2](https://people.eecs.berkeley.edu/~sastry/pubs/Pdfs%20of%202012/BurdenParameter2012.pdf).

For comparison, if genuine differentiable forward maps \(A\) and \(B\) exist on matching patches and their selected returns satisfy \(P_\alpha=B\circ A\), \(P_\beta=A\circ B\), then

\[
A\circ P_\alpha=P_\beta\circ A.
\]

This is an intertwining identity, not a conjugacy unless an appropriate inverse is separately proved. At matching cycle points the products \(DB\,DA\) and \(DA\,DB\) have the same nonzero eigenvalues with algebraic multiplicity; this is a finite-dimensional product identity under the stated derivative hypotheses, not proof of equal zero spectra or equal nonlinear bifurcations. A derivative of an arbitrarily batched discontinuous map does not meet those hypotheses by declaration.

The hybrid reduction results of Burden, Revzen and Sastry likewise use explicit isolation/rank hypotheses to obtain lower-dimensional smooth descriptions. They do not justify assuming an invertible section atlas for every reset model. [Primary paper](https://arxiv.org/abs/1308.4158). The existing [theory on transported section actions](Periodic_Orbit_and_Bifurcation_Theory_v3.md#proposition-4-actual-symmetries-and-transported-section-actions) makes the same distinction.

## 11. Evidence status and tests required before use

**Current evidence status.** The inspected source establishes the old BL selection rule and the integration seams above. The analytic toy establishes a possible global selection boundary. It does not identify the cause of any saved quadruped failure. Prior partial/HOLD outcomes remain literal; a chart change must not convert them into endpoint, fold, or nonexistence proofs. A finite native experiment may later test selector behavior and solve performance, but cannot establish all uniform hypotheses merely by passing.

Before scientific use, a reviewed implementation should demonstrate:

1. The actual simulator/map/policy lifecycle on the analytic two-apex example, preserving the old refusal boundary and testing the new fixed chart only on its declared domain. Setup errors must remain distinct from the expected mathematical comparison.
2. Off-root nonperiodic trials and finite differences use exactly the same configuration; rejected calls leave anchor, metric, window, count and mode unchanged. No residual-ranked selection or hidden fallback exists.
3. Boundary and negative controls cover wrong mode/count, unsupported geometry, missing configuration, state/time exits, earlier-candidate eligibility intrusion, unresolved selected-crossing ordering, contact coincidence, loss of transversality and unresolved memory. Physical exceptions retain their original cause.
4. A zero-change source control under the new policy has fresh full admission, explicit M6, primitive check, and fine2 before new continuation credit. A source admitted under old BL is provenance, not automatic new-policy admission.
5. Exact serialization/restoration, EBS storage, fine replay and GUI restoration preserve the complete new policy. Legacy four-policy and default controls remain unchanged.
6. Any later chart transport records both identities and directed overlap/hit evidence. No edge, alias, inverse, symmetry or Floquet theorem is inferred from phase proximity alone.

**Open obligations.** Numerical values of the radii/window and robust exclusion checks require separate finite preregistration and source review. Uniform hybrid hypotheses remain unproved for the actual quadruped neighborhood, especially across split contact cohorts or protected-guard boundaries. The geometry/candidate API and all storage/replay seams must be implemented and tested before claiming the new policy is usable. This draft authorizes no solver tolerance, physical admission, event detector, or historical evidence change.

## 12. Primary literature and local source scope

The mathematical proofs in sections 5–6 and the toy in section 7 are explicit derivations in this audit. Literature is cited for the established hybrid framework and its limits, rather than used as a certificate for this repository's particular reset model.

- S. A. Burden, S. S. Sastry, D. E. Koditschek, S. Revzen, *Event–Selected Vector Field Discontinuities Yield Piecewise–Differentiable Flows*, SIAM Journal on Applied Dynamical Systems 15(2), 1227–1267 (2016). [DOI](https://doi.org/10.1137/15M1016588), [author manuscript](https://arxiv.org/html/1407.1775v3).
- S. A. Burden, S. Revzen, S. S. Sastry, *Model Reduction Near Periodic Orbits of Hybrid Dynamical Systems*. [Primary manuscript](https://arxiv.org/abs/1308.4158).
- S. Burden, H. Ohlsson, S. S. Sastry, *Parameter Identification Near Periodic Orbits of Hybrid Dynamical Systems* (2012). [Author-hosted paper](https://people.eecs.berkeley.edu/~sastry/pubs/Pdfs%20of%202012/BurdenParameter2012.pdf).

Local source links identify the audited responsibilities. This draft makes no claim that a future implementation retains these exact bytes or that a policy proposed here has already been installed. The closed audit's byte identity is reported separately to the coordinating reviewer; further public editing requires a new writer interval.


## Frozen-chart overlap and earned seed-pair audit — 15 November 2026 UTC

This addendum precedes any use of a new anchor. The existing first-eligible apex implementation and the earlier frozen configurations remain unchanged. The following statements distinguish conditional mathematical results, a proposed numerical protocol, and finite evidence. No new chart or bridge result is claimed here.

### Uniform earlier exclusion in the local continuity theorem

The rejection assumption A3 above is uniform on one common neighborhood: every potentially earlier apex through the selected return must belong to a uniformly stable finite family of isolated candidate branches, each having a strict rejection predicate throughout that neighborhood. Alternatively, direct uniform exclusion of every earlier eligible hit is sufficient. A finite list of rejected roots at one input is not enough. Candidate birth, grazing, entry from a counting/window boundary, or loss of a strict rejection margin breaks this hypothesis. In the proof, shrink the neighborhood for the finite union of predicates simultaneously. This supplies a common neighborhood for the first-hit identity; it does not assume that the chosen numerical ball is itself such a neighborhood.

### Conditional equality of overlapping charts

Let z include the section state and all execution memory necessary for deterministic hybrid evolution. Let two frozen policies share the same built-in downward apex geometry, physical parameters, initial mode, time origin, canonicalization C, lift, gauge and physical execution Phi. Their anchors and eligibility balls may differ. Assume the following hold on ONE open common admissible neighborhood U of z*.

1. The execution is unique, finite and admissible through the selected return and a small buffer. Its compatible event itinerary, phase flows, event-time maps and reset compositions depend continuously on the input. Relevant initial memory agrees. Unresolved simultaneous events, changes in contact admissibility and competing resolutions are excluded from this hypothesis.
2. A common reset-free terminal interval contains an apex root tau(z), isolated from contact events. The section value H(t,z) is jointly continuous, continuously differentiable in t on that interval, uniformly strictly decreasing there, and has opposite signs at its ends. Thus tau is unique in that interval and continuous. Uniform strict decrease and bracketing prove this by trapping the perturbed root between tau(z*) minus and plus any sufficiently small epsilon; joint continuity preserves the two strict signs.
3. That SAME root is eligible under both policies with strict initial/return ball and window margins and stable mode, endpoint exclusion, memory interpretation and exactly one physical BL touchdown on (t0,tau]. Equality of the physical contact/mark history is required, not just equality of its count.
4. Every earlier candidate is uniformly rejected by EACH policy throughout U. A stable finite union of candidate branches with strict rejection margins is sufficient, as above. The rejecting predicate may differ between policies. No earlier candidate enters or is born in U.
5. Both selectors traverse the same chronological execution and use the same physical representative and memory at the selected hit. Coordinate extraction and canonicalization are continuous and identical.

Each selector rejects every earlier candidate and selects tau(z). Therefore, for z in U,

    P_old(z) = C(Phi(tau(z),z)) = P_new(z).

The common return map is continuous by composition. Later hits need not be inspected. Identity of coordinates makes the overlap transition the identity on the common physical representative. Different coordinates require a separately established local homeomorphism. No inverse through a noninvertible reset, differentiability, Floquet conjugacy, global selector, global branch continuity or verified ball enclosure follows from this theorem.

### Finite witness and a genuine new-chart continuation edge

A numerical bridge is an experiment under the theorem's hypotheses, not a proof of their uniform validity. Pin the CLOSED actual directed last pair, its independent nine coordinates, full fourteen states, modes, physical parameters, periods, event words, configurations and raw/fine evidence. The ninth owned coordinate is the stored independent E9; derived H and generic plotting metadata are not replacement authorities.

Register a new frozen configuration with anchor equal to the actual qualified final full state, retaining the original .01 radius, window, geometry, D9/D13, parameters, mode and numerical profiles. The old reports and configuration stay immutable. The old penultimate point is only a requested fixed base: run a fresh literal-nine fixed-state PSS admission and both canonical fine integrations under the new policy. Require exact unchanged input full14, independent raw9, mode and parameter values, plus the existing nine gates, primitive/M6, certain family, forward-apex, signed full-four-term A tracking and parent-C4 conditions. A changed state or missing evidence fails this fixed-base bridge.

Then earn a NEW edge through an actual accepted-base free-nine PAL correction. With old pair w_a,w_b and positive D9, compute

    h = norm((w_b-w_a)./D9),
    t = ((w_b-w_a)./D9)/h,
    normal = t./D9,
    constraint(w) = normal'*(w-w_a) - h.

The predictor w_a + D9.*(h*t) equals w_b in real arithmetic. This gives direction and constraint provenance only. Start the existing Root/PSS corrector from the freshly accepted base w_a; never copy w_b as a returned result. Keep the original base locality 2h, predictor locality 1.5h, cold Jacobian, valid-sided finite differences, no cache/reuse, Root/Broyden/evaluation limits, phase condition, strict dynamics and frozen new configuration. Retain the actual raw return before interpretation and require its OWN complete admission, ownership and two fine profiles. Only this actual accepted return earns new base1->new2. Two isolated fresh intakes, an old edge or the predictor alone do not earn an edge under the new configuration.

Compare the old/new fixed-base selected root locator, chronological earlier rejections, physical contact/mark history, full states, raw9, period, event word, numerical residuals and M6, with exact typed equalities and literal differences recorded separately. Missing execution-memory/history information is UNAVAILABLE. Canonical strict-interior M6 states its own initialization condition and does not prove equality of arbitrary carried memory. Compare the genuinely corrected new2 with old w_b similarly; finite closeness does not prove cycle equality or authorize a NativeID alias. Retain cross-chart evidence as an explicitly typed relation with provenance, never as an implied ordinary edge or rewritten report.

A separately reviewed adapter may hand a carrier containing fresh base1 and genuinely earned new2, their actual edge and exact independent-nine companion to the existing Continue engine. Strict MatchingReturnSection configuration equality is preserved. Use a new owner/controller epoch and the new pair's actual chord. No automatic recenter, radius enlargement, old Jacobian/clock restoration, failure credit or schema alias is permitted. A finite cap or chart-domain HOLD is not a branch endpoint or bifurcation.
