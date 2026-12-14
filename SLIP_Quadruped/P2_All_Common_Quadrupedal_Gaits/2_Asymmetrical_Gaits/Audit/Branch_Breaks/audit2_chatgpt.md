# ChatGPT (chat mode, model "6 Pro", top thinking effort) answer to the second audit, 2026-12-10

Question: `audit2_question.md`. Read from the ChatGPT desktop app (worked 12 min 54 s, three sub-agents: phase gauge audit, grazing Floquet audit, architecture audit; web search). Transcribed from the screen; formulas written in LaTeX.

**BL touchdown is a substantially better default anchor for these data, but it does not supply a single smooth 13-dimensional chart or remove genuine grazing singularities.** Your results support replacing the canonical-apex storage rule. They also support separating storage, continuation, and Floquet, rather than requiring one section to serve all three purposes.

I disagree with four parts of your proposed interpretation:

1. **The derivative $dE_{BL}/d\sigma = -1$ establishes a regular time-origin condition in an extended formulation. It does not establish regularity of the physical touchdown return map.**
2. **A tangential touchdown need not make the full timing-formulation Jacobian lose rank.** It makes elimination of the event time singular; those are different statements.
3. **Zero forces at simultaneous events are not, by themselves, a proof of $C^1$ regularity.** Your particular independent-leg reset structure may supply the additional conditions needed. Consequently, the tied-touchdown FD failures may be chart failures.
4. **A genuine vanishing-amplitude standing-equilibrium limit is incompatible with fixed finite stiffness and every leg continuing to touch down and lift off at rest length.** That interpretation needs a separate consistency check.

The numerical conclusions below take your reported audit results as given. The mathematical conclusions distinguish what follows from the model from what still needs verification in the implementation.

## Definitions and assumptions

Write the hybrid dynamics as

$$\dot X = f_m(X), \qquad X^+ = R_e(X^-), \qquad g_e(X^-) = 0,$$

where $m$ is the contact mode and $e$ is a labelled event.

Three objects must be distinguished:

| Object | Definition | Relevant regularity question |
|---|---|---|
| **Extended periodic-orbit equations** | $\mathcal F(X, E, T) = 0$, with event times retained as unknowns | Does the solution set form a smooth curve after fixing phase? |
| **Physical return map** | $P_\Sigma : \Sigma \to \Sigma$, with events determined by the initial state | Do nearby initial conditions have a unique, differentiable return? |
| **Stored orbit record** | The state sampled at a selected marked event or apex | Does that sampling convention vary continuously along the family? |

One can be regular while another is singular.

For the arguments below, assume smooth mode dynamics and reset maps on their respective domains, excluding geometric degeneracies such as zero leg length. Event-order changes require either compatible transitions or separate local formulations. Energy conservation is assumed as stated; a **regular one-parameter family** additionally requires a rank or nondegeneracy condition.

---

## Q1. Is $E_{BL} = 0$ a globally regular anchor?

### Claim 1: it is a regular time-origin condition in a suitable extended representation

Let $\sigma$ shift the time origin. For locally unwrapped, labelled event times,

$$E_i \longmapsto E_i - \sigma.$$

Therefore,

$$\frac{d}{d\sigma} E_{BL} = -1.$$

This calculation does not involve touchdown velocity. Thus, **a marked BL touchdown can fix the time origin even when that touchdown is tangential**.

Compare this with an apex condition:

$$g_A(X) = \dot y, \qquad Dg_A(X) f(X) = \ddot y.$$

The apex condition loses transversality when $\ddot y = 0$.

However, the physical touchdown surface is

$$\Sigma_{BL} = \{X : h_{BL}(X) = 0\},$$

and its physical transversality condition remains

$$Dh_{BL}(X^-) f^-(X^-) = v_{BL} \neq 0.$$

These two transversality statements concern different spaces.

### Limitation: the derivative $-1$ does not prove a smooth global state chart

There are two immediate obstructions.

**First, wrapped times are not smooth real coordinates across the wrap.** An event moving through the origin changes its stored time from approximately $T$ to approximately $0$. The derivative $-1$ applies to a local lift, with event identity and cycle index retained.

**Second, shifting the sampling time through a nonidentity reset is not a smooth operation on the raw state in $\mathbb R^{13}$.** Your eleven rate jumps demonstrate exactly this obstruction.

The defensible statement is:

> A labelled BL touchdown supplies a consistent time-origin convention for the extended orbit description, including at grazing, provided that the event remains identifiable.

The stronger statement

> "Therefore the event-anchored 13-D record is a smooth chart wherever the orbit family is smooth"

is false.

### Claim 2: grazing does not necessarily cause additional rank loss in the full timing formulation

Consider the elementary event equation

$$F(q, \tau) = q + \tau^2 = 0.$$

At $(q, \tau) = (0, 0)$,

$$F_\tau = 0, \qquad DF = (1, 0).$$

The solution set is nevertheless the smooth curve

$$q = -\tau^2.$$

What fails is expressing event time as a smooth function of the incoming coordinate:

$$\tau = \pm\sqrt{-q}.$$

The same distinction applies to your problem:

- Keeping event times as unknowns can produce a regular extended family.
- Eliminating event times to construct a state-based return map can become singular.
- Projection of the extended family onto speed or selected state coordinates can fold.

Raff and Remy explicitly distinguish these time-based and state-based formulations for conservative hybrid systems. Their equivalence requires conditions including transversality, appropriate event durations, and selection of the first qualifying event; the time-based equations can continue through points that violate those physical-event conditions. [cited: Springer Nature]

### What rank should you test?

Let $\mathcal F : \mathbb R^{22} \to \mathbb R^{22}$ include the phase condition. If its regular zero set is exactly a one-dimensional conservative family, then the expected rank is

$$\operatorname{rank} D\mathcal F = 21.$$

The family tangent is already a null direction. Thus "the Jacobian is singular" is not a useful diagnostic by itself.

Test either:

- the smallest **nonstructural** singular value after accounting for known dependencies; or
- the rank and conditioning of a correctly bordered continuation system.

At a genuine additional degeneracy, the nullity increases beyond its expected value.

### Interpretation of your data

Continuity of the body coordinates through $v = 0$ is compatible with a regular extended family. It does not distinguish that case from a kink, a projection fold, or a more singular solution set.

**My conclusion:** your data do not establish differentiability through tangency, but there is no mathematical reason to infer mandatory rank loss merely from $v = 0$.

---

## Q2. Tangential touchdown, divergent multipliers, and admissibility

### 2.1 The timing singularity is real, but multiplier divergence requires more than a denominator

For an incoming flow $\Phi^-(t, x)$, the event equation is

$$h\big(\Phi^-(\tau(x), x)\big) = 0.$$

Differentiating gives

$$D_x\tau = -\frac{Dh\, D_x\Phi^-}{Dh\, f^-}.$$

Your expression $-Dh/v$ is the corresponding local expression when the perturbation is already expressed at the nominal pre-event time.

For an autonomous event, the saltation matrix is

$$S = DR + \frac{(f^+ - DR\,f^-)\,Dh}{v}, \qquad v = Dh\,f^-.$$

It includes both reset sensitivity and sensitivity to the shifted event time. The standard formula requires a transverse event. [cited: arxiv.org]

### Why zero spring force does not remove this singularity

Let the touchdown reset for leg $i$ be

$$\dot\alpha_i^+ = K_i(b, \alpha_i),$$

where $b$ denotes body variables.

Although body accelerations agree across touchdown, the angle component of the saltation numerator is

$$\big(f^+ - DR_i f^-\big)_{\alpha_i} = K_i(b, \alpha_i) - \dot\alpha_i^-.$$

That need not vanish.

For example, write

$$\theta = \phi + \alpha_i,$$

and let $(U, V)$ be the hip velocity. With the foot geometry in your question,

$$v = V + l \sin\theta\,\big(\dot\phi + \dot\alpha_i^-\big),$$

whereas pinning the foot gives

$$K_i = -\frac{U\cos\theta + V\sin\theta}{l} - \dot\phi.$$

Consequently,

$$v = 0 \quad\not\Rightarrow\quad K_i = \dot\alpha_i^-.$$

A foot can have zero vertical velocity and nonzero horizontal velocity. Pinning it can therefore produce a finite angular-rate reset at vertical grazing.

### 2.2 Is $|\lambda| \sim 1/|v|$ expected?

It is a plausible generic outcome, but not a universal law.

With one grazing event and otherwise regular factors, a return derivative often has the form

$$M(v) = M_0(v) + \frac{a(v)\,b(v)^\top}{v}.$$

If

$$b(0)^\top a(0) \neq 0,$$

then generically one multiplier satisfies

$$\lambda(v) = \frac{b(0)^\top a(0)}{v} + O(1).$$

But an unbounded matrix need not have unbounded eigenvalues. For instance,

$$M(v) = \begin{pmatrix} 1 & 1/v \\ 0 & 1 \end{pmatrix}$$

has both eigenvalues equal to $1$.

Your observation

$$0.52 \le |\lambda|_{\max}|v| \le 0.91$$

is therefore **strong evidence consistent with a simple pole**, not a proof of the asymptotic law.

A sharper diagnostic is to use a fixed, regular section and examine whether

$$v M(v) \longrightarrow C,$$

with a nonzero rank-one limit and nonzero trace. Track signed eigenvalue branches as well. The appearance of both $-23.8$ and $+19.7$ makes tracking only the largest magnitude insufficient: its identity can change.

### 2.3 Would another section remove the divergence?

**No, if it is a genuine nonzero Floquet multiplier divergence.**

When two regular sections are related by a local diffeomorphism $H$,

$$DP_2 = DH\,DP_1\,(DH)^{-1}.$$

Their spectra agree.

For noninvertible resets or different-dimensional representations, the safer statement uses cyclic products: $AB$ and $BA$ have the same nonzero eigenvalues, including algebraic multiplicities. Extra zero eigenvalues can depend on representation.

Thus another leg having $|v| \approx 0.5$ does not remove the grazing BL event inside the stride.

This explains the distinction in your results:

- **Apex fold:** changing section removes a defective observation/return chart.
- **BL grazing:** changing section still leaves the singular physical transition inside the cycle.

At the grazing point itself, an ordinary differentiable return map may not exist.

### 2.4 Is grazing the boundary of admissibility?

For ordinary downward touchdown, $v > 0$ is locally incompatible with nonpenetrating swing. Indeed,

$$h(t_{TD} - \varepsilon) = -\varepsilon v + O(\varepsilon^2).$$

If $v > 0$, the foot was below ground immediately before the declared touchdown.

But the stronger statement "everything beyond $v = 0$ is unphysical" needs qualification:

- $v = 0$ is generically a boundary of the **selected downward first-contact itinerary**.
- A point already violating another admissibility condition need not lie on the boundary of the full admissible set.
- A different contact itinerary may remain physical.
- The same continued family may later re-enter an admissible region.
- $v < 0$ alone does not establish admissibility; earlier crossings or penetration may already have occurred.

For a quadratic tangency, the local event equation has the form

$$h \approx c^\top \delta x + \tfrac12 a(\delta t)^2, \qquad a \neq 0,$$

which produces square-root event-time branches. Higher-order tangencies require separate treatment.

Also, **do not assume the entire return map remains continuous across hit versus miss.** Here the rate reset can remain finite at grazing. A trajectory that misses the event may follow a substantially different subsequent evolution.

### 2.5 What does passing through infinity mean for stability?

It is not a conventional $+1$, $-1$, or unit-circle crossing.

If $\lambda \sim c/v$, then nearby regular orbits with $|\lambda| \gg 1$ are already strongly unstable. Changing sign through infinity does not imply a stability exchange.

For the code:

1. **Locate grazing separately**, by adding $v_i = 0$ to the periodic-orbit equations and using continuation coordinates.
2. Maintain separate statuses for periodicity residual, admissibility, and Floquet validity.
3. Suspend ordinary smooth bifurcation classification across the grazing window.
4. Do not interpolate eigenvalues across rejected columns or interpret determinant sign changes across a pole as zeros.
5. Away from grazing, use variational equations and saltation, validated against finite differences at several perturbation sizes.
6. Near grazing, retain the linearized event-time equations instead of explicitly eliminating them through division by $v_i$.

Reciprocal multipliers,

$$\mu_i = \lambda_i^{-1},$$

can help display divergence. A crossing of $\mu_i = 0$ remains a singularity diagnostic, not an ordinary stability boundary.

---

## Q3. Reset coordinates and continuous storage

### Claim: no left/right convention can make the same instantaneous 13-D record continuous across every reset crossing

Let another leg touch down at time $\delta(s)$ relative to BL touchdown, where

$$\delta(s_0) = 0.$$

As that event passes through the anchor,

$$\lim_{\delta \to 0^+} \dot\alpha_j(0) = \dot\alpha_j^-, \qquad \lim_{\delta \to 0^-} \dot\alpha_j(0) = \dot\alpha_j^+.$$

If

$$\Delta\dot\alpha_j = \dot\alpha_j^+ - \dot\alpha_j^- \neq 0,$$

the limits disagree. Assigning the exact tie either its pre-reset or post-reset value cannot reconcile them.

**Your eleven remaining jumps are therefore unavoidable for that raw sampling convention.**

### Recommended practice

#### Keep the complete physical record

Retain the 13-D state together with modes, event labels, times, and event-side conventions. Ideally retain or reconstruct both traces at each event.

A rate that is immediately overwritten can still be essential for computing the incoming touchdown velocity and auditing grazing.

#### Use continuous observables for continuity checks

For detecting missing orbits or coarse continuation steps, use:

- body coordinates and leg angles, with angle wrapping handled;
- period and integral observables;
- matched event phases;
- a whole-orbit comparison that accounts for reset timing.

Do not let known rate discontinuities dominate that diagnostic. However, **"dead at this anchor" is not a permanent property of a coordinate**. A swing rate can influence future touchdown timing on one side of the crossing.

#### Do not infer a global 8-D state from rank eight

A constant-rank return map can have a locally eight-dimensional image. That does not identify eight globally valid raw coordinates.

For a linear reduction, if $M = DP$ and an orthonormal matrix $Q$ spans an invariant relevant subspace,

$$M_{\rm red} = Q^\top M Q$$

is appropriate. If $Q$ spans the exact image of $M$, that image is invariant under $M$, and the nonzero spectrum is retained.

By contrast, arbitrarily deleting coordinates or using unrelated left and right singular-vector bases need not preserve Floquet eigenvalues.

**I would keep full storage and introduce validated local reductions for analysis.** An asynchronous descriptor (each leg's incoming data at its own touchdown) is another useful representation, but it is not a single instantaneous initial state.

---

## Q4. No flight, simultaneous events, and the small-amplitude limit

### 4.1 Losing flight does not necessarily introduce an additional singularity

A flight interval closes when

$$\Delta_{\rm flight} = t_{\rm next\ TD} - t_{\rm last\ LO} \longrightarrow 0.$$

Beyond that point, the event order reverses and contact overlaps.

If the events remain transverse and their transitions are compatible, a return map observed away from the coincidence can remain $C^1$. The disappearance of flight is then an itinerary change without an additional first-order singularity.

Your continuous BL-anchored body records in no-flight regimes are consistent with this.

### 4.2 The simultaneous-event regularity needs a model-specific proof

For your model, there is a promising argument.

Write

$$X = (b, u_1, u_2, u_3, u_4), \qquad u_i = (\alpha_i, \dot\alpha_i).$$

Assume that at an event of leg $i$:

- its reset depends only on $b, u_i$;
- the body vector field is unchanged at that instant;
- other legs' instantaneous vector fields are unchanged.

For transverse events, these assumptions give saltation matrices

$$S_i = I + A_i,$$

where $A_i$ has nonzero rows only in leg $i$, and nonzero columns only in the body and leg $i$.

For distinct legs,

$$A_i A_j = A_j A_i = 0,$$

and hence

$$S_i S_j = S_j S_i.$$

The resets themselves also commute under these assumptions. Thus the two event orders have matching values and first derivatives when compared between common times before and after the event cluster.

This is the missing argument behind your $C^1$ claim. The broader possibility of differentiable outcomes despite changing contact order is established under decoupling assumptions by Pace and Burden; applicability here should be established through the block structure above. [cited: faculty.washington.edu]

#### Consequence for your tied-TD failures

A tied BL-touchdown FD can fail because the **section record crosses a rate-reset seam**, even though a return map on a section away from the cluster is differentiable.

Therefore:

> Do not classify all tied touchdowns as intrinsic failures of Floquet theory.

Check the actual reset and saltation products. If the different realizable event orders have different derivatives, a piecewise-linear directional derivative is the appropriate object; a single ordinary Jacobian is insufficient. This is the setting addressed by Bouligand-derivative methods for event-selected flows. [cited: SIAM Journal on ...]

**Do not force tied events to remain tied under perturbation merely to obtain a clean FD result.** That computes stability within a symmetry-restricted set and can miss the symmetry-breaking modes you are trying to detect.

The commuting argument also does not automatically cover same-leg TD–LO collisions, grazing, or changes in which events actually occur.

### 4.3 The standing-equilibrium claim needs correction or qualification

At fixed finite stiffness, a family with every leg beginning stance at rest length cannot have uniformly vanishing hip excursions while supporting gravity.

Let $p_i(t)$ be hip position and $f_i$ its fixed stance foot. At touchdown $t_i$,

$$\|p_i(t_i) - f_i\| = l.$$

During stance, the reverse triangle inequality gives

$$\big|\,\|p_i(t) - f_i\| - l\,\big| \le \|p_i(t) - p_i(t_i)\| \le D_i,$$

where $D_i$ bounds hip excursion during that stance. Therefore,

$$|F_{i,y}| \le k_i D_i.$$

Periodic vertical momentum requires

$$1 = \frac{1}{T}\int_0^T \sum_i F_{i,y}(t)\,dt.$$

Consequently,

$$1 \le \sum_i k_i D_i.$$

All $D_i$ cannot tend to zero at fixed finite $k_i$.

A true standing equilibrium instead requires compressed supporting springs. A sufficiently small neighbourhood of that equilibrium cannot have every supporting leg reaching rest length and lifting off.

Possible interpretations of your numerical regime include:

- small but nonzero amplitude;
- a limit with changing contact itinerary;
- varying stiffness;
- a long-period limit with finite excursions;
- apparent convergence in selected stored coordinates.

Reconstruct $x(t)$ for this check. Small $\dot x$ with large $T$ does not imply small horizontal excursion.

### 4.4 Normalising transversality

Raw touchdown velocity and apex acceleration are not comparable section-quality scores.

Choose state scales $D$, and write

$$z = D^{-1}(X - X_{\rm ref}).$$

For a section $g(X) = 0$, define the dimensionless crossing-angle measure

$$\eta_g = \frac{|\nabla g^\top f|}{\|D^\top \nabla g\|\,\|D^{-1} f\|}.$$

This separates near-tangency from an overall reduction in motion speed.

Also report timing sensitivity:

$$\frac{|\delta t|}{T} \lesssim \frac{\|D^\top \nabla g\|}{T\,|\nabla g^\top f|}\,\|\delta z\|.$$

Both matter. A small-amplitude oscillator can have a regular crossing angle while its phase becomes highly sensitive to fixed absolute errors. Perturbation scales should therefore be related to orbit amplitude as well as numerical precision.

At an exact equilibrium, $f = 0$. There is no transverse periodic-orbit section; normalisation cannot repair that degeneracy.

One useful model check: an apex strictly inside flight has $\ddot y = -1$. The small apex accelerations you report must concern stance apexes. A flight interval need not contain an apex.

---

## Q5. What else is missing, and what should a suspension label mean?

### 5.1 Additional issues to audit

Your classification is useful, with one amendment: **event coincidence is intrinsic, but its failure to admit a smooth return derivative is conditional.**

I would add the following checks.

#### Touchdown chart coordinates

Removing $\alpha_{BL}$ assumes

$$\frac{\partial h_{BL}}{\partial \alpha_{BL}} = l\sin(\phi + \alpha_{BL}) \neq 0.$$

This fails at a vertical leg, even when touchdown is transverse.

Meanwhile,

$$\frac{\partial h_{BL}}{\partial y} = 1.$$

**Eliminating $y$, or constructing a tangent basis to the guard, is safer than eliminating $\alpha_{BL}$.** This is a coordinate singularity distinct from grazing.

#### Liftoff grazing and the precise liftoff guard

The natural liftoff condition is

$$g_{LO} = \ell_i - l = 0,$$

with transversality determined by $\dot\ell_i$.

Your phrase "foot height zero at all eight events" needs checking. Actual stance-foot height is identically zero and cannot locate liftoff.

If instead the code uses the virtual rest-length foot height

$$h_l = y_{\rm hip} - l\cos\theta,$$

then during stance,

$$h_l = (\ell_i - l)\cos\theta.$$

It is equivalent to the length guard only where $\cos\theta \neq 0$. The distinction should be explicit.

#### Event existence and itinerary changes

Audit earlier missed roots, additional roots, zero stance/swing durations, and disappearance of events. A formulation with exactly one TD and one LO per leg cannot represent every possible contact itinerary.

#### The persistent conservative multiplier

For a differentiable family of return-map fixed points $x_*(a)$,

$$P(x_*(a)) = x_*(a)$$

implies

$$DP(x_*)\,x_*'(a) = x_*'(a).$$

Thus the unrestricted-energy return map has a built-in multiplier $+1$, even after removing time phase.

A $+1$ bifurcation test must identify an additional degeneracy, or operate on an appropriate fixed-energy restriction. Energy conservation alone also does not establish symplecticity or reciprocal eigenvalue pairing.

#### Coverage and numerical resolution

A continuity detector identifies suspicious steps; it does not certify absence of missing segments. Period, energy, and mean speed are not an injective description of an orbit.

Use scaled step lengths, continuation tangents, event-phase changes, and local refinement around suspicious intervals. For the 68 larger residuals, instability-driven error amplification is plausible, but should be confirmed by tighter integration and a constrained correction.

### 5.2 A single suspension letter is not generally an orbit label

Your disagreement counts demonstrate that the current letter is a property of the sampled phase, not solely of the orbit.

For a two-flight gait with one gathered and one extended flight, **there is no unique single $G$ or $E$ unless you explicitly privilege one flight**.

A section-independent construction starts with the flight set on the time circle:

$$\mathcal F(\gamma) = \{t \in \mathbb R/T\mathbb Z : \text{all legs are in swing}\}.$$

Let its connected components be $I_1, \dots, I_{N_f}$. Define body-frame shape variables, for example,

$$s_F(t) = \frac{\sin\alpha_{FL} + \sin\alpha_{FR}}{2}, \qquad s_H(t) = \frac{\sin\alpha_{BL} + \sin\alpha_{BR}}{2}.$$

Then specify the gathered/extended sign convention explicitly and classify **each flight interval**.

Possible interval descriptors include:

- the shape at its temporal midpoint;
- its mean shape;
- its shape range;
- whether it changes category during flight.

These are different definitions, so choose and document one. Retaining the continuous scores and ranges avoids hiding changes inside an interval.

I recommend a cyclic flight signature,

$$\mathcal L(\gamma) = \left[\left(c_j, \frac{|I_j|}{T}, \bar s_{F,j}, \bar s_{H,j}\right)\right]_{j=1}^{N_f} \quad \text{modulo cyclic rotation.}$$

Your example becomes $[G, E]$. A flight whose configuration changes category can be labelled mixed.

For no-flight gaits, record $N_f = 0$ explicitly. Do not conflate absence of flight with neutral suspension geometry.

---

## Q6. Recommended architecture

### 6.1 Separate the orbit representation from the analysis section

I recommend the following policies.

| Purpose | Recommended policy | Reason |
|---|---|---|
| **Stored representation** | Use BL TD as a common marked origin while the once-per-stride assumption holds; retain complete event and mode information | It removes your canonical-apex ambiguity and supports comparisons across files |
| **Floquet analysis** | Use a preferred section per branch, with local fallback and overlap checks | A branch-wide fixed choice can become singular; unrestricted per-orbit switching makes diagnostics harder to interpret |
| **Bifurcation plots** | Use common, phase-independent observables and explicitly stored branch points | Different sampling rules should not determine whether branches visibly meet |
| **Continuation phase** | Default to the labelled event condition in the timing formulation, using locally lifted times | It avoids canonical-apex selection switches without requiring a transverse physical TD return map |

The common stored origin is a reproducibility convention. It should not be advertised as a globally smooth raw-state chart.

### 6.2 Add a generic section inside a mode interval

A registry containing only apex, TD, and LO sections is unnecessarily restrictive.

Choose a reference point $X_r$ away from events, and define

$$g_r(X) = f(X_r)^\top W (X - X_r) = 0, \qquad W = W^\top > 0.$$

At the reference point,

$$Dg_r(X_r)\,f(X_r) = f(X_r)^\top W f(X_r) > 0$$

whenever $f(X_r) \neq 0$.

This provides a locally transverse section without sampling exactly at a reset cluster. It is particularly useful for symmetric gaits with tied contacts.

The return must be associated with the same complete labelled stride, rather than merely the next intersection with the hyperplane.

### 6.3 Floquet selection should consider the whole cycle

Rank candidate sections using:

- section transversality;
- coordinate-chart conditioning;
- distance from neighbouring events;
- finite-difference convergence;
- conditioning of every internal transition.

Keep the preferred section until a quality threshold is crossed, then switch with hysteresis. At the switch, calculate both maps where possible and compare their nonzero spectra.

Your reported $10^{-7}$–$5\times10^{-7}$ agreement is good evidence for this strategy near apex folds.

Track eigenvectors or invariant subspaces through the section transformation. Raw eigenvector components from different charts are not directly comparable.

### 6.4 Plot coordinates that preserve branch connections

Useful phase-independent coordinates include

$$\bar v_x = \frac{\Delta x}{T}, \qquad H, \qquad T,$$

and oscillation measures such as

$$A_\phi = \left[\frac1T \int_0^T \big(\phi(t) - \bar\phi\big)^2\,dt\right]^{1/2}.$$

For symmetry-breaking branches, a continuous symmetry-defect measure can be more informative than a sampled leg angle.

If parent and child approach the same orbit and the same continuous observable is applied to both, their plotted coordinates agree at the bifurcation.

Two practical requirements follow:

1. Store the corrected bifurcation orbit as a shared endpoint. The first finite-amplitude child solution is usually displaced from it.
2. Use consistent leg labels, spatial-symmetry representatives, and orbit coverings.

At period doubling, for example, the child's period approaches twice the parent's primitive period. A period plot need not join unless the parent is represented with the corresponding double covering.

Phase-independent observables can also overlap for distinct branches. They preserve connections, but do not necessarily separate every orbit.

### 6.5 Continuation should use pseudo-arclength independently of the phase choice

A regular event phase condition does not make speed a regular global parameter.

Mean speed can turn, and on an in-place branch it may remain identically zero. Use pseudo-arclength; retain speed as an observable or an occasional local parameter.

For strongly unstable branches, multiple shooting can reduce the amplification that burdens single-shooting corrections. Correct the re-anchored orbit with a branch-preserving continuation constraint.

If a marked event ceases to exist, switch the continuation formulation. An integral phase condition against a reference orbit is a possible alternative, but it must respect the hybrid segmentation.

### 6.6 Registry and implementation pitfalls

The registry should describe section geometry and selection policy. The physical dynamics, event guards, resets, and sensitivity propagation should remain shared.

Each section should specify its root direction, occurrence identity, incoming mode, event side, coordinate projection, transversality diagnostic, and full-stride return rule.

Three implementation details deserve immediate attention:

- **Preserve unsnapped event times.** Setting nearby events to exactly zero changes the scheduled trajectory. Keep numerical proximity, display grouping, and exact simultaneity as separate concepts. In particular, do not let the $10^{-8}T$ snapping band define the map used by FD.
- **Apply boundary resets exactly once.** For a pre-reset record, apply the initial reset group at $0$, and stop at the matching pre-reset return at $T$. Mixing pre-reset and post-reset conventions can silently change the derivative.
- **Allow symmetry-breaking perturbations.** Perturbations must satisfy the chosen section and physical state constraints, while remaining free to split tied events when computing full stability.

**My implementation priority would be:** retain BL touchdown for common storage, fix the $\alpha_{BL}$-elimination issue, add an interior affine section for tied-event Floquet calculations, and implement separate grazing and event-order diagnostics. Those changes address the failures your new test has exposed without requiring the stored 13-D vector to have a continuity property that it cannot possess.
