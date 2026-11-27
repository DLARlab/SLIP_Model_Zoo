# Relative periodic orbits and local branching in the quadruped v3 model

These are conditional mathematical results and model-specific derivations.
They do not establish the requested gait network. The companion standalone
LaTeX source carries the same propositions and bibliography; campaign evidence
is reported separately. The research registration and model audit fix the
contact law and domain before numerical conclusions are drawn.

**Audit revision: 2026-11-12.** Definitions specify the research object;
assumptions restrict a proposition's domain; displayed derivations establish
conditional propositions; floating-point checks supply numerical evidence.
An unverified hypothesis is explicitly open. Historical tests named below
are provenance, not assertions that their runners survived cleanup. The
[assumption ledger](Theorem_Assumption_Ledger_v3.md) records live code and
the evidence needed to apply each result. A local proposition alone does not
establish attachment or global velocity coverage. The resumed 7 November
application below combines conditional derivative results with independently
admitted physical samples; it keeps numerical attachment evidence separate
from a branching theorem and from the still-open coverage objectives.

## Definition 1: the autonomous hybrid system

For fixed p, the system is `(Q,{Dq},{fq},{Ge},{Re},eligibility,batch rule)`.
`Q={0,1}^4` in BL,BR,FL,FR order. Dq includes physical inequalities and the
stance-rate manifold, not all of ambient `R^14`. fq is tangent to that
manifold. An eligible TD is the first descending zero of
`g_i=y+s_i sin(phi)-l0_i cos(phi+alpha_i)` while the leg swings; an eligible LO
is the first ascending zero while it stands. Re changes only the affected
angular rate, and the mode transition changes that leg's contact bit. Independent
same-time leg resets are applied as one batch. A complete trajectory records
continuous states on both event sides, modes, ordered clusters, and any
auxiliary state essential to future execution. Production v3 has no prescribed
contact schedule. Its finite-tolerance detector does have explicit local
guard-arming memory; the distinction from the ideal physical model is
specified below. Single-valuedness, finite execution and regular geometry
are assumptions on the local domain; grazing/Zeno is not covered.

The default boundary convention is right-continuous: a section/contact
coincidence processes the contact batch before recording the section. Resets
need not be invertible. Thus local forward semiflows suffice for the orbit
arguments; a globally invertible smooth flow is not assumed.

### Domains, forward uniqueness and detector memory

For the downward-leg chart let `h_i>0`, `cos(theta_i)>0`, and, in stance,
`0<L_i=h_i/cos(theta_i)<=l0_i` and `dalpha_i=r_i`. Swing requires
`g_i=h_i-l0_i*cos(theta_i)>=0`; stance has `g_i<=0`. Torso endpoints must
remain above the ground. The exact domain uses these inequalities;
`QuadrupedAdmissibility_v3` implements declared finite tolerances, positive
minimum length, orientation and post-reset guard checks. A tolerated
excursion is numerical policy, not a different force law. Trial ODE stages
used to locate an event are not accepted path states.

**Conditional proposition.** A unique finite forward execution exists on a
given finite time interval if the mode ODEs are locally Lipschitz on regular
geometry, the first eligible transverse root or admissible simultaneous batch
is single-valued, every reset maps to a viable next domain with specified
event-side ownership, and the resulting event sequence is finite. These
conditions allow induction: solve the unique mode ODE to its first eligible
root, apply the deterministic batch, then restart. A uniform positive lower
bound on the time between distinct batches is one sufficient finiteness
condition. Neither the software's restart cap nor its MaxTime proves
absence of Zeno accumulation. Grazing, nonviable resets and competing
incompatible batches require separate analysis.

`EventDetector_v3` carries per-channel armed/reentry flags in
`event-detector-arming-context-v1`. `prepareRestart` carries an unaffected
channel only with a declared unchanged guard geometry; consumed/new channels
must enter their required interior before rearming. `prepareContinuousRestart`
preserves physical ownership through a section. These flags are indispensable
to the implemented finite-tolerance continuation near a surface: `(z,q)` alone
does not specify all possible restart results there. Contexts also bind the
model collaborators, parameters, time/state/mode and detector options. Those
bindings are identity checks, not extra mechanical coordinates. Contexts
contain live handles and are ephemeral; serialize plain diagnostic flags and
identities, never the live context.

**Restricted memory-closure proposition.** On a section neighborhood where
every enabled guard is farther than ArmingTolerance into its proper interior,
all enabled flags are canonically armed. If the same regular section is
reached after a cycle with the unchanged detector configuration, the flags
that can affect subsequent physical events agree. Under this additional
condition a state/mode return suffices for the execution-memory part of
periodicity. This follows from the detector's interior-entry rule, and does
not cover a section on/near a protected surface. Away from that condition,
one must demonstrate closure of the relevant plain memory state or retain
the qualification. Fresh-start replay determinism alone is not a general
proof of memory closure for arbitrary restart contexts.

### Infinitesimal swing-leg scaling

**Modeling assumption and derivation.** Introduce a point leg mass
`m_leg=epsilon*m` at `r_F=r_H+l0*(sin(theta),-cos(theta))`, with
`theta=phi+alpha`, and physical relative-angle torsional stiffness
`K_s=epsilon*m*k_s`. For bounded velocities and angles, the leg kinetic,
gravity and torsional energies and their body reaction are all `O(epsilon)`.
Divide the angular Euler--Lagrange equation by `epsilon*m`, then take
`epsilon->0`. With nondimensional gravity one, this gives

\[
l_0^2(\ddot\phi+\ddot\alpha)+
l_0\{a_{H,x}\cos\theta+(a_{H,y}+1)\sin\theta\}
+k_s(\alpha-\mathrm{rsla})=0.
\]

Since `a_H=(Fx-s*cos(phi)*dphi^2-s*sin(phi)*ddphi,
Fy-1-s*sin(phi)*dphi^2+s*cos(phi)*ddphi)`, substitution yields

\[
\ddot\alpha=-\ddot\phi-
\frac{F_x\cos\theta+F_y\sin\theta}{l_0}
-\frac{s}{l_0}\ddot\phi\sin\alpha
+\frac{s}{l_0}\dot\phi^2\cos\alpha
-\frac{k_s}{l_0^2}(\alpha-\mathrm{rsla}),
\]

exactly `ContinuousDynamics_v3.swingLegAcceleration`. Thus the stored `k_s`
is stiffness per vanishing leg mass, not a finite physical spring energy
added to the limiting body energy. Holding a nonzero physical K_s fixed
while sending leg mass to zero would instead make the angular frequency
diverge and would not give this limit. This derivation specifies the
existing model; it does not authorize changing the principal parameters.

## Proposition 1: physical mode coordinates and energy

Write H_i=y+s_i sin(phi), theta_i=phi+alpha_i, and
`xi_i=x+s_i cos(phi)+H_i tan(theta_i)`. On H_i>0 and cos(theta_i)>0,
`xi_dot=0` uniquely determines the stored stance rate

\[
r_i=-\dot\phi-\frac{\dot x-s_i\sin\phi\dot\phi+
(\dot y+s_i\cos\phi\dot\phi)\tan\theta_i}{H_i\sec^2\theta_i}.
\]

**Proof.** Differentiate xi and solve its affine equation in alpha_dot. Each
constraint `C_i=dalpha_i-r_i=0` has a unit derivative in its own rate variable,
so m stance rows have rank m. Body, angles and swing rates are independent;
substitution of r is a local retraction. The stance acceleration differentiates
r along fq, hence DC*fq=0. A grounded translation-gauged apex therefore has
12-m coordinates, if the apex remains transverse. xi is reconstructible and
translation-equivariant, so redundant anchors are unnecessary. The proof
fails at singular hip height or horizontal stance legs.

For finite j,
`E=0.5*(dx^2+dy^2+j*dphi^2)+y+sum_stance 0.5*k*(l0-L)^2`
is conserved. Indeed, fixed-foot kinematics gives `Ldot=d dot vHip`, with
d=(-sin(theta),cos(theta)). Spring power is -force dot vHip; body kinetic and
gravity power is the sum of force dot vHip, including torque*dphi. At TD/LO
L=l0, the added/removed spring potential is zero and body kinetic energy is
unchanged by a massless rate reset. For j=Inf, reduced energy instead obeys
`Edot=-torque*dphi`, and conservation is asserted only on dphi=0. Swing
oscillator variables have no finite body energy contribution in this model.

**Code.** `QuadrupedPhysicalChart_v3`, `QuadrupedEnergy_v3`, and
`TestPhysicalChartEnergy_v3` are implementation/historical-test references;
consult the live ledger for retained executable coverage. A chart lift
does not establish force/clearance admissibility or event regularity.

## Definition 2: relative period, primitive period and marking

Horizontal translation acts by `rho_ell(x,q)=(x+ell*e_x,q)`; it also translates
inferred stance anchors. A relative periodic execution satisfies
`z(t+T)=rho_ell z(t)` for all t, including modes, reset-side ownership, event
sequence and auxiliary closure. Mean speed is ell/T, generally different from
initial dx. PIP additionally requires zero drift and synchronous vertical
full-state/contact motion, not just dx=0 at one apex.

The primitive relative period is the smallest positive T after horizontal
translation reduction. A shorter return combined with leg relabeling is a
spatiotemporal symmetry unless a further quotient is explicitly declared.
Repeated traversals and identical geometric traces with different contact
histories are distinct from primitive orbit identity.

The downward-apex geometry is dy=0 and ddy<0. A BL-relative mark is the last
qualifying downward apex strictly preceding a specified occurrence of BL_TD,
with no intervening BL_TD. Occurrence index, mode, orientation, section ID,
cluster ownership and return multiplicity are part of the chart. A local
chart requires that this identity persist for nearby nonperiodic states;
selection never minimizes a periodic residual. Multiple BL contacts require
explicit occurrence marking. A fixed event-phase shooting gauge is a
different object from a state-defined section.

### First-apex and BL-marked return domains

The return-selection rule is part of the map domain, even when the native
flow, enabled guards, resets and physical parameters are identical. A trial
can complete its first directional-apex return while the BL policy refuses
the additional execution needed to establish the future touchdown mark.
Such a refusal before Newton iteration does not, by itself, establish a
physical endpoint or exclude a periodic solution selected by that mark.
This observation does not identify the two maps on a neighborhood or remove
any BL-policy requirement from final admission.

The 8 November first-apex acquisition used an explicitly unadmitted coupled
`[u4;E]` solve in the original registered D5 metric and predictor/base bounds
`.08/.12`. The final state was then checked by the unchanged BL-marked
nine-gate service, primitive-one check, complete BL mark and two independent
plain fine returns. This establishes numerical pointwise agreement at that
state; it is neither a neighborhood map-equality nor a C1/C2 claim. In owner
`b606ac45-a310-47ae-a2cf-bfdc626a1da4`, all 88 actual map entries completed,
and the admitted native PK point has `E=8.55180163522391`,
`T=6.92859624986274`, `vx=2.209804486155554`,
`y=6.110183701707304`, common `alpha=2.6546e-14` and
`omega=2.079910931170597`. The two fine full-closure norms are
`4.16556e-13` and `5.00933e-13`; their period differences are
`7.19425e-14` and `9.76996e-15`. The earlier nominal BL-only attempts
`987c76ee-6b0b-4d4f-b619-6448896f74be` and
`653e86cd-a886-4403-839b-b8e544ddd2d0` remain unadmitted. The
[source result](Retained_Evidence_v3.md#f01)
records this acquisition and its independent admission; it gives no B1
coverage, ordinary source edge, new-basin identity or global continuation
claim. Its temporary citation must be replaced by the accepted durable core
authority before retiring that source.

## Square periodic equations and the energy pivot

Let u have d independent physical section coordinates and let P be the
return selected for nearby nonperiodic trials. Write H for energy restricted
through the physical lift. Choose a fixed pivot j with `H_{u_j}!=0` on the
local chart. At prescribed E the square d-equation problem is

\[
F(u,E)=\big((P(u)-u)_{i\ne j},\ H(u)-E\big)=0.
\]

If H is preserved, `H(P(u))=H(u)`, and all other closure coordinates vanish,
the initial and returned states can differ only in coordinate j. Local
invertibility of H with respect to that coordinate forces this difference
to vanish near the reference solution. This is an implicit-function argument
on a neighborhood; a small reduced residual alone does not bound all full
closure errors. The shared service checks every nongauge continuous
component and contact mode after correction. The pivot must remain regular
for a corrector; crossing its boundary requires a declared new chart.

Free E and append one independent selector `c(u,E)=0`, giving d+1 unknowns
and d+1 equations. A signed amplitude or pseudo-arclength hyperplane belongs
inside that square solve. In scaled extended coordinates `w=(u,E)`,
pseudo-arclength imposes a specified hyperplane; it does not imply an exact
Euclidean distance from the preceding point. A sphere formulation instead
eliminates E as H(u), keeps d-1 closure equations and adds the declared
scaled sphere equation, as `SphereFamilyResidual_v3` does. Scaling, orientation
and local trust/adjacency conditions are registered numerical choices;
they establish neither physical acceptance nor ancestry by themselves.

### Numerical primitive-cycle scope

`PrimitiveCycleCheck_v3` checks integer covers through the declared MaxCover
(default eight) and complete state/contact histories without leg permutation.
The shared service additionally checks proper event-located apex recurrences
in the selected return. A detected
shorter closed cycle excludes a repeated cover. A passed finite search is
numerical primitive identity within this return domain and bound, not a
global theorem excluding every possible shorter period.

## Assumption A: regular itinerary neighborhood

There is an open neighborhood in independent physical section coordinates
on which the same finite eligible itinerary, marked return and mode closure
persist. Flows, domains, guards and resets are C^r, r>=1; every encountered
event and the selected section are transverse; geometry is regular and no
other earlier enabled guard intrudes. For simultaneous events, this assumption
applies only after an appropriate regular extension is established. Smoothness
on the synchrony submanifold alone is not enough for split-event directions.

## Proposition 2: local return regularity

Under A with isolated events, the marked return is C^r.

**Proof.** If `g(phi_q(t,x))=0` at a transverse event, the implicit-function
theorem gives a local C^r event time tau(x), with

\[
D\tau=-\frac{Dg\,D_x\varphi_q}{Dg\,f_q}.
\]

Compose the variable-time flow, reset and next mode, finitely many times;
apply the same argument to the terminal section time. Then compose chart
lifts, translation reduction and chart extraction. Each operation is C^r
on its stated open domain, so their composition is C^r. This derivation
uses no inverse reset.

At a cluster, feasible split itineraries can have different selection
derivatives. A continuous finite selection representation with sufficiently
smooth extensions yields a piecewise derivative, with its order cone;
zeroth-order compatibility must be checked first. Burden et al.'s result
requires event-selected vector fields with uniformly transverse event
functions and smooth extensions on an open common domain. A reset model on
different physical manifolds does not satisfy those assumptions merely by
using deterministic tie-breaking; an embedding or direct extension argument
is required. [Primary source, definitions 1–2 and theorem 3](https://arxiv.org/html/1407.1775v3).

## Proposition 3: fixed points and complete periodic executions

Assume A, a single-valued execution, translation equivariance, a consistent
mark and a cycle domain which selects the specified primitive return.
Fixed points of the translation-reduced marked map correspond to primitive
relative periodic executions in that domain.

**Proof.** A fixed point closes independent coordinates; the physical lift
reconstructs dependent rates, section/gauge close, and the policy checks mode,
events and auxiliary closure. The unreduced terminal state differs only by
ell in x. Autonomy and equivariance allow successive forward copies shifted
by ell, so the execution repeats relatively. The cycle-domain minimality
assumption excludes shorter complete returns. Conversely, a primitive relative
periodic execution meeting this mark returns after its declared primitive
cycle; subtracting its drift and extracting the same chart returns the
initial coordinates. This proves both directions without invertibility.

**Limitation.** One TD and LO per leg plus mode closure alone does not prove
minimality. `EventCycleReturnPolicy_v3` supplies a complete-event contract;
an independent primitive-period check remains necessary. If it selects an
iterate, fixed points also include repeated covers. Squaring a return map
turns a -1 multiplier into +1, so a repeated cover can create a false ordinary
branching signal.

## Proposition 4: actual symmetries and transported section actions

At arbitrary admissible p, independent BL/BR and FL/FR exchanges preserve
flows, domains, guards, resets and batch rules: paired parameters and hip
offsets coincide. These generate `C2 x C2`. Horizontal translation is a
continuous symmetry. The torso geometry generally excludes S4.

At l_com=.5, equal front/back stiffnesses and lengths, and
rsla_b=-rsla_f, the combined horizontal reflection/fore-hind swap is also a
symmetry: `x,dx,phi,dphi,alpha_i,dalpha_i` change sign and the front/back
labels exchange. Substitution in hip geometry, forces, torque, swing law,
guards and rate projection proves compatibility; compression and clearance
are preserved. For unequal parameters this is at most a mapping between
models, not a fixed-p symmetry. A pure fore/hind permutation is not assumed.
Time reversal has not been proved: noninvertible rate projection at TD makes
a global reversal inference invalid.
The stated reflection reverses signed drift, so it does not automatically
identify two families selected at positive forward flight-apex velocity.

**Proof of solution transport.** Apply a valid symmetry to each continuous
segment; equivariant fq satisfies the transformed ODE. Equivariant guards and
eligibility select the transformed event, and equivariant resets/batches give
the transformed post-state. Induction gives the whole admissible solution.

If a symmetry preserves a marked section and policy, uniqueness gives
`P*A_g=A_g*P`. Otherwise use the phase-transport chart map J_g, defined by
following the transformed solution to the corresponding marked occurrence.
Such a time-following map is not automatically invertible: resets can lose
information and physical section dimensions can change. The conjugacy
`P_g=J_g*P*J_g^{-1}` is permitted only after proving a differentiable local
inverse on matching physical tangent spaces. Alternatively, the actual
invertible system symmetry transports a section to its image directly;
conjugacy then uses that symmetry, with the transformed mark and policy.
Proving a coherent action on one chart additionally requires consistent
occurrence and phase composition; BL marking supplies no automatic global
equivariance.

For two sections joined by differentiable forward maps A and B with
consistent local return selection, `P_a=B o A` and `P_b=A o B`. At matching
cycle points their derivatives are `DB*DA` and `DA*DB`. Their nonzero spectra
agree with algebraic multiplicity, even for rectangular DA/DB; Sylvester's
identity `det(I+t*DB*DA)=det(I+t*DA*DB)` proves this assertion. Zero eigenvalues
and their multiplicities need not agree. This is spectral transport, not an
invertible phase-coordinate change, and it proves neither conjugacy nor
identical nonlinear branching structure across a dimension-changing reset.

Define spatiotemporal isotropy on the translation-reduced complete orbit by
`H={ (g,theta): g*zbar(t)=zbar(t+theta*T) for every t }`.
Pointwise spatial isotropy has theta zero; reversing symmetry is separate.
Equal TD timings do not establish full-state isotropy. Report symmetry loss
by subgroup inclusion up to conjugacy only after full-state/mode transport is
verified. Maximal isotropy does not imply a unique root family.

**PK/B application gate.** Kinematic PK synchronization means all four leg
angles, raw body-relative rates and modes agree over the full cycle; B means
both bilateral pairs agree. Both are fixed by the established
`C2(hind) x C2(fore)` action. Therefore PK-to-B does not lose that spatial
symmetry. Four equal leg signals can have an S4 permutation isotropy as
signals while the torso/hip dynamics has no S4 equivariance. Any claim of
dynamical symmetry breaking must identify another lost spatial,
spatiotemporal or reversing action and verify it on body states, modes,
guards, resets and the complete primitive trajectory. This remains an open
application condition; a pitchfork is not supplied by the gait names.

### Sampled trajectory reversal is a separate hypothesis

Let P exchange hind and fore leg pairs. The tested linear action J maps
`(x,dx,y,dy,phi,dphi)` to `(-x,dx,y,-dy,-phi,dphi)`, leg angles to
`-P*alpha`, rates to `P*dalpha` and modes to `P*q`. On a relative cycle the
tested identity is `x(T-t)=J*x(t)+Delta_x*e_x`, with physical one-sided
event limits exchanged. It preserves the signed contrast
`A=alpha_BL-alpha_FL`; it supplies no A-to-minus-A action or energy-evenness
assumption.

The [saved-cycle audit](Retained_Evidence_v3.md#f02)
checks two BG, two BE and one PK cycle with zero ODE maps. Sampled full-state
reversal defects are at most 2.71e-10, against empirical interpolation
coarsening variation up to 4.15e-10; physical atomic-cohort side-state
defects are at most 1.77e-10 and actual-state flow pullback defects at most
4.14e-11. All sampled paired modes agree. Actual TD rate jumps are at most
1.73e-10 and LO jumps at most 5.3e-13 in these samples. Zero-duration
intermediate scalar-reset modes are not physical one-sided cohort limits.

These observations support an approximate **trajectory-level** reversing
relation. They do not prove a global hybrid action, an invariant zero-jump
family or reversibility of the rate projection. A reset can satisfy
`R(x*)=x*` while its derivative annihilates an independent incoming rate
direction; no local inverse follows. In particular J cannot supply the lost
symmetry required to call the signed daughter geometry a pitchfork.

### Conditional reflected half-trajectory acquisition

At the principal symmetric parameters the same involution J satisfies
`f(Jx,Jq)=-J*f(x,q)` on each regular mode domain. Hip offsets exchange
sign, leg lengths and guard values are permuted, horizontal acceleration
and pitch acceleration change sign, and vertical acceleration does not.
The native stance-rate projection is equivariant. These identities concern
the continuous equations and geometry; TD projection still has no general
inverse.

**Conditional construction.** Suppose an actual native prefix starts in
the fixed set of J in all-stance, ends at its first proper downward
all-flight apex in the corresponding translated fixed set, and contains
only outgoing LO cohorts. Assume its LO projections leave the physical
state unchanged, its reflected domain/guard crossings are regular and
first-eligible, and each mirrored incoming TD already satisfies its native
rate projection. Reflecting and reversing the prefix then constructs a
relative periodic *physical path*: flow equivariance gives each continuous
piece; the inactive LO and mirrored TD projections give the event joins;
the endpoint fixed sets give the apex join and final translated state.
Its period is twice the prefix duration. Canonical forward execution,
essential detector-memory closure and primitivity remain separate checks.
This is a conditional path construction, not a global hybrid inverse or
an existence theorem for the endpoint equations.

In the bilateral subspace an all-stance fixed-set start can be written
`x=dy=phi=0`, `alpha_H=a`, `alpha_F=-a`, `dphi=b`,
`dx=v`, `y=h`, with rates supplied by the **native constraint projection**.
For the principal vector, the common projected angular rate is

\[
\omega=-b-\frac{v\cos^2 a}{h}
       +\frac{b\sin a\cos a}{2h},\qquad
\ddot y=40(\cos a-h)-1.
\]

Require positive regular stance lengths, strict compression/orientation,
and positive initial vertical acceleration. At fixed a, the three unknowns
`(v,h,b)` may be tested against the three apex conditions
`phi=0`, `alpha_H+alpha_F=0`, `omega_H-omega_F=0`.
An invalid prefix or an intervening TD is an invalid residual sample,
not a value to bridge by interpolation or a finite penalty.
For nonzero pitch rate, full native swing dynamics include hip-offset
terms proportional to `b^2*cos(alpha)`; the common-pronk harmonic shortcut
`alpha''=-20*alpha` is inapplicable.

This is an additional predictor method. It excludes asymmetric cycles
outside the fixed-set class and cannot replace the broader BG/BE search.
Every nominee still requires the public full-cycle nine gates, actual M6,
both canonical fine replays, phase and primitive-flight identification.
No ordinary continuation edge, legacy identity, attachment, normal unit
multiplier or pitchfork follows from the three endpoint equations.

## Proposition 5: independent local branching

For a centered parent family `F(0,mu)=0`, suppose F is C^2 on an open
neighborhood in independent residual coordinates. Let `L=D_u F(0,mu*)` be
Fredholm index zero with one-dimensional kernel span(v) and cokernel, and
require `D_mu,u F*v` outside Range(L). Then a nontrivial local solution curve
exists with leading state direction v. These are a sufficient, deliberately
strong regularity version of the centered Crandall–Rabinowitz hypotheses;
their theorem 1.7 has more specific partial-derivative requirements.
[Original paper, theorem 1.7](https://jxshix.people.wm.edu/2013-taiwan/crandall-rabinowitz-1971-JFA.pdf).

**Proof sketch.** Split u=a*v+w using a kernel complement and split the
codomain into range and cokernel. The range equation determines w(a,mu)
by the implicit-function theorem. Dividing the scalar cokernel equation by
a extends at a=0; transversality makes its derivative in mu nonzero. A second
implicit-function argument gives mu(a) and w(a,mu(a)).

A pitchfork needs more: an involution acting by a->-a on the critical sector,
compatible residual equivariance, and sufficient higher regularity with
nonzero coefficients in `a*(c*(mu-mu*)+d*a^2+...)`. c*d nonzero gives the
quadratic parameter-amplitude scaling and the two reflected daughters.
A +1 multiplier alone verifies none of these coefficients or regularity
hypotheses. At event-order boundaries, a C^2 extension in the daughter
directions must be proved, or the result remains a nonsmooth candidate.

For an original residual `R(u,mu)` and parent `u_PK(mu)`, centering means
`F(v,mu)=R(u_PK(mu)+v,mu)`. In a fixed chart, at the critical point,

\[
\partial_\mu[D_vF(0,\mu)]v_c
=R_{uu}[u_{PK}'(\mu),v_c]+R_{u\mu}v_c.
\]

The scalar transversality test is w applied to this total derivative, for
an independently normalized cokernel vector w. Differentiating at a frozen
parent omits the first term and can give the wrong crossing test. If the
critical vector varies with mu, its derivative contributes `L*v_c'`, which
w annihilates at the critical point. Parent-family tangent removal and energy
reduction must use their actual physical bases, not deletion of a chosen
number of eigenvalues near one.

**Residual-fold criterion, distinct from Proposition 5.** For a square
residual F(u,mu), a simple solution-set fold needs corank one of `F_u`,
`a=w'*F_mu!=0` and `b=w'*F_uu[v,v]/2!=0`. The state null vector v and
residual cokernel vector w live in different coordinate spaces; normalize
them independently. `w'*v` need not be nonzero. For
`F=(u2,mu+u1^2)`, v=e1, w=e2, a=b=1 and `w'*v=0`: this is a regular
solution-set fold. For `F=(u1^2-mu,u2^2-mu)` at zero, corank is two;
selected nonzero a,b do not establish a simple fold. Scaled singular values
must resolve exactly one null direction against matrix uncertainty and a
resolved second-smallest singular gap. Multiple step sizes and independent
integration settings must resolve a and b against their uncertainty. These
are numerical diagnostics unless validated bounds are supplied; neither
example by itself makes a dynamical spectral claim.

For a multi-dimensional critical space K, the same range reduction leaves
an equation `Psi(a,mu)=0` in K with its induced group representation.
Decompose into symmetry sectors and evaluate its nonlinear coefficients;
one-dimensional simple-branch conditions do not apply to the entire K.
Restricting to a fixed-point sector is justified only if the residual/map
actually preserve it and the restricted kernel/cokernel satisfy the theorem.
The protected P1 reference reports three tangent-free b/f/h critical modes;
six corrected historical rays are numerical evidence in that model, not an
automatic simple-eigenvalue theorem or autonomous v3 discovery.

## Linearization and structural neutral directions

For an isolated transverse autonomous reset event, varying its event time
and comparing perturbed executions at a common post-event time yields

\[
S=DR+\frac{(f^+-DR f^-)n^T}{n^T f^-},\qquad n=\nabla g.
\]

This assumes differentiable guards/resets, transversality and a stable local
event sequence; the reset Jacobian alone misses timing sensitivity.
[Kong et al., sections III-A–III-C](https://arxiv.org/html/2306.06862v3).

Compose flow variational matrices and saltations in chronological order.
Apply the terminal section correction
`PiSigma=I-f*nSigma'/(nSigma'*f)` once, followed by the actual translation
gauge and physical coordinate extraction. Inject initial perturbations using
the derivative B of the physical lift. If event times have already been
redetected in a finite difference of the return map, do not apply a second
timing correction. Physical mode dimensions can change across events;
ambient variational extensions must ultimately restrict to physical tangent
spaces, not be interpreted as independent stored-rate directions.

For regular augmented shooting guard equations H(x,tau)=0,
`D_x tau=-H_tau^{-1}H_x` and
`D_x F_eff=F_x-F_tau H_tau^{-1}H_x`. Use that same lift for critical directions.
Eigenvalues of the joint shooting residual Jacobian are not Floquet multipliers.

When `E(P(u))=E(u)` and DE is nonzero, differentiating gives
`DE*DP=DE`: energy supplies a structural left unit eigenvector. A differentiable
fixed-p family of fixed points also has `DP*u_s=u_s`; varying p adds a P_p
term and does not automatically create a state-only right neutral vector.
Phase and horizontal translation are removed by the section and gauge.
On a fixed-energy chart, remove one coordinate and one dependent closure
equation using rank, rather than append an energy equation to redundant
periodicity equations. Never remove a chosen number of eigenvalues nearest 1.

At clusters retain each feasible cone-dependent selection derivative if
continuity and piecewise regularity hold. Commuting instantaneous resets alone
do not show equality of flow/time-sensitivity products or C^2 smoothness.
Separate selection spectra alone do not establish stability of a sequence of
cone transitions; a common contraction norm is a sufficient alternative.

### Paired bounding perturbations at simultaneous PK contact

Within the invariant fixed-point subspace of the bilateral exchanges,
BL=BR and FL=FR in angles, rates and modes. Equal-pair invariance follows
from matched leg parameters/hip offsets, identical guard equations and
pairwise rate resets. Analyze this physical subspace before considering
ambient leg-splitting perturbations. Its relevant split orders are
fore-pair-first and hind-pair-first, with each pair retained as an atomic
cohort. An order cone contains directions for which all intermediate modes
and reset states remain admissible. A failed inadmissible ambient stencil
does not refute a derivative within a feasible paired cone.

For each feasible order: (1) establish that split executions converge at
zeroth order to the declared PK batch execution, (2) differentiate event
times with their actual pre-event fields and guard slopes, (3) compose the
corresponding physical flow/lift/reset saltations and terminal section map,
and (4) compare matrix actions on the same paired tangent directions under
step and integration refinement. Pair resets commute at the same state
because they change different rates. Intermediate fields, event-time
sensitivities and domain dimensions still differ, so this commutation does
not prove equal products. Coincident one-sided directional derivatives,
a common Frechet derivative, and a C2 neighborhood sufficient for branching
are three separate claims. The last requires additional regularity control.
If an admissible cone lacks a common smooth extension, retain an event-order
branching hypothesis and test attachment numerically without a smooth
branching-theorem claim.

### Conditional native zero-force cohort proposition

This is stronger than commuting resets alone. Let `I_i` be the two stored
coordinates `(alpha_i,dalpha_i)` of leg i and let B denote torso coordinates.
Assume regular geometry, the infinitesimal-leg model above, and an exact
simultaneous cohort of distinct legs on their zero-compression guards.
Every event is transverse in its appropriate pre-event mode. Use the native
smooth mode/reset extensions and, ultimately, physical chart tangent inputs.

**Proposition (instantaneous products).** Write `A_i=S_i-I` for the saltation
of leg i. On this exact cohort A_i has rows only in I_i and columns only in
`B union I_i`; it is unchanged when another cohort leg's rate-only reset has
already occurred. For distinct i,j, `A_i A_j=0`. Consequently every scalar
ordering of this cohort has the same instantaneous product

\[
\prod_{i\text{ in any order}}S_i=I+\sum_i A_i.
\]

**Proof from the implemented model.** At `L_i=l0_i`, toggling contact i adds
or removes zero axial force and zero torso torque. Body velocities are
unchanged by its reset. Thus torso flow values agree before/after that reset.
Other swing accelerations depend on torso forces/acceleration and their own
leg geometry; other stance rates/accelerations depend on torso variables and
their own leg, including the hind formula's own stored-rate square. None
depends on another leg's angular rate. Therefore `f+ - DR_i f-` has rows only
in I_i. The reset Jacobian differs from identity only in rate_i's row and has
torso/own-leg columns; the guard gradient has only y, phi and alpha_i columns.
The saltation formula gives the stated support for A_i. Another leg's reset
changes neither these arguments nor the zero-force torso field, so S_i is
unchanged across it. A_j maps into I_j, which A_i annihilates, proving the
zero cross products and the product identity. This proof uses forward
extensions, never an inverse reset. Its ambient matrices must be restricted
through the initial/final physical tangent charts before spectral use.

**Conditional first-derivative consequence.** Require a finite persistent
itinerary, transverse ordinary guards/section, viable strict domain entry,
regular geometry, complete execution memory, and exclusion of competing
roots and changes of the BL mark. Successive event-time implicit-function
equations then define finitely many smooth event-selected extensions near
the cohort. A signed inter-event duration outside a physical order cone is
used only for this mathematical extension; no such trajectory is accepted
by the production simulator. Reset commutation supplies the common value,
and the stronger saltation identity supplies the common first derivative.
Every nearby admissible execution must belong to this finite selection set;
infeasible combinatorial orders need not actually execute.

The first-order remainder need not be an additional unexplained assumption.
If finitely many C1 extensions `F_j` have `F_j(x0)=y0` and `DF_j(x0)=A`, and
the actual physical map selects one of them, then

\[
\frac{\|F(x)-y_0-A(x-x_0)\|}{\|x-x_0\|}
\leq\max_j\frac{\|F_j(x)-F_j(x_0)-DF_j(x_0)(x-x_0)\|}{\|x-x_0\|}
\longrightarrow0.
\]

Thus it has the common Frechet derivative at x0. C1 on a neighborhood also
requires persistent selection coverage and continuous matching at every
switching surface. The zero-force support argument applies pointwise at
regular same-kind coincidences, conditionally providing that matching.
Numerical products at one state alone do not establish these hypotheses.
No C2 conclusion follows; delayed force activation can produce positive-part
quadratic terms unless their actual coefficients cancel.

This is a statement about the ideal first-directed-root model using the
native vector fields, guards and resets. At fixed numerical simultaneous
batching tolerance, the literal detector algorithm can have a different
small-perturbation derivative. Numerical directional comparisons must stay
resolved above that floor, with source/guard/integration checks. The
variational calculation approximates the ideal physical derivative; no
exact Frechet differentiability of every finite-tolerance execution branch
or tolerance weakening is asserted.

**Numerical evidence retained from 6 November, not proof.**
`PKSaltationOrderAudit_v3` uses exact analytical guard gradients, multistep
native reset differences and native flow values at the admitted energy-matched
PK source for the A=.10 B sample. It evaluates all 24 scalar reset orders at
both TD and LO without ODE maps. The
[complete receipt](../Audits_v3/Theory_20261106/PKSaltationOrderAudit_A010_Complete_v3.mat)
retains every matrix, mixed-mode observation, support/cross-product check,
source hash and audit protocol text. Observed product spreads were at most
`2.181e-9`, reset-step changes at most `2.014e-9`, and row/column support
defects at most `6.814e-10`; guard residuals were at most `1.111e-16`.
These are ordinary floating-point observations on one parent, not validated
bounds, feasible-cone coverage, common C1 on a neighborhood, or a return
derivative/Floquet certificate.

### Conditional normal quotient at a flight PK section

At the principal parameters the exact synchronized zero-pitch pronk
**manifold** inside the bilateral flight section has dimension four; its
regular fixed-energy intersection has dimension three. This manifold
tangent is distinct from the one-dimensional family of periodic PK roots
as energy varies. Define on the seven-dimensional physical energy-leaf
tangent L

\[
C\delta x=(\delta\phi,\delta\dot\phi,
\delta\overline\alpha_H-\delta\overline\alpha_F,
\delta\overline{\dot\alpha}_H-\delta\overline{\dot\alpha}_F)^T.
\]

**Linear-algebra proposition.** Assume a common return derivative A on L
exists, C has rank four there, and the marked return preserves the pronk
manifold, hence `A ker(C) subset ker(C)`. For any right inverse
`B:R^4 -> L` with `C B=I`, the normal quotient matrix is `N=C A B` and is
independent of B. Indeed, two representatives differ by a vector in ker C,
whose image under A is annihilated by C. In a basis consisting of ker C and
a right inverse, A is block upper triangular, so its characteristic
polynomial factors into the three-dimensional parent-manifold block and
the four-dimensional quotient block, including zero eigenvalues. This is
not a claim that the chosen odd complement itself is invariant.

At the flight PK state the existing raw directions
`[e_phi,e_dphi,half hind-minus-fore angles,half hind-minus-fore rates]`
satisfy `C B=I` and `DH B=0`. The fixed-energy nonlinear lifts used by
`PKBoundingSectorAudit_v3` have these derivatives. Thus its projected4 has
the normalization of a **conditional quotient acquisition**, provided the
common-derivative and parent-return hypotheses are established. The current
floating-point directional match alone does not establish them. Native
bilateral8 and actual `ker(DE)` energy7 spectra remain separate required
outputs; unrestricted physical12 is a different required campaign calculation.
Grounded sections can have different physical dimensions and require a new
chart/rank analysis. C2, a transverse unit crossing, kernel/cokernel
simplicity, nonlinear coefficients and daughter attachment remain additional
application gates. No S4-equivariance or pitchfork is inferred.

### Resumed principal application, 7 November 2026

The [new common-derivative audit](Retained_Audit_Texts_v3.md#audit-11)
uses analytical native reset derivatives, physical rectangular tangent
transport and complete return variational compositions. In common-time LR
coordinates the mode dimensions are 10,9,8 through TD and 8,9,10 through LO.
Writing `B_q=D(retract_q) E_q` and `L_q B_q=I`, each physical factor is
`L_qplus S B_q`; no inverse of a rank-losing reset is used. All four paired
TD/LO selections agree at numerical resolution, with explicit witnesses for
the four strict fixed-energy cones. A separate full-physical calculation
rebuilds all scalar factors and 14-to-10/reverse chart transports, comparing
all 576 TD/LO order products. It does not assume all those orders feasible.
Application remains ordinary numerical evidence for the stated guard,
geometry, memory and finite-selection hypotheses, not validated bounds.

Along the exact pronk parent, the same synchronous selected composition is
smooth in its regular coordinates. If its fixed-energy root Jacobian is
nonsingular, the parent `u_PK(E)` and its selected derivative matrix can be
smooth along E even while ambient C2 remains open. Recorrecting each parent
before evaluating its derivative therefore measures the total centered-parent
variation, including `u_PK'(E)`; no frozen-state parameter derivative is used.

Fresh PSS nine-gate and plain fine2 controls now give a numerical restricted
normal crossing bracket
`[18.27075327507,18.27075527507]`. The endpoint signals exceed the recorded
empirical sensitivity allowances by factors above 11.7. At the nominal
center `E=18.27075427507`, the computed normal multiplier is about
`1.000000000064`. These are ordinary numerical localization results, not an
exact unit root or validated critical enclosure. Every LR8/energy7 and
full physical12/energy11 value is retained. The energy11 has three near-one
directions, including the two bilateral-pair difference subspaces; neither
full corank one nor an exact corank-three statement is established.

The subsequent [five-parent full-physical audit](Retained_Audit_Texts_v3.md#audit-09)
reuses the actual native smooth fundamental matrices while rebuilding all
scalar-event factors. Both pair-antisymmetric multipliers vary along the
corrected parent: at center minus/plus `1e-5`, their values are approximately
`.999999874655` and `1.000000125491`. Both also change sign about one across
the actual `2e-6` bracket under the measured block sensitivity. Their 2x2
left/right eigenvalue condition numbers are about `1.0381`; empirical
first-order allowances are `1.49e-12` to `3.88e-12`. The whole energy11 matrix
setting variation remains separately about `1.90e-8`. These are different
quantities, and neither is a validated enclosure. The sampled H/F values
cannot be treated as constant structural neutral modes. The following
conditional identity explains H/F agreement; coincidence with the separate
LR critical condition remains open.

For an exact zero-pitch synchronized principal parent satisfying the stated
physical-chart, transverse-event, memory and finite-selection hypotheses,
opposite perturbations within either equal-hip pair cancel its first-order
torso force and torque. The torso variation stays zero. Flight then has the
exact oscillator matrix `F(t)` at frequency `sqrt(20)`, and stance has the
one-dimensional fixed-foot transport `p(t)=cos(alpha(t))^2/y(t)`.
Individual native TD saltation erases the incoming rate column but retains
the possibly nonunit jump factor `c_TD`. Native LO transport gives `u_LO`.
The restricted return is
`M_pair=F(T-t_LO)*u_LO*(p_LO/p_TD)*c_TD*[1,0]*F(t_TD)`.
It has rank at most one. Each factor agrees for hind and fore under these
restricted hypotheses, so their two blocks are equal by natural basis
identification. This is a conditional local linear identity, not a global
fore/hind or S4 symmetry. It implies at least two independent unit directions
if an exact pair-unit root exists, without proving such a root at the sampled
energies. The [derivation and native conformance](Retained_Audit_Texts_v3.md#audit-06)
retain nonzero TD jumps and reproduce all five three-profile full blocks
within `3.49e-12`, with zero new ODE integration. No LR root coincidence or
validated source/geometry bound is inferred.

The [literal legacy-anchor compatibility audit](Retained_Audit_Texts_v3.md#audit-05)
also separates two different recorded parents. The protected v2 multi-gait
critical CSV has `vx=4.43406193516227`, `E=10.8166840313874`,
`T=1.36459804638066` and `y=.986231408959873`; its all-flight native swing
clearances are about `-.01376859104`. An exact rational geometry bound
excludes every all-flight state within componentwise radius `.001` in y,
pitch and each angle: the uniform guard upper bound is exactly negative,
with display value about `-.0122665907435494`.
The shared first BG/BE column is also initially penetrating. No legacy
state was replayed or corrected for this audit. This algebraic domain
exclusion is not a periodic-root existence theorem or a global native-family
absence result. The fresh native attachment center instead has
`vx=5.80941669486788`, `E=18.2707542750700`, `T=2.67762634028100` and actual
nine-gate/fine2 admission. The literal saved v2 critical anchor cannot be
substituted for that native anchor. Historical correspondence and full
target-range coverage remain separate, unresolved questions.

Eleven fresh admitted/fine-replayed inward B samples reach both signs of
`A=mean(alpha_H)-mean(alpha_F)` down to `|A|=.000390625`. Each has an actual
equal-energy PK match, also independently admitted and fine-replayed. Their
distances decrease in one frozen metric. More strongly,
`[x_B-x_PK(actual E)]/A` converges from both signs to the full energy7
critical eigenvector, lifted to the physical 14-state chart. The lift
includes mean leg-rate and parent-coordinate components; no invariant odd
complement is assumed. The finest scaled direction errors are about
`7.70e-5` and decrease approximately by half under amplitude halving.
The [portable attachment packet](Retained_Authorities_v3.md#authority-04)
binds the actual admissions, canonical phases, original frames, matched
parents, critical bracket and full-vector comparisons. It supports opposite
signed arcs of a provisional local nonparent B curve meeting PK. Its PK
limit links are not ordinary regular continuation edges, and it claims
neither unique A=0 B correction nor global branch uniqueness. The measured
linear energy variation is retained; no A-to-minus-A dynamical symmetry,
S4-equivariant theorem or pitchfork is inferred.

Later independently corrected nonzero junction midpoints at
`A=±.0001953125` pass all nine gates, fine2 and the registered same-center
full-state chord and mean-speed secant checks. This additional finite
resolution evidence belongs to the separate coverage graph. It does not
change the immutable packet's typed limit links, prove a whole intervening
continuum, or establish a unique nonparent B root at `A=0`.

The [resumed endpoint audit](Retained_Audit_Texts_v3.md#audit-04)
also supplies numerical local-LR frontier evidence at BG
`A≈.659171416313,E≈22.6419822525` and BE
`A≈-.760521084451,E≈21.2561627061`. Four independently solved mathematical
boundary BVPs, finer full closure, stable rank/minimum transversality,
algebraic reset signs and systematic native neighboring-word tests support
the conditional obstruction argument below. The grazing BVP points remain
unadmitted. Finite sensitivity samples do not prove a uniform neighborhood,
validated endpoint, unrestricted asymmetric exclusion or historical-range
coverage. The full historical apex targets and the separate twenty-level
mean-speed naming contract remain unchanged; posture labels alone cannot
split a connected curve to force a preferred modal name.

The old-word rank8 argument concerns the primitive-one-return BL1 branch
and periods near its old period. It does not exclude a negative-unit or
higher-period branch: `I-DP` can be regular while `I-DP^2` is singular.
Where its uniform hypotheses hold, the strict negative-margin forward
obstruction is period-independent for those initial states; it does not
exclude positive-margin cycles with other return counts. The
[period-multiplicity supplement](Retained_Audit_Texts_v3.md#audit-03)
also scopes saved virtual old-word spectral diagnostics at the unadmitted
boundary points. No terminal all-period component is inferred.

### Additional native positive-unit source and selector

A second numerical positive-unit lead has been localized on the actual
higher-flight PK continuation route, rather than inferred from a family
filename or copied from the long-PK source above. Its center is an
independently admitted/fine2 PK parent at `E=25.81101822746344`. Actual
recorrected parents at center energy plus/minus `.001` retain the same
physical parameter, policy, mode and parent-correction metric. Across three
native variational profiles their selected multipliers are approximately
`.9958` and `1.0041`; the centered derivative, including motion of
the corrected parent, is `4.13044824`. The conservative empirical allowance
is about `.000124`, giving endpoint signal/allowance at least `32.7` under
the unchanged required factor10. The narrower plus/minus `.0001` packet
failed that factor and remains a negative control. These floating-point
allowances are not validated spectral enclosures.

The near-unit mode is matched to the actual energy7 matrix and lifted with
`B*Z` into the full physical14 coordinates, including parent-coordinate
components. It is not the old reference-aligned angle-contrast eigenvalue,
which is about `.42475` at this center. The acquisition selector `q`
annihilates the whole pronk tangent in the newly declared parent-derived
metric; the full lifted mode is retained in the predictor. Raw
`A=alpha_H-alpha_F` remains a separately measured observable. Neither an
even energy law in q nor a sign-to-G/E rule is imposed. The H/F pair modes
are about `.33033827`, but no full ambient simplicity or C2 branching
theorem is inferred. The [source-bound qualification packet](Retained_Authorities_v3.md#authority-41)
and its actual parent-lineage receipt retain the precise numerical scope.
One-return daughter acquisition is a separate experiment.

A subsequent [full physical operator audit](Retained_Authorities_v3.md#authority-05)
uses the retained full14 smooth transports and actual energy reduction,
without new ODE integration or Poincare maps. All 576 scalar-event selection
products agree within `5.33e-15`. The original-parent-metric energy11 matrix
variation is `5.72355e-7`; the largest selected smallest singular value of
`I-A` is `2.62085e-8`, while the next is about `.225563`. The selected
multiplier's separate full-operator empirical allowance is `1.05254e-4`.
All eleven energy-leaf values remain visible: approximately
`[-3.9875,-.0828,.99999518,.7777,.4247,.3303,.3303,0,0,0,0]`.
Thus this source has numerical full-physical positive-unit isolation,
unlike the extra near-unit pair modes at the earlier long-PK source. Four
near-zero directions are retained rather than deleted. The original
acquisition packet is unchanged; exact multiplicity, a common C1
neighborhood, C2, stability and a branching-theorem application remain
unvalidated. The saved audit records 391 native flow point calls and 888
reset API calls, separately from integrated-map counts.

Actual one-return acquisition has now produced three decreasing signed
samples per side, each independently passing all nine gates and fine2.
These six local samples have native posture labels BM1. The positive
sequence's reference-apex hind/fore angles are approximately
`(.00905515,.00248439)`, `(.00458060,.00129990)` and
`(.00230417,.00066503)`: both stay positive as q halves. This measured
mixed posture reflects the full mode's common leg-angle response; deleting
that response would change the predictor. Equal-actual-energy
parent matching is now complete, with six fresh independently qualified PK
parents. In the frozen full14 comparison metric, the positive sequence's
matched-parent distances are `[.0136542,.00692451,.00348781]` and absolute
direction errors are `[.0951751,.0490029,.0248725]`; the negative sequence
gives `[.0145185,.00713973,.00354156]` and
`[.107915,.0521812,.0256747]`. Each signed sequence also approaches the
critical parent and critical energy over these three samples, and passes
the preregistered smallest-sample relative-direction-error `<=.10` and
cosine `>=.995` checks.

The [two-sided local packet](Retained_Authorities_v3.md#authority-06)
supports opposite signed arcs of a provisional local nonparent B curve
meeting this PK source. The three paired opposite-sign energies differ by
about `.04461,.02227,.01113`, far above replay energy tolerances, excluding
paired phase aliases numerically. They are not counted as two families.
Typed local-limit observations remain separate from ordinary continuation
edges, and full14 comparisons retain parent-coordinate components. No even
energy law, unique local branch, exact limit, global component identity or
historical BG1/BE1 correspondence follows. These direct acquisitions are
separate evidence from the localized multiplier and conditional theorem.

### Conditional positive-unit accumulation without C2

Let the actual finite-dimensional energy-leaf return be jointly continuous
on one common closed physical ball times a parameter interval. Center its
continuous parent so that `P_E(0)=0`. Assume a Frechet parent derivative
`A(E)=DP_E(0)` exists and is continuous along that parent, with a simple real
multiplier crossing +1 and no other +1 value nearby. More directly, require
opposite signs of the regular endpoint determinants `det(I-A(E))` for
arbitrarily close brackets of the proposed critical energy.

Then nonparent fixed points accumulate at the critical parent. Otherwise a
smaller common ball and parameter interval would contain only the parent
zero of `F_E(v)=v-P_E(v)`, with no boundary zero. Homotopy invariance makes
its Brouwer degree constant, while the local degree at each regular
endpoint is `sign det(I-A(E))`, giving opposite signs. Frechet
differentiability at the regular endpoints suffices for this index formula;
no second-order expansion is used. The conclusion gives no offcritical
curve, side, scaling, uniqueness or stability: `P_mu(v)=(1+mu)*v` has
nonparent fixed points only at the critical parameter.

To identify the accumulating points as nonpronk, add local invariance of
the pronk submanifold and **uniform local uniqueness of its parent fixed
point** over the parameter interval. Joint C1 regularity of the restricted
residual with an invertible restricted derivative is sufficient. An
explicit weaker sufficient condition is
`||F_PK(z,E)-B(E)z|| <= eta*||z||` and
`sigma_min(B(E)) >= c > eta` on one common neighborhood. Nonsingularity and
continuity of the derivative only along the parent do not supply this
uniform remainder or uniqueness.

For a counterexample choose a smooth bump psi supported on `[-1,1]` with
`psi(0)=1`, and put
`G(z,mu)=z-2*z*psi((z-mu)/mu^2)` for nonzero small mu and `G(z,0)=z`.
This residual is jointly continuous and `G_z(0,mu)=1` for every mu. Yet its
center value is `G(mu,mu)=-mu`, while both bump edges have `G=z`, so
additional nonzero roots approach the parent. The return `P=z-G` therefore
has a uniformly nonsingular fixed-point residual derivative along its parent
without uniform parent-only uniqueness. The [degree review](Retained_Audit_Texts_v3.md#audit-14)
retains the precise conditional argument and gap. A common native physical
ball, exact critical crossing and uniform restricted uniqueness have not
been validated by the saved numerical spectra. The independently admitted
BM1 samples stand as numerical acquisitions, not theorem-certified roots.

### Completed finite mean-speed audit

The final retained B1 graph has 163 qualified points, 160 explicitly
qualified ordinary numerical edges and two separately typed PK limit links.
It combines 33 already qualified anchors, 49 fresh anchor representatives
and 81 newly admitted midpoint samples. Every final row has both fine
replays. The earlier all-81-job snapshot retains 49 original anchor
final-fine flags as unverified; the new representative identities do not
retroactively change those old flags. All final public rows were read back;
three representative orbits were also selected and animated in the existing
GUI. Its scientific point projections and earned edges are retained in
the [P1 master](../P1_Single_Flight_Phase_Continua/Pieces/B1/C1_B1graph_10_20_2.mat),
whose later publications preserve that original prefix. The raw graph
container was retired under the recorded scientific projection contract.
The retained graph describes finite numerical paths, without certifying a
continuum or full historical coverage.

The independently registered twenty-level mean-speed audit on that graph
is complete: 31 new nonlinear corrections and two qualified reuses give
33 intersections. Voting is by level, including every resolved intersection
at that level, not by a majority over the 33 roots. The result is one BE1
level, six BG1 levels and thirteen MULTIVALUED levels, so the component's
modal name is MULTIVALUED and the canonical-name qualification is false.
The [retained modal authority](Retained_Evidence_v3.md#f05)
at `capsule.relations.mean_authority` binds the fixed level registration
and source graph. The [coverage custody](Retained_Evidence_v3.md#f06)
states which repeated sample containers and correction tapes were retired.
This result neither
substitutes mean speed for the requested apex-speed levels nor resolves
historical BG/BE correspondence.

### Original apex-speed targets: partial corrected intersections

The final graph's matched reference-flight apex speeds span approximately
`[5.78059136534014,6.53287184737365]`; its separate signed mean speeds span
`[5.7539464694911,6.5068661260841]`. The original forty-row target ledger
retains both complete historical intervals. Only level 3 of each original
twenty-level grid lies in this graph's sampled apex span. Enumerating all
160 ordinary edges, excluding the two typed limit links, gives two
intersections at each of these levels:

| Original target grid | Reference-apex target | Native BE1 intersection energy | Native BG1 intersection energy |
| --- | ---: | ---: | ---: |
| BG, level 3 | 5.8925624267525301 | 18.72780645358317 | 18.74615385 |
| BE, level 3 | 6.1011341355917885 | 19.94749596 | 19.96684764 |

All four representatives pass the nine gates and both fresh fine replays.
Two are new nonlinear roots; two are freshly replayed representatives of
known geometrical roots. The [final ledger and audit](Retained_Audit_Texts_v3.md#audit-01)
retain 153 new completed maps and all original source identities. Both
native posture intersections are retained for each historical grid; a grid
name does not filter the physical roots. Thirty-eight target rows remain
open, and historical family correspondence remains unresolved. Neither the
finite edge enumeration nor the graph's sampled span proves global absence
outside this graph.

### Negative-unit sources and period-two acquisition

Separate principal PK routes have numerical negative-unit candidates at
`E=6.47024764388819` (long PK) and `E=14.0582777111532` (higher-flight PK).
Actual centers and centered neighboring parents pass the shared nine gates
and fine2 before native three-profile differentiation. Full physical12 and
energy11 calculations retain all modes and numerically isolate the selected
negative-unit value; companion values near `-.9682` and `-.9488` remain
visible. The [long](Retained_Audit_Texts_v3.md#audit-08)
and [higher-flight](Retained_Audit_Texts_v3.md#audit-07)
receipts retain empirical matrix variation, singular gaps, independently
normalized null vectors, conditioning and centered-parent sensitivities.
They do not establish exact critical parameters, ambient C2 or a smooth
flip theorem.

A weaker conditional statement needs no C2 assumption. Suppose an actual
energy-leaf return and its centered second iterate are jointly continuous
on a common ball times a parameter interval, the Frechet state derivative
exists and varies continuously along its fixed parent, a simple real
multiplier crosses -1 with no other eigenvalue at +/-1, and the parent is
uniformly the only nearby period-one point. Then nonparent least-period-two
points accumulate at the critical parent. Otherwise a common ball contains
only the parent second-iterate zero, and homotopy invariance fixes its
Brouwer degree. The endpoint local degrees are `sign det(I-DP^2)` and have
opposite signs, a contradiction. The [complete statement and proof](Retained_Audit_Texts_v3.md#audit-12)
make the common physical domain and derivative hypotheses explicit.
Accumulation may occur only at the critical parameter: the linear map
`P_mu(v)=-(1+mu)*v` is a counterexample to any claimed offcritical curve.
No side, smooth branch, amplitude law or stability follows. The campaign's
numerical sources do not validate all application hypotheses.

The native experimental corrector instead solves nine square free-energy
equations in `[u8;E]`, with the signed selector inside the system and the
actual full energy7 lift as predictor. It clones the complete parent policy,
changing only the BL touchdown count from one to two. Equality of this
selected return with composition of two parent returns requires compatible
intermediate phase, mode, selection and memory. Shared primitive identity,
two physical flights and both plain fine replays remain mandatory. The
long-parent sequence now contains four admitted positive-selector samples
and three independently admitted negative-selector representatives, each
with all nine gates and both fine replays. Actual one-return transport and
complete two-profile event-side trajectory comparisons identify three
positive/negative pairs as alternate phases of the same cycles. Their
BG2/BE2 point labels therefore do not define two physical families.
Energy is free: no even or quadratic amplitude law is imposed. With the
additional hypotheses of joint C1 neighborhood regularity and alignment
with the simple critical mode with nonzero selector, the transported
selector is `-a+o(a)`, not necessarily `-a+O(a^2)`. This refinement does not
follow from the weaker degree hypotheses alone.

The [full physical attachment packet](Retained_Authorities_v3.md#authority-07)
compares all seven representatives with independently admitted PK parents
at their actual native energies, in the same all-flight `dy=0` chart and
the frozen full14 metric. The positive sequence decreases from selector
`.00551807513429` to `.00137951878357`, with scaled parent separation
`.0134127` to `.00339031` and relative critical-direction error `.0261996`
to `.00678793`. The negative sequence decreases in magnitude from
`.00530790123634` to `.00136600918025`, with separation `.0133105` to
`.00338373` and direction error `.0277948` to `.00689039`. The direction
comparison includes parent-coordinate components of the full energy7
critical lift. The half-amplitude negative representative has its own
actual-energy parent correction; first/quarter phase energy differences
are retained rather than rounded to equality. These finite observations
support a local PK-to-period-two attachment numerically. Typed limit links
are not ordinary continuation edges, and neither exact existence, unique
local branching, ambient C2, nor historical BG1/BE1 correspondence follows.
The measured energy-offset/selector-squared ratios remain empirical data;
they are not an imposed or proved quadratic law.

The [higher-flight local packet](Retained_Authorities_v3.md#authority-08)
independently retains three decreasing positive samples, three fresh
negative phase representatives, their own actual-energy PK matches and
complete two-profile P1 phase identities. Positive full14 distances decrease
`.0142012 -> .00704698 -> .00351057`, and negative distances
`.0142885 -> .00706843 -> .00351588`; relative critical-direction errors
also decrease on each side. This second localized route supports the same
finite numerical attachment criteria. Its registered selector and metric
are its own; comparison with the long-PK route does not establish a common
global component or distinct global components. The nominal critical
energy remains `14.0582777111532`, without a validated critical enclosure.

### Native coincidence selectors and corrected period-two seams

An event-order swap alone does not terminate a physical family. On a smooth
common prefix with two isolated transverse guard roots, let `g_H,g_F` be
the scalar guard functions, `s_i=Dg_i f` their own nonzero Lie slopes, and
evaluate

`rho = g_F/s_F - g_H/s_H`

at the earliest of the two roots, before either reset. On an exact
bilateral pair this selector vanishes exactly at coincidence. At
coincidence, differentiating the ratios gives
`D h = Dg_F/s_F-Dg_H/s_H`, hence `D h f=0`. The first-order dependence on
the Lipschitz earliest-root time cancels, leaving
`D rho=(Dg_F/s_F-Dg_H/s_H)*Phi` for the smooth-prefix state transport Phi.
This conditional selector derivative does not establish C1 of the complete
return, C2, or differentiability of the finite-tolerance detector. A
second-order comparison with the actual root-time gap requires additional
time regularity. The [selector lemma](Retained_Audit_Texts_v3.md#audit-10)
states these assumptions explicitly. A batched recorded time gap of zero
alone is not its evidence.

Three actual coupled nine-equation corrections now pass all nine shared
gates and both fine returns with principal parameters and primitive two
flights: the long-route second-hop LO coincidence at
`E=6.7061906174834`, its first-hop TD coincidence at
`E=7.3519274485921`, and the higher-route first-hop LO coincidence at
`E=14.0737586037231`. Each uses actual admitted bracketing endpoints,
its original registered scale/frame, every relevant own-guard slope and
the native pre/post-reset states. Raw guard and own-slope proxy defects,
not only batched timestamps, resolve coincidence numerically. These are
qualified physical cycles; their existence does not automatically upgrade
all event-order overlaps to ordinary continuation edges or prove a common
neighborhood derivative. Their retained sources are
[long LO](Retained_Evidence_v3.md#f07),
[long TD](Retained_Evidence_v3.md#f08), and
[higher LO](Retained_Evidence_v3.md#f09).

At the long TD cycle, the nine-by-nine *correction* Jacobian has now been
resolved over two finite-difference steps and two fine integration profiles;
it is not a Floquet matrix. The scalar energy column is independently
verified analytically. The four scaled minimum singular values are about
`.10415`, but the observed absolute scaled matrix spread is `.04318`.
The registered ten-times-spread rank qualification therefore fails.
Neither certified rank9 nor a fold/corank claim follows; physical cycle
qualification is unchanged. Targeted finer-column diagnostics are a
separate investigation, retaining the original matrices and rule.

That subsequent [targeted calculation](Retained_Authorities_v3.md#authority-19)
completed 126/126 actual maps, with all six selected-column tasks reliable.
Only independent-coordinate columns `[2,4,3]` were recomputed at relative
steps `[1e-5,5e-6]` in both fine profiles; every other retained column is
byte-identical, including its original four-way variation. The four new
mixed-grid minimum singular values are `.1041587` to `.1041608`, and the
new-grid empirical spread is `.00140419`, so that grid passes the unchanged
ten-times-spread rule. The original grid still fails, as does the combined
all-eight-matrix spread `.0574126`. These are separately reported numerical
observations. No old data were discarded, no step-convergence order or
validated derivative bound was assumed, and no certified whole-return C1,
rank or Floquet conclusion is inferred from fine-grid agreement alone.

### Post-touchdown viability and physical boundaries

At zero compression with downward orientation, projection gives

\[
\dot L^+=v_{H,y}\cos\theta-v_{H,x}\sin\theta,
\qquad \dot g^+=\cos\theta\,\dot L^+.
\]

Incoming `gdot_minus<0` contains the independent swing rate and does not
imply `Ldot_plus<=0`. If `Ldot_plus>0` strictly at an exact TD root, then
`L(t)>l0` for sufficiently small positive time: no positive-duration
compressive stance follows that reset. Equality requires higher-order
analysis. A small tolerated root-location error and a true outward reset
must be separated using localized roots, physical margins and integration
refinement. Do not repair an outward reset by skipping the first contact,
adding an instantaneous TD-to-LO rule or admitting tension; each changes the
declared model.

Expected endpoint guard zeros occur on every valid cycle. A boundary claim
needs the relevant open-interval clearance/compression extrema, oriented
slopes, post-reset viability or singular geometry, with an admitted interior
sequence, a localized bracket and neighboring-chart checks. Energy-pivot
loss, strict BL/apex coincidence, flight-count change, velocity fold and
event-word chart failure are local chart/recovery events until a separate
physical endpoint is demonstrated.

### Source-bound higher-PK activation limit

The actual higher-PK route has independently admitted positive-margin
parents down to swing-clearance margin `3e-6`. A separate exact-pronk
old-word mathematical BVP localizes a zero-margin diagnostic at
`E≈26.3442968346403`, with fine full13 defects below `1.1e-13`.
It is unadmitted: the BVP neither runs the ordinary first-root map through
the proposed boundary nor suppresses guards to obtain a physical cycle.
The selected feature is the proper interior minimum ordinal2/full-circle
ordinal5; it must not be called the first whole-cycle minimum.

A nearby negative-margin old-word BVP at `m=-3e-6` remains mathematically
closed. Actual all-guard forward execution instead activates a new early
TD, then LO, then a later TD with positive outward post-reset radial rate
about `6.4054`. Two finer MaxStep profiles reproduce the event chronology;
the later native constraint-rate integration failure is retained as its
own cause, not renamed a tensile-stance error. A finite reset-rate jump at
zero margin alone proves neither a discontinuity of the complete return
nor terminality. The [source-bound activation note](Retained_Audit_Texts_v3.md#audit-02)
separates the admitted interior sequence, unadmitted boundary and
negative-margin mathematical diagnostics, actual forward trace, and open
neighborhood/endpoint questions. No global absence or complete higher-PK
endpoint certificate is inferred.

### Conditional one-stance pronk speed-period bound

For the exact principal zero-pitch synchronized pronk, assume positive
torso height, compressive contact, one common all-four stance episode per
cycle, and forward flight-apex velocity `v_a > sqrt(40)`. All four fixed
feet then have the same horizontal hip-foot displacement z, with
`r=sqrt(z^2+y^2)<=1`. The native total spring force obeys
`|F_x|<=40(1-|z|)` and `F_x` has the sign of z. Before z reaches zero,
horizontal work loss is at most 20, so `vx^2>=v_a^2-40>0`; afterward the
horizontal spring work is nonnegative. This also justifies monotone z.
Maximizing the vertical force at each fixed z gives the supremum

\[
F_y\le40(1-|z|^{2/3})^{3/2},\qquad
\int_{-1}^{1}40(1-|z|^{2/3})^{3/2}\,dz=15\pi/2.
\]

At z=0 the supremum is approached as y tends to zero and is not an attained
positive-height maximum. Vertical velocity closure gives `integral F_y dt=T`
in the normalized units. Substitution of `dt=dz/vx` over the single stance
episode proves

\[
(v_a^2-40)T^2\le(15\pi/2)^2.
\]

The [complete native-law derivation](Retained_Audit_Texts_v3.md#audit-13)
states its hypotheses explicitly. This conditional bound concerns that
pronk class. It excludes neither bounding gaits nor multiple-episode
cycles, and does not reduce the registered historical velocity targets.

### Conditional local terminal frontier in a bounding chart

Fix the LR flight chart with eight section coordinates u and free energy E.
Let `F_old(u,E)` be seven independent old-word return closures plus H−E.
Let m(u) be an isolated unfired hind-pair stationary minimum before the first
actual contact. The following implication is restricted to this chart.

**Conditional proposition.** Assume a limiting zero of `F_old` with m=0,
a C1 extension of its old-word flow/reset composition, rank8 of `D F_old`,
and nonzero Dm on its one-dimensional tangent. Assume unique all-flight
initial mode/memory, a transverse section, a stationary minimum with
gtt>=a0>0 uniformly and
positive separation from other competing first-activation guards/features
on the registered initial-flight prefix, and admissibility of the
old-word side m>=0. For m<0 suppose the actual earliest hind-pair TD states
converge to one complete reset/execution-state limit, including relevant
guard memory, that is strictly compressive. Suppose the
subsequent finite native contact word persists with nonzero gaps, regular
geometry and transverse guards, and ends at a localized TD with a strict
outward post-reset radial rate. Then an open one-sided neighborhood m<0 is
physically inadmissible, and the regular old periodic curve has a local
terminal frontier at m=0 in this LR chart. It is an included endpoint only
if the limiting tangent trajectory belongs to the directed-event solution
convention. No instantaneous TD-to-LO repair is added.

The first grazing TD need not be uniformly transverse: the nondegenerate
minimum gives continuous root times even when their derivatives diverge.
Continuous resets and the **subsequent** transverse word preserve the strict
outward later-TD margin on a neighborhood. The implicit-function theorem
and transverse m coordinate cut the unique old periodic curve to a
half-curve. Rephasing cannot repair the same inadmissible physical path.
Finite reset jump alone proves none of these premises.

The [complete conditional criterion](Retained_Evidence_v3.md#f10)
distinguishes its hypotheses from the [three actual interior levels](Retained_Evidence_v3.md#f11)
and [six neighboring forward traces](Retained_Evidence_v3.md#f12).
Those computations support an activation-frontier candidate and sampled
new-word obstruction. An exact zero-margin periodic limit, uniform limiting
rank/neighborhood claims and other physical symmetry cones are not
established. No terminal-component or global nonexistence certificate is
claimed.

This is a first-activation coordinate, not a unique whole-cycle guard
minimum. The [whole-cycle BG audit](Retained_Evidence_v3.md#f13)
finds equal early hind and later fore minima at all three qualified positive
levels, paired within 3.55e-15; the [BE audit](Retained_Evidence_v3.md#f14)
also finds paired low pockets. A later equal pocket does not remove a
uniquely earliest activation in time. It prevents assuming a single globally
isolated low feature. Application therefore still needs the limiting
first-reset/execution-memory state and a uniformly persistent subsequent
contact prefix over a neighborhood. Three transverse y-conditioned rays do
not cover that neighborhood. Additional ordinary finite samples cannot
prove universal exclusion; a genuinely admitted neighboring-word cycle
could demonstrate existence, while continuous attachment would still need
its own overlap/limit argument.

## Positive-clearance continuation on a selected native flight

**Definition and implementation.** In the existing free-energy section chart,
write `z=(u,E)` and let `G(z)=0` denote the d energy-family equations. On a
declared positive-duration post-event all-swing interval, let `g(u,t)` be
one native leg guard evaluated along the ordinary flow from the actual
autonomous flight-entry state. The entry time and state are outputs of the
native return. They are not imported event timings. For a registered
clearance `delta>0`, solve the square d+2 system in `(u,E,t)`:

\[
G(u,E)=0,\qquad g(u,t)-\delta=0,\qquad g_t(u,t)=0.
\]

`FlightGuardConstrainedEnergyResidual_v3` supplies these rows through the
existing `NumericalContinuation1D_v3` and shared physical admission path.
Its parameter 11 denotes clearance; the independent energy is an unknown,
and all ten physical parameters stay fixed. Its fixed time window and
flight-entry guard ID define a local chart. The extra flow is a guard
diagnostic, not a second event execution rule. Contacts remain autonomous.

**Conditional regularity proposition.** Suppose G is C1 and has rank d in
its d+1 variables, g is C2 on the declared flight chart, and the selected
stationary point has `g_tt>0`. Parametrize the local periodic curve by s,
with nonzero tangent `z'(s)`, and define its isolated local minimum
`m(s)=g(u(s),t_*(s))`. If `m'(s) != 0`, the augmented square Jacobian above
is nonsingular. Indeed, its first d rows force a kernel vector in z to be
`a*z'(s)`. Since `g_t=0`, the clearance row gives `a*m'(s)=0`, hence a=0.
The stationarity row then gives `g_tt*dt=0`, hence dt=0. The implicit-function
theorem therefore gives a local clearance coordinate under these stated
hypotheses. This argument supplies neither a Floquet certificate nor a
rank/regularity verification for a particular numerical point.

**Numerical evidence and limits.** The [2026-11-11 method control](../Audits_v3/V2Match_20261111/guard-method.json)
passes all nine gates on an existing BG root, with full closure about
`2.99e-13`. A separate finer stationary search agrees with its requested
positive clearance `2.416778943636899e-8` within `1.54e-14`. This is a
known-point control, not a new root or endpoint. The stationary audit
refines detected extrema on a finite scan and does not prove that all
stationary points or the whole-cycle global minimum were found. New points
still require independent canonical fine replays and qualification under
their claimed marked-section policy. The implementation refuses principal
orbit creation at delta=0. A grazing candidate needs its own limiting,
admissibility, neighboring-chart and endpoint analysis; reaching a small
positive delta is not scientific completion.

## Vertical-pronk restricted energy-leaf map

Assume four identical radial stiffnesses, swing stiffnesses `k_s>0` and
rest lengths `ell>0`, zero rest swing angles, centered balanced hips and
finite positive pitch inertia. Work in the exact common-pronk restriction:
zero body pitch/rate, all four leg angles/rates equal, and one all-four
stance episode between the first eligible TD and LO. Body mass and gravity
have the model's unit normalization. Put

\[
K=\sum_{i=1}^4 k_{l,i},\qquad \Omega=\frac{\sqrt{k_s}}{\ell},
\qquad \tau=\sqrt{2(h-\ell)},\qquad \omega_r=\sqrt K.
\]

The vertical flight-apex definition has height h, zero body velocity and
zero leg angle/rate. Its mechanical energy is h: massless swing clocks add
no mechanical energy. From descending TD, the native stance equation gives

\[
y(t)=\ell-\frac1K+\frac{\cos(\omega_rt)}K
       -\frac{\tau}{\omega_r}\sin(\omega_rt),\qquad
D=\frac{2\bigl(\pi-\arctan(\tau\sqrt K)\bigr)}{\sqrt K}.
\]

Here D is the **first** ascending `y=ell` root, with exit velocity `+tau`;
the complete apex-to-apex duration is `2*tau+D`. The minimum stance height
is `ell-1/K-sqrt(1/K^2+tau^2/K)`, so the strict positive-hip domain is

\[
\ell<h<\frac{K\ell^2}{2}.
\]

No extra stance revolution is allowed. This analytic ideal-model definition
is separate from shared native admission, primitive identity and relevant
execution-memory checks.

**Conditional proposition (rectangular restricted transport).** Suppose the
first-root common-pronk return has the regular marked neighborhood just
described. On its fixed-energy flight-apex leaf use
`xi=(v,a,b)=(vx,common alpha,common angular rate)`, with the exact initial
energy retraction `y=h-v^2/2`. Here `H_y=1`, so this removes the energy
coordinate geometrically rather than deleting a computed eigenvalue.
Write `theta=Omega*tau`,
`gamma=cos(theta)`, `sigma=sin(theta)`. Let `z=hip_x-fixed_foot_x` during
stance and let M solve

\[
\dot M=\begin{pmatrix}0&1\\ K(\ell-y(t))/y(t)&0\end{pmatrix}M,
\quad M(0)=I_2,\quad M(D)=\begin{pmatrix}a_M&b_M\\c_M&d_M\end{pmatrix}.
\]

The restricted energy-leaf derivative is `A3=U_tau*M(D)*D_tau`, where

\[
\mathcal D_\tau=
\begin{pmatrix}0&-\ell\gamma&-\ell\sigma/\Omega\\1&0&0\end{pmatrix},
\qquad
\mathcal U_\tau=
\begin{pmatrix}
0&1\\
-\gamma/\ell+\tau\sigma/(\Omega\ell^2)&-\sigma/(\Omega\ell)\\
\Omega\sigma/\ell+\tau\gamma/\ell^2&-\gamma/\ell
\end{pmatrix}.
\]

**Proof.** The horizontal and leg directions have zero first-order vertical
and pitch variations. At the vertical parent, `Dg` has no angle contribution,
so TD, LO and return-apex times have zero first variations in these
directions. Fixed durations in these matrices are therefore derived linear
sensitivities, not contact schedules for nonlinear acceptance. At TD,
`z=-ell*alpha_TD` and horizontal velocity is v. The native rate projection
removes the incoming free angular-rate coordinate; physical stance then
satisfies `z'=v`, `v'=K(ell-y)z/y`. At LO,

\[
\alpha_{LO}=-z_{LO}/\ell,\qquad
\dot\alpha_{LO}=\tau z_{LO}/\ell^2-v_{LO}/\ell.
\]

The sign follows `ResetMap.projectedAngularRate`, which at zero pitch is
`-(vx+vy*tan(alpha))*cos(alpha)^2/y`. Free swing for the remaining tau
gives U. This explicitly transports `3 -> 2 -> 3` tangent coordinates;
it neither inverts a reset nor compares incompatible physical dimensions.

For the nonzero spectrum set `C=cos(2*theta)`, `S=sin(2*theta)`. In TD
coordinates `(v,alpha_TD)`, the two-dimensional operator is

\[
N_2=\begin{pmatrix}
d_M&-\ell c_M\\
\bigl[-Cb_M+(S/\Omega)((\tau/\ell)b_M-d_M)\bigr]/\ell&
Ca_M+(S/\Omega)(c_M-(\tau/\ell)a_M)
\end{pmatrix}.
\]

Indeed, the actual tangent transports are

\[
\mathcal C_\tau=\begin{pmatrix}1&0&0\\0&\gamma&\sigma/\Omega\end{pmatrix},
\qquad \mathcal B=\begin{pmatrix}0&-\ell\\1&0\end{pmatrix}.
\]

Thus `C_tau xi=(v,alpha_TD)` and
`B(v,alpha_TD)=(-ell*alpha_TD,v)`. Define `V=U_tau*M(D)*B`. Then
`A3=V*C_tau`, `N2=C_tau*V`, and
`det(lambda*I3-A3)=lambda*det(lambda*I2-N2)`. D is onto and U is injective,
so A3 has rank two. The zero multiplier is not a removable neutral
direction. Trace zero of the
stance coefficient gives `det(M)=1` and `det(N2)=C-tau*S/(Omega*ell)`.
The scalar vertical history satisfies
`y(D-t)=y(t)`. With `J=diag(1,-1)`, uniqueness gives `J*M*J=M^(-1)`, hence
`a_M=d_M`. This reciprocity is a property of this
vertical stance equation, not global hybrid reset reversibility. Therefore

\[
\begin{aligned}
\det(I_3-A_3)&=\det(I_2-N_2)\\
&=1-d_M-(a_M-1)C+
\frac S\Omega\left[\frac\tau\ell(a_M-1)-c_M\right]\\
&=2\cos\theta\left[-(a_M-1)\cos\theta+
\frac{\sin\theta}{\Omega}\left(\frac\tau\ell(a_M-1)-c_M\right)\right].
\end{aligned}
\]

At each admissible `theta=(m+1/2)*pi`, `N2` has trace zero and determinant
minus one; hence the complete restricted spectrum is `0,+1,-1`. Thus
`nullity(I3-A3)=1`, whereas `nullity(I3-A3^2)=2`. These pointwise statements
do not supply parameter transversality, nonlinear nondegeneracy or a
bifurcation theorem. The restriction is **within pronk**, not the earlier
four-dimensional bounding-normal quotient. Full physical section12/energy11
multiplicity must be assessed separately. All formulas concern the ideal
native first-root model, not an exact derivative of every fixed-tolerance
batching branch of its numerical implementation.

These heights are `h_m=ell+0.5*((m+0.5)*pi/Omega)^2`, `m=0,1,...`, when they lie in the
strict domain above. The integer m indexes free-swing phase, not additional
stance revolutions: the first eligible LO is still executed.

The frozen [native linear diagnostic](../4_Solution_Management/VerticalPronkLinearMap_v3.m)
implements these factors. At principal p, the two heights
`1.06168502750681` and `1.55516524756128` pass actual shared nine-gate
admission and both plain fine replays in the
[180-map conformance receipt](Retained_Evidence_v3.md#f15).
All three eigenvalues are retained. The +1 directions, normalized to v=1,
are respectively `(1,-.199781527616592,1.35663478376504)` and
`(1,.163884708648211,-1.13354526139725)`. Actual native centered-map actions
at steps `2e-5,1e-5` and MaxSteps `.0005,.00025` agree with their analytic
actions within `4.84e-9`; this is empirical agreement, not a validated bound.

The [saved catalog review](Retained_Evidence_v3.md#f16)
finds that these directions are already represented in the 177-record PK
catalog: `P1/PIP_n0` at the first height and `P1/restricted_daughter_1` at
the second. The latter stored group spans vx from `-.01982329` to
`+.00666909`, with small nonzero apex angles aligned with the second
direction. A new correction beyond that finite range can test extension or
current-framework requalification; nonzero apex angle alone is not a new
basin, an earned ancestry edge or an existence result. Catalog proximity
does not establish component identity, and historical saved closure is not
fresh shared admission.

A separate fresh correction with selector `vx=.05`, solving all five coordinates
`(vx,y,alpha,omega,E)` with free E in the shared coupled service, passes all
nine gates and both fine replays. It gives a one-flight PK point at
`E=1.55633497049601`, `T=2.65115097060582`, common apex angle
`.00819396956206` and full closure about `9.76e-12`; period and contact
times come from the autonomous map. The
[saved-algebra/application audit](Retained_Evidence_v3.md#f17)
binds its primary/fine sources. This exceeds that stored group's finite
speed range, but no ordinary edge to the old catalog or new basin is
established. Its original saved Broyden correction-Jacobian reliable flag is false;
admission does not imply a tangent/rank certificate or BG1/BE1 coverage.

## A restricted standing bilateral construction

This construction uses the principal parameter vector, centered balanced hips,
`vx=0`, body pitch `phi=0`, pitch rate `dphi=0` and exact hind/fore opposition.
Vertical velocity vanishes at the marked apex and evolves during the cycle. It is a
statement inside this invariant physical restriction. It does not assume an
ambient smooth return map or invert a reset. Put `Omega=sqrt(20)`,
`tau=pi/Omega` and `|a|<=.02`. At the flight apex set

\[
y_A=\cos a+\tau^2/2,\qquad
(\alpha_H,\dot\alpha_H)=(a,-\tau\sin a),\qquad
(\alpha_F,\dot\alpha_F)=-(\alpha_H,\dot\alpha_H).
\]

The paired forces cancel horizontal force and pitch torque. Free clocks have
no mechanical-energy backreaction, so the complete flight, with its apex at
`t=0`, is

\[
y(t)=\cos a+(\tau^2-t^2)/2,\quad
\alpha_H(t)=a\cos(\Omega t)-\frac{\tau\sin a}{\Omega}\sin(\Omega t),
\quad -\tau\le t\le\tau.
\]

All four flight guards are `g=y-cos(alphaH)`. They vanish at both endpoints.
The harmonic bound gives `|alphaH|<.021` and
`|alphaH'|^2<=20*a^2+tau^2*sin(a)^2<41/5000`. Consequently
`g''=-1+cos(alphaH)*alphaH'^2-20*alphaH*sin(alphaH)<-4959/5000`.
Strict concavity gives `g>0` between the two endpoints: no earlier flight
contact was scheduled away. At descending TD, the native projection changes
the hind rate from `+tau*sin(a)` to `-tau*sin(a)`; the radial rate is
`-tau*cos(a)<0`.

The stance feet have fixed opposite offsets `d=sin(a)`. With
`r=sqrt(d^2+y^2)`, the body obeys

\[
\ddot y=40(1-r)y/r-1,\qquad U(y)=y+20(1-r)^2,\qquad
E(a)=\cos a+\tau^2/2.
\]

Here `1.2248<E<1.25`, `U(.8)>1.592`, and `U'<0` on `[.8,.9]`.
On `[.9,cos(a)]`, `U''=40*(y^2/r^2-(1-r)*d^2/r^3)>0` and the endpoint
values are at most `1.1`; hence `U<=1.1<E` there. These bounds give one
ordinary first lower turn `y_* in (.8,.9)` and a compressive stance until
the first ascending zero-compression root at `y=cos(a), vy=+tau`.
The hind angle/rate there are `(-a,+tau*sin(a))`. One further free half-clock
returns the specified apex. Its duration is

\[
T(a)=2\tau+2\int_{y_*}^{\cos a}
\frac{dy}{\sqrt{2(E(a)-U(y))}}.
\]

At `a=0` the construction is the sin-root vertical control
`h=1+pi^2/40`, distinct from the earlier cosine-root controls. This restricted
construction neither establishes an ambient C1/C2 neighborhood nor a
travelling symmetry-breaking direction, full-physical multiplier simplicity,
pitchfork, global BG/BE connection or correspondence with historical targets.
The numerical classifier, primitive return and execution-memory closure still
belong to the actual native runs.

At `a=+.02`, a coupled nine-unknown bilateral/free-energy correction passes
all nine shared gates and both independent plain fine profiles and has native
label BG1: `E=1.246540116693812`, `T=1.971856244707729`. The independent
negative-template experiment at `a=-.02` also passes nine/fine2 and has
qualified BE1 labels in the primary and both fine returns. These are standing
points, with no travelling-speed target credit. The
[source and physical-row observation](Retained_Evidence_v3.md#f18)
preserves the positive point's distinct primary/fine owners and historical
extra-check failures; the [three-point core](Retained_Evidence_v3.md#f19)
also retains the independent negative result. Same-time
scalar-reset intermediates are retained as raw rows. Physical opposition
checks use the actual external limits of atomic cohorts, with controls that
refuse a positive-duration error or an unmatched intermediate row. No
admission or fine tolerance was changed.

### Saved standing arms and a separate travelling source

Fresh public pseudo-arclength runs independently requalified each standing
base and corrected two inward points. Each signed arm has three admitted
nine/fine2 points and two earned ordinary edges. Positive apex angles are
`[.02,.0171070028591024,.0142139874205527]`; the negative arm has opposite
angles from its own actual solves. Both sets have energies
`[1.2465401166938117,1.2465937888251353,1.2466390930201396]` and periods
`[1.971856244707729,1.971814822869215,1.971779864331037]`.
The [standing PAL core](Retained_Evidence_v3.md#f20)
preserves registrations, metrics, nine/fine observations and actual
within-arm adjacency. No edge connects either arm to PIP or identifies an
old source occurrence with its fresh requalification. The direct P1
master at that publication contained 202 points, 194 ordinary edges, eight ordinary
components and four separate typed PK limit observations. Its BG1/BE1/BM1
views have 96/75/29 points. These standing points supply no historical
travelling-speed target credit.

A separate shorter-period travelling PK source has a numerically
qualified positive-unit direction at the numerical reference
`E_0=19.5278871091857`. Three independently corrected parents at `E_0`
and `E_0±.0001` retain the same
principal parameters and complete BL1 policy. Primary integration uses
`RelTol=1e-11, AbsTol=1e-13, MaxStep=.001`; service replay uses
`1e-12,1e-14,.0005`. The final local finite-difference grid is
`[2.5,2.5,1.25]e-6`, with three integration/profile observations and all
eleven physical energy-leaf dimensions retained. The centered selected
multiplier is `1.00000146715921`, empirical allowance `8.6458228e-5`,
centered-parent numerical slope `23.487895`, and endpoint
signal/allowance `25.3104209`, above the unchanged required factor ten.
The earlier `5e-6` packet's ratio `6.0368` remains a failed qualification.
One energy half-width does not establish derivative convergence,
validated eigenvalue enclosures, common ambient C1/C2 or a branching theorem.

The full energy-leaf direction, including parent-coordinate components,
was lifted into fourteen physical coordinates. An internal signed
selector annihilates the whole pronk tangent in the registered metric;
it imposes neither a hind/fore angle nor a G/E label. Independent coupled
nine-unknown acquisitions at the two signed selectors each passed all
nine gates and both plain fine profiles. Their actual native labels are
**BM1**:

| Signed acquisition | Actual energy | Primitive period | Native flight-apex horizontal velocity | Full nongauge closure |
|---|---:|---:|---:|---:|
| Positive | 19.536336586464657 | 5.3497917116475913 | 5.64242533946187 | 3.42e-13 |
| Negative | 19.519964183050796 | 5.3557006875233872 | 5.6381840643809067 | 1.45e-12 |

These finite nonpronk observations are separate from the 202-point P1
publication epoch. Subsequent native PAL pilots retained three decreasing
samples on each signed side, all with nine gates, full closure at most
`1e-10`, and both plain fine profiles. The negative sequence has actual
energies `19.519964183050796,19.52206326149566,19.524144919751432`;
both of its adjacent edges are earned. Its actual owner completed
222/222 Poincare entries. A point cap does not establish an endpoint.

All six daughters have independently corrected PK parents at their own
actual energies, each with nine gates and both plain fine profiles. In
the frozen full14 comparison metric, positive daughter-parent distances
decrease `[.01480616110,.01128056641,.00951786306]`, and negative distances
decrease `[.01345780352,.00993357747,.00640910547]`. Full lifted critical-mode
cosines increase from `.9999577889` to `.9999824466` on the positive side
and from `.9999639305` to `.9999918881` on the negative side; relative
direction errors decrease from `.00918806` to `.00592508` and from
`.00849339` to `.00402787`, respectively. All fourteen coordinates,
including parent-coordinate and dependent-leg components, participate;
the separate LR8 comparison is not substituted for this audit.

These finite sequences support a local numerical relationship to the PK
family and its selected direction. They do not establish an exact
attachment, BG1/BE1 family identity, historical target coverage, a
whole-neighborhood derivative hypothesis or a branching theorem.

A subsequent positive PAL pilot retained three fully qualified points at
energies `19.536336586464657,19.53434779033449,19.533348229346785`.
Their transverse selector and whole-pronk distances decrease, but only the
second-to-third ordinary edge is earned. Between the first two, the actual
bilateral LO order reverses: signed fore-minus-hind LO times are
`+4.623293619e-7` and `-3.508972783e-7`. Both independent plain profiles
retain these signs, with maximum empirical spread about `3.33e-14` across
the three points. This is a resolved event-order seam requiring localisation
and a chart-overlap audit; it is not a terminal boundary or a permission to
draw the held edge. The old pilot's captured anonymous stop callback also
continued to its registered three-point cap after requesting the hold.
An actual public-loop algebraic control reproduced three points for the
captured callback versus one for a shared nested reader. A fresh successor
uses the latter; old source bytes, counters and outcomes remain literal.

The subsequent immutable localization session completed ten independently
qualified BM1 nodes and 696/696 maps. Its positive and negative endpoint
energies are `19.535335604416026` and `19.535333663949018`. Across the
primary and two fine profiles, the signed LO gaps are
`[5.99933436,6.00000050,5.99702510]e-11` and
`[-7.32883088,-7.32892858,-7.32892858]e-10`, respectively. The final
transverse-selector width `4.0619752145e-7`, original-D9 chord width
`2.4411233955e-6` and empirical LO width `7.9289286248e-10` meet all three
preregistered finite-session targets. This is a signed numerical bracket,
not a validated event enclosure or a derivative-overlap certificate; no
ordinary edge is added. Zero axial force at LO alone cannot justify an
identity saltation: the native reset still projects the affected angular
rate and the stance-to-swing angular vector field changes. The actual
saved readout is `Positive_Bounding_LO_Seam_Observation_002.mat`, owner
`92d59f3e`, SHA `a76e3d8e98eff2b8c9c396899a4b3cf77a35dc29c767fb7808d99596d8a7598c`.

The positive primary already passed independent admission when an extra
flight-apex observer failed: its coarse LO cohort center preceded the
actual last physical LO by `2.3116468e-7`, selecting a real partial-stance
side. The repaired public observer uses the actual external all-swing
limits of the selected cohort: latest post-LO and earliest pre-TD. It
unwraps event times around that cohort without merging `T-epsilon` into
`T`, preserving raw event identities, modes and cycle offsets. Grouping
tolerances, event eligibility and the ballistic apex formula are unchanged.
Invalid or ambiguous sides are refused; subcohort flight topology is not
certified. The actual saved failure, fourteen-sample physical reproducer,
unchanged resolved PK/standing controls and boundary data-contract checks
preceded promotion. A new owner then performed only the positive point's
two previously absent fine replays: six maps, zero recorrection or PSS
calls. The old failure and method epoch remain literal. The negative
acquisition passed directly under the repaired observer.

The six pilot occurrences were subsequently published directly in P1.
The [actual publication audit](../P1_Single_Flight_Phase_Continua/Bifurcation_Audits/Native_Bounding_Travelling_Append_20261109/publication_audit.mat)
records 208 native occurrences, 197 ordinary edges, eleven ordinary graph
components and four separate typed PK links. BG1/BE1/BM1 views contain
96/75/35 points. The previous 202 scientific projections and 194 edges
are unchanged; BG1 and BE1 file bytes are unchanged. Only three internal
pilot edges were added. Neither the held LO-order connection nor a
source-to-fresh-base connection was promoted. Both native readbacks, all
four GUI views, nine actual saved-source frames and all 528 protected v2
files passed. These finite BM1 data supply no historical BG1/BE1 target
credit.

## 10 November: hidden-guard reproduction and numerical repair

The actual BE neighboring-chart trial qualified no point. Owner `a462d7dc`
completed113 of375 attempted maps, with no unfinished map. Its final full13
closure was1.371485689460883e-7. The final evaluation equals the last accepted
optimizer iterate; it is not an admitted branch sample. A finite acquisition
Jacobian whose reliability flags are false is not a Floquet certificate.

Saved guard observations motivated an actual simulator comparison, owner
`b446f116`. From the same final14-state and all-swing mode, the original
MaxStep.001 integration reached time.9 without a physical event. Changing
only MaxStep to1e-5 produced native FL/FR touchdown at0.8104840228357729.
The coarse interior minimum was about-1.887614076e-8, whereas its sampled
minimum was-9.936265477e-9, within the sampled swing tolerance1e-8. All
relevant channels remained armed and no physical reset preceded the pocket.
Thus this particular defect is resolution-dependent interior detection,
rather than restart arming loss. Both were ODE integrations; their zero map
count does not mean zero integration work.

The repaired [detector](../1_Dynamic_Frameworks/Simulation_v3/EventDetector_v3.m)
examines each candidate constant-mode span before committing it. A scalar
guard Hermite probe uses native guard values and Lie derivatives, including
both possible cubic stationary points. A suspect pocket must also be
negative on the state Hermite curve before native reintegration is requested.
Only an actual ODE-reported root can own a physical, stop or auxiliary event;
the interpolant never supplies a fabricated event or reset. Earlier competing
channels are checked before using the replayed root. Ambiguous brackets,
unsupported feature agreement, exhausted work limits and interrupted probes
produce explicit refusal. All physical, arming and batching tolerances remain
unchanged. The shared resource callback also covers this nested work.

This remains a bounded numerical detection procedure. Finite Hermite probes
are not validated enclosures of every native guard root, and the repair does
not prove exhaustive event detection or the hypotheses of the execution and
branching propositions above. The retained
[native regression](../Tests_v3/HybridGuardPocketRegression_v3.m) exercises
missed pockets, competing extrema, resets, auxiliary/handoff ownership,
positive clearance, resource refusal and explicit ambiguous-bracket cases.
Actual owner `9d93bd1e` passes all13 new cases and four retained suites. Its
coarse BE replay records touchdown at0.8104840228243537, within1.142e-11 in
time and1.882e-10 across all14 pre/post coordinates of the original fine
reference. Its independent fine companion passes. Whole-cycle owner
`f1d5c975` passes saved PK7 and BG1 primary plus both canonical fine profiles:
18/18 maps, primary full residuals3.90087961932295e-12 and
2.8599345114344032e-13. These controls perform no Root/PSS correction or new
branch admission. Old failed flags and source-time decisions remain literal.

The BG smaller-FD recovery `5329da6c` separately adds one qualified source-time
occurrence and its ordinary edge, with full13 closure4.0238797537062165e-12.
Together with `40b1d605`, the five occurrences have four earned internal
edges. The last energy is24.942398632182503 and matched flight-apex speed
6.758260417014926. All15 saved primary/fine four-leg feature observations
pass; the last empirical hind minimum is about2.41678e-8. The
[durable independent collection](Retained_Evidence_v3.md#f21)
checks124 source roles and847,718 comparison nodes. A separately exported
five-point NONEDGE carrier preserves native values in two complete readbacks;
the four earned relations remain separately recorded. Storage export creates
neither fresh current-epoch physical admission nor a source-to-base edge.
Near-grazing margins motivate the separately registered reverse/interior
search, not a global endpoint. The original forty-cell apex ledger and the
separate mean-speed audit remain unchanged by these local samples. Actual
one/two-flight outcomes retain their own labels and queue chart recovery;
flight count alone cannot terminate the historical-family search.

## 10 November: reusable continuation and returned partial frontiers

The current reusable `ContinuePeriodicBranch_v3` path uses a scaled
pseudo-arclength predictor and a coupled nine-variable state/free-energy
corrector through `PeriodicSolutionSolver_v3`. Its independent all-nine
physical admission and both plain fine profiles remain mandatory. Earlier
rounds combined fresh seed correction, parameter or amplitude acquisition,
and short ordered continuation segments; a collection of isolated corrected
roots is not a continuous branch. The v2 scheduled-contact `[X;E]` fsolve
workflow and the autonomous event-detected v3 return are different numerical
problems. In particular, a known per-call v2 `E(9)=tAPEX` is not automatically
a free outer solve variable.

The BG-origin reusable run `a9b16972` actually closed with five indexed
records: two freshly qualified NONEDGE initializers and three new corrected
steps, carrying three explicit ordinary edges. The new energies are
25.4728714309, 25.5829322623 and 25.6994288020; their signed mean speeds are
6.78482424695, 6.80171206333 and 6.81980636256. Their generic bounding
physical admission does not establish the requested BG1 posture: the saved
BM1-candidate labels remain uncertain under the finer classifier. They earn
no new canonical BG1/BM1 target credit. The recorder retains 791 attempted,
436 completed and zero unfinished maps. The next correction returned
`failed_full_closure` after an optimizer step-tolerance exit; the subsequent
literal-return capture missed its original child-clock bound. The raw-byte
allocation was not exhausted. These are a numerical obstruction followed by
a resource frontier, not a physical endpoint. No checkpoint flag was cleared
or smaller-step successor executed to disguise that outcome.

The BE run `63507095` actually closed with twelve indexed records: two fresh
NONEDGE initializers and ten new independently qualified BE1 correction
steps, with ten explicit ordinary edges. The new steps run from
E=20.9048075442, signed mean speed 6.23401895946, to E=18.3486354982,
signed mean speed 5.79950169387. It records 756 attempted and completed maps,
zero unfinished maps, and no execution failure. Its literal stop
`whole_child_does_not_fit` means that another complete child could not fit
inside the unchanged allocation. This is an incomplete, resumable numerical
frontier. It establishes neither an endpoint nor complete target coverage.

Direct P1 adoption preserves these actual closed native branch bytes and
initializer/edge distinctions. The separate generic-B origin filename does
not relabel uncertain records as BG1. Saving a branch is storage, not a new
physical admission, alias, attachment, or global connectedness assertion.
The earlier eight-plus-eight generic stream and the separately audited
four-BG/five-BE collection are distinct source epochs; their counts must not
be silently merged with these newest three-plus-ten corrections.

The registered original-apex objectives remain BG
[4.1919281028023025, 20.34795418032946] and BE
[4.417640283426133, 20.410831878999865]. Thirty-eight of the forty registered
apex cells remain OPEN. The twenty-level mean-speed audit is a separate
observable and sampling contract. One/two-flight transitions and uncertain
postures remain pointwise facts, not terminal conditions or evidence that
legacy filenames define separate connected families.

## 12 November: partial native branches and numerical scope

The earlier prospective extension sets **13 November 2026 at 09:00
America/New_York (14:00 UTC)**. A [separate additional 24-hour grant](../Audits_v3/V2Match_20261111/extension-20261112b.json)
sets the current final deadline to **14 November at 09:00 America/New_York
(14:00 UTC)**, with a 13:00 UTC compute cutoff for its new work.
Existing source-pinned owners keep their earlier clocks and cutoff;
storage and original-head file allowances do not reset. Original grants
and source-time decisions remain immutable. Strict autonomous contacts, the principal
physical parameters, the original velocity objectives and all admission
conditions remain in force. The following includes P1 publications sealed
by 12 November 14:30 UTC; ongoing runtime searches are excluded.

The subsequent [storage-scope amendment](../Audits_v3/V2Match_20261111/extension-20261112c.json)
applies the 2.2-billion-byte limit to the v3 folder only, checking logical,
allocated and atomic temporary-image peaks. Whole-repository/Git totals
are descriptive; v2 remains read-only and the original total new-file
allowance remains at most 300. Previous whole-repository ceilings remain
source-time settings in earlier audit receipts.

| Direct P1 file | Accepted records | Earned ordinary edges | Interpretation |
|---|---:|---:|---|
| `C1_BE1_PAL30h_10_20_2.mat` | 62 | 52 | Five producer windows; actual labels 21 BE1 and 41 BG1, all primitive one-flight. |
| `C1_BG1_Clr30h_10_20_2.mat` | 11 | 9 | Two positive-clearance chains, each qualified in acquisition and BL-marked charts. |
| `C1_BG1_Bridge_10_20_2.mat` | 5 | 4 | Initial-flight hind-guard chain from an existing BE-lineage state; three separately qualified finite correspondences to the BG clearance chain. |
| `C1_BE1_Clr_10_20_2.mat` | 4 | 3 | Initial-flight fore-guard clearance chain; includes an existing-point control. |
| `C1_PK_Clr_10_20_2.mat` | 6 | 5 | Positive-clearance pronk chain; the fixed-energy solver's earlier stopping point is not a physical endpoint. |
| `C1_BE1_PK73_10_20_2.mat` | 13 | 7 | Ten-record negative segment plus three independent nonedge acquisitions; actual new labels BE1, BE1, BG1. |
| `C1_BM1_PK164_30h_10_20_2.mat` | 13 | 7 | PK164 local mixed-posture records, with no invented seam or source-to-initializer edge. |

Record counts are not counts of distinct physical cycles or components.
The [BE PAL proof](../Audits_v3/V2Match_20261111/be-pal.mat) preserves ten
raw graph pieces, and the file's BE name does not override pointwise BG
labels. Its section velocity spans approximately `5.780596..6.53287176`,
while signed mean speed spans `5.753948..6.506866`. Its last producer
stopped when the requested state step fell below `1e-7`, after 593 map
attempts, 515 completions and zero unfinished maps. This is a numerical
resolution frontier. Original M6 witnesses are available for 27 of its
62 records; absent old witnesses remain absent rather than being inferred
from fresh-start reproducibility.

The additive junction audit in the same BE proof examines its recorded
step 21 to 22. The full hind-minus-fore angle selector changes from
`-.023844725351550668` to `+.004119391124193027`; its energies bracket
the sampled PK73 parent. The actual corrector predictor already has
positive selector. The original Newton-interior tape is missing, and
no intermediate zero-selector cycle is sampled. Retaining this earned
numerical relation does not certify a regular arc through the PK
neighborhood, prove avoidance of PK, or create a typed PK attachment.
Interpolation between the stored states is not a solved orbit.

The [BG bridge proof](../Audits_v3/V2Match_20261111/bg-bridge.mat)
retains five same-state acquisition/BL-qualified records and four
caller-sequential corrector links at positive initial hind-guard
clearances down to `1e-10`. All nine gates, actual M6 and four fine
profiles pass. The final energy is `22.64198224756377`, section velocity
`6.532871923905576`, and period `2.633134512270251`. Three separate
finite correspondence receipts compare matching-clearance records to
the older BG chain with raw14/period/energy allowances of `1e-10`
and clearance allowance `1e-12`. They create no cross-file ordinary
edge or alias-graph row. The new `1e-10` point remains distinct from
the older `1e-9` point under that contract. A looser generic duplicate
test would conflate them. Source-to-control identity alone does not
create an ancestry edge.

The [BE clearance proof](../Audits_v3/V2Match_20261111/be-clearance.mat)
uses the literal initial all-swing state and a stationary fore-guard point
near `t=.81052471046`, bounded above by the first actual touchdown.
The independent positive energy unknown and stationary time are solved
together with the eight bilateral section coordinates; parameter 11 is
clearance. The targets are the existing control near `1e-8`, then `1e-9`,
`3e-10` and `1e-10`. Every record passes all nine gates, two acquisition
fine profiles, and two BL fine profiles on the exact same initial state.
All four have actual M6 evidence. The final section velocity is
`6.316097270146257`, energy `21.2561627014573`, and period
`2.643456762142438`. Small positive clearance is not a zero-clearance
admission or endpoint certificate.

Six neighboring-state integrations, changing only initial height by
two, ten or one hundred times the last clearance under two fine profiles,
take the newly exposed early fore touchdown compressively. Later fore
liftoff and hind touchdown are followed by an outward second fore
touchdown. These accepted prefixes do not close an admissible two-flight
cycle, and these finite rays do not exclude other nearby solutions.

Fresh finite-difference acquisition at `3e-10` acquired column 1, refused
column 2, and never attempted columns 3--10. Recovery used a separately
declared previously complete finite matrix and Broyden updates. Its
reliability flags remain false: it is a numerical correction model, not
a physical derivative certificate. The original refusal is retained.

The [PK clearance proof](../Audits_v3/V2Match_20261111/pk-clearance.mat)
retains six pronk records and five caller-sequential corrector links.
Four pronk section coordinates, independent energy and stationary time
are solved together; p11 is clearance. All nine gates, actual M6 and
four fine profiles pass. Clearance decreases from
`2.3606536437292824e-5` to `1e-7`; the final energy is
`31.127460151974148`, section velocity `7.7294487360392727`, and period
`2.6131994284701494`. This extends beyond the earlier fixed-energy
solver stop, which was therefore numerical. It supplies no zero-clearance
cycle, new bounding-family target cell or physical endpoint.

The initial-flight chart is a reusable alternative to the default final
post-event flight chart. It has no fabricated entry-event ID, time wrap,
reset or contact suppression. A joint real control passed 20 method
checks with eight completed maps and 97 actual ODE calls; it performed
no Root/PSS admission. The configured flight-count set now reaches both
continuation height-policy call sites. Synthetic count-two policy
fixtures establish policy propagation only. The dedicated
`ContinuePeriodicBranch_v3` path still requires BL1; complete BL2 policies
use the existing generic public pseudo-arclength engine and shared
physical admission.

The new [PK73 proof](../Audits_v3/V2Match_20261111/pk73.mat) retains six
signed acquisitions at `A=+/- .001,+/- .0005,+/- .00025`, six independent
same-energy PK parents and complete physical matrices. The paired
quotients `(E(A)-E(-A))/(2A)` are
`[1.4926600102,1.4926489929,1.4924763675]`; the corresponding centered
second quotients are `[4.230308,4.166752,3.647610]`. These finite samples
support a nonzero odd energy response; the second sequence has not
converged. Full energy11 has three near-unit weak directions, even though
the bilateral energy7 bounding direction is numerically isolated.
Neither a full simple kernel nor C2 or a pitchfork theorem follows.

The later junction experiment independently solves full selectors
`[-.01,-.002,+.002]`, starting from literal qualified signed-source
coordinates and independent energies. All three daughters and their
separately corrected exact-pronk parents at the same literal returned
energies pass nine/M6/fine2. The energies are
`[18.25604547551473,18.26777747319975,18.27374811365258]`; actual stable
primary/fine labels are BE1, BE1 and BG1. Eight qualified instances,
including two literal source controls, use 420 completed maps and zero
unfinished maps. Only the three new daughters are appended to P1,
as isolated records. The old ten-record scientific prefix, seven edges
and two aliases remain unchanged. No intermediate zero-selector orbit,
ordinary seam, PK attachment or regularity theorem is added.

The [PK164 proof](../Audits_v3/V2Match_20261111/pk164.mat) retains six
signed full-state BM1 acquisitions and matched parents. The newest
ordinary edge ends at energy `25.969936899593758`, section velocity
`6.917559538521271` and mean speed `6.863175989517091`. Its next failed
predictor takes an earlier hind touchdown/liftoff pocket and subsequently
an outward hind touchdown. That pointwise strict-domain obstruction does
not exclude other nearby cycles. The twelve-case neighboring-chart probe
found five finite one-flight nonperiodic returns and no two-flight
nominee; it performed no root correction and proves no absence theorem.

These additions do not fill a new original velocity-grid cell. Thirty-eight
of forty cells remain open. Ordinary edges, typed PK limit observations,
phase observations and physical aliases retain different meanings; they
cannot be combined to manufacture complete family coverage.

### Closed two-flight streams and phase labels

The [direct P2 carrier](../P2_Double_Flight_Phase_Continua/C2_B2_10_20_2.mat)
and [compact proof](../Audits_v3/V2Match_20261111/b2-pal.mat) initially retained
33 qualified records with 27 within-owner public PAL edges. The original
eleven-record publication comprises eight BG2 records/seven edges, one
independent higher-energy BG2 record and two isolated BE2 phase controls.
Two closed successors add thirteen and nine BG2 occurrences with twelve
and eight edges. Their two exact-content source controls remain nonedges;
no alias or cross-owner seam is inserted. Every record has nine-gate,
original M6 and both canonical fine-profile evidence. Six execution-owner
groups are not six physical families.

The later closed publication at 12 November 22:06 UTC contains 58 records
and 50 earned within-owner edges in eight execution-owner groups. The
separate [long02](../Audits_v3/V2Match_20261111/b2-l02.mat) and
[higher02](../Audits_v3/V2Match_20261111/b2-h02.mat) chunks retain the
additional eighteen and seven qualified occurrences, their seventeen and
six edges, and six failed Root reports with original scientific flags.
Initializers 34 and 52 remain nonedges. All preceding native values and
edges are exact; the original base proof and flat receipt are byte-exact.
The current index binds both chunks. Two fresh native readbacks, all 58
GUI identities and seven saved fine display overrides pass without new
integration. No alias, cross-owner seam, B1 target cell, attachment or
physical-family count is earned by this storage publication. Later live
generations remain excluded.

Each BE2 control starts from the other proper downward flight apex of
its corresponding BG2 trajectory and is corrected independently at the
same known energy. Separate finite `1e-10` contracts compare raw14,
period, energy, proper forward/backward phase sum, modes and cyclic
contact word. Both pass, with raw phase-state corrections below
`1.3e-12`. Literal source equality and earlier false phase-relation
flags remain false; the new receipts are finite numerical
correspondences. The qualified alias graph is empty. Thus BG2 and BE2
labels at these two apices do not establish two distinct cycle families,
ordinary cross-producer edges, PK attachment or original BG1/BE1 coverage.

The original base-proof long producer returned a partial native branch before its caller's
final raw-quota seal failed. The original base-proof higher producer retained an initializer
and five numerical/resource correction refusals. These source-time
statuses are preserved. Neither is a physical endpoint. Both controls
actually solve eight fixed-energy section coordinates; production PAL
correctors solve nine independent state/energy coordinates with their
declared metric. A stored predictor vector does not restamp an
eight-variable solve as nine.

The earlier `next01` closed successors return `interrupted_resumable`,
with 915 and 516 completed maps respectively and zero unfinished maps.
Their original failure records remain literal. Shared owner-ledger storage
removes 60,684 duplicate snapshot rows while reconstructing every selected
snapshot exactly. This changes storage only, not scientific decisions.

### Energy metadata and regression

The [energy-journal audit](../Audits_v3/V2Match_20261111/energy-journal.mat)
records a metadata repair: residual providers explicitly declare
whether energy is a free solve coordinate and, when applicable, the
known-energy parameter index. The Root journal preserves this declaration,
and an outer admission wrapper augments only its actual owned energy
input. An internally owned free energy is not replaced by a clearance
parameter. Unknown declarations remain unknown. Numerical equations,
physical tolerances and admission gates are unchanged; historical false
journal fields are not rewritten.

Algebraic regressions cover fixed, free and unknown declarations,
including integer-valued parameter indices. A real public nine-variable
solve perturbs only the independent energy by `1e-5` at a qualified BM1
point. One accepted Newton step restores closure; all sixteen valid
journal rows report the actual ninth-coordinate energy as free. All
nine gates and both fine profiles pass, with fine full residuals below
`2.4e-13` and 48 completed maps, none unfinished. This validates the
actual delegated solver path; it neither changes old solutions nor
establishes derivative regularity.

### Changed v2-informed predictors

The [predictor audit](../Audits_v3/V2Match_20261111/predictors.mat) keeps
changed-input experiments separate from the historical invalid exact-seed
census. Four height-only and twelve common-rate/height return attempts
expose compressive first contacts but later violate swing orientation
after reset-owned clock changes; none gives a valid return. Six distinct
near-horizontal grounded integrations pass initial physical-chart checks,
but their first all-flight intervals reach touchdown while still rising,
with outward radial rate. No downward all-flight apex nominee or Root
solve results. The subsequent nested singular-constraint failures have
no retained internal failure state or time; neither those missing values
nor a global obstruction is inferred. These finite failures justify
changing the search mechanism, not rerunning the forbidden exact legacy
seed sweep or declaring the requested branches absent.

Later vaulting studies produce actual all-flight apex predictors. A
common-leg case, one asymmetric case and a single positive-asymmetry
midpoint have consistent finite EventCycle returns under three profiles,
but full13 closure norms are about `3.4900`, `4.8995` and `3.4840`.
Source-backed candidate/event-suffix joins place their BL refusals in
later lookahead. These nonperiodic observations establish neither formal
M6 nor a branch; the opposite asymmetric case remains refused. The
finite midpoint bracket gives no interval-wide admissibility result.

Known-energy common-leg correction and two coupled asymmetric
acquisitions are also unadmitted. The asymmetric problem keeps energy
as the ninth unknown, with its original angle selector, metric, chart
and locality centers fixed. Root Newton stops after twelve inadmissible
direction fractions at residual `3.28982020737`. A separately registered
damped method starts from the actual last accepted numerical iterate,
takes 21 further numerical steps and reaches residual `2.98527080468`
before its evaluation budget is exhausted. It approaches the original
radius `.5`; its last selector error is about `.00604047`. Both owners
close with zero unfinished maps. All selected progress/failure roles,
Jacobians, literal flags and counters remain in the predictor core.
Numerical iterates and derived mechanical energies are not admitted
solutions or solved energy/selector conditions. No fine/BL qualification,
new P1 point, physical endpoint or absence claim is earned.

### Short-clock PK parent: an initial-guard boundary

The [short-PK proof](../Audits_v3/V2Match_20261111/short-pk.mat)
retains the three previously qualified parents at known energies
`8.75,8.80,8.85`. Their selected bilateral normal multiplier increases
from about `.97094` to `.97264`, but their apex heights decrease toward
one. Extrapolating that multiplier to a unit crossing therefore ignores
a possible earlier boundary of the declared flight-apex chart.

A single current-framework known-energy `E=9` test starts from a fresh
literal control of the `8.85` source. The control passes nine/M6/fine2.
Six accepted Newton steps reduce the target residual from `.15` to
`.12447608747318561`; the final twelve fractions are refused, ten by
physical admissibility and two by tensile stance. The last finite
iterate has height `1.0000009913187786` and mechanical energy
`8.875523912526814`. That derived energy is not the fixed requested
parameter `9`, and the iterate is not admitted. The retained failure
heads do not locate the tensile failures within the first cycle versus
BL-marking lookahead. No endpoint, unit crossing or daughter follows.

For exact upright common pronk at baseline `k_s=20,l_0=1,rsla=0`,
with initial angle zero, height `h`,
zero vertical velocity and common swing rate `omega`, the native initial
all-flight equations give, before the first actual contact,

\[
g(t)=h-\tfrac12t^2-
\cos\!\left[\frac{\omega}{\sqrt{20}}\sin(\sqrt{20}\,t)\right],
\qquad g(0)=h-1,\quad g''(0)=\omega^2-1.
\]

This follows directly from ballistic torso motion and the native harmonic
swing equation. For `omega^2>1`, `h=1` is an apex guard tangency;
`h<1` violates the exact geometric all-flight initial domain at zero
angle; finite numerical penetration tolerances are a separate policy. This
conditional calculation explains why a flight-apex boundary must be
checked before spectral extrapolation. It is not an exclusion of other
charts, components or nearby nonpronk cycles, nor a validated enclosure
of the numerical branch boundary.

## A qualified upright predictor returns to the known PK regime

The additive [predictor core](../Audits_v3/V2Match_20261111/predictors.mat)
retains one strict first-flight scalar nomination and its separate public
known-energy pronk correction. At known input `H=23.18706381118545` the
corrected apex has velocity `6.6099670883581787` and period
`2.6523027300114737`. EventCycle and literal same-state BL calls each pass
all nine gates, actual M6 and both canonical fine profiles.

An independent predictor starts from retained native PK point 183, with
only horizontal velocity changed to supply that same known energy. Its
fresh source control and target qualify separately. The targets differ by
at most `1.38e-13` in apex state13 and `6.67e-15` in period; complete
return policies, modes, physical parameters, word, multiplicity, certain
flight count and M6 observations agree. Their literal bits and NativeIDs
differ. This supports finite numerical agreement with the known
negative-rate PK regime. It supplies no uniqueness, new component,
continuation ancestry, BG/BE target cell or bifurcation.

The same core retains a zero-propagation contact audit of two fine profiles
for three sampled main B1 cycles and one asymmetric BM1 cycle. The main
samples have TD/LO rate changes and physical cohort reversal defects below
`2.4e-12`; the asymmetric sample has a TD rate jump about `.021223` and
fails the tested reversal relation. No retained exact grounded upward root
is available in those trajectories; nearest mesh samples are not root
witnesses. The older BE20 primary M6 remains explicitly unavailable.
These finite observations motivate the conditional half-trajectory
construction above; they establish no invariant zero-jump family.

The subsequent `grounded_R_halfprefix_control` field in the same core
retains a native test on qualified BG62 under both exact fine profiles.
The actual upward all-stance section root has, in the finer profile,
time `1.3165672603589422`, `v=6.165962089166119`,
`h=.5120216483602731`, `b=.19178758270619695` and
`a=.5678567387427702`. It was detected by the strict simulator,
not obtained from a nearest mesh sample or assumed half-period.
An unchanged-state opaque restart and a separately recorded S/native-rate
projection with fresh physical restart both have LO-only outbound prefixes
to the first proper all-flight apex. Across the two profiles, projection
delta13 is at most `1.61e-12`, endpoint three-condition defects are below
`5.32e-13`, and original-apex agreement is within `3.57e-13` in state13
and `4.18e-14` in time. Six direct Hybrid calls, 36 ODE calls and 263,333
RHS evaluations were recorded separately from zero PoincareMap/Root/PSS
calls. This is a finite flow-control result, not a new periodic admission,
derivative certificate, branch edge, coverage cell or inverse phase map.

### Grounded three-coordinate nomination and independent full admission

At a prescribed grounded half-angle `a`, the symmetric all-stance guess
has `phi=dy=0`, hind angles `a`, fore angles `-a`, and unknowns
`u=(v,h,b)`, where `b` is torso pitch rate. The native stance constraints
determine the body-relative leg rates. A strict liftoff-only prefix to the first downward
all-flight apex supplies the three nomination residuals
`R=[phi(AP); alpha_BL(AP)+alpha_FL(AP); omega_BL(AP)-omega_FL(AP)]`.
Energy is a derived diagnostic in this three-variable solve. A zero of
these equations is a predictor; full relative periodicity, first-eligible
contacts, execution memory and primitive identity still require separate
public admission. Its numerical Jacobian is not a Floquet matrix.

A subsequent fixed increment `a-a_source=-.01` produces one independently
qualified BG1 point. The three-coordinate Newton nomination takes two
accepted steps, with residual infinity norm `2.96e-12`. Its actual grounded
energy becomes the **known per-call input** to a separate eight-coordinate
left-right periodic solve. One further Newton step gives full closure
`1.09e-13`. A twelve-coordinate literal-state BL check takes zero Newton
steps and preserves the EC initial14, mode and physical parameters.
Both formulations pass nine gates, actual M6, and both canonical fine
profiles. No event schedule or physical admissibility rule changes.

The resulting flight-apex velocity is `6.5021546574218982`, signed mean
velocity `6.4761524147353242`, period `2.6347037037227365` and energy
`22.445166910401419`. Its actual canonical posture is BG1. The direct
[P1 partial file](../P1_Single_Flight_Phase_Continua/Pieces/BG1/C1_BG1_Grounded_10_20_2.mat)
and [core audit](../Audits_v3/V2Match_20261111/bg-grounded.mat) preserve the
point and all four fine observations. It is an **isolated interior method
result**, with zero earned edges: its energy, apex speed, mean speed and
period lie inside recorded endpoint brackets of existing BG and BE-lineage
edges. The closest stored point differs by `.00174222` in state13, so no
literal identity or new alias is asserted. No new target cell, physical
component, PK attachment, repaired junction or bifurcation follows.

## Saved shorter-period PK spectrum

![Saved full physical energy-leaf spectra and finite centered-parent observations](../Research_v3/PKBounding/Core_Audits/Shorter_PK_Critical_Spectrum_20261109/critical_spectrum.png)

The saved spectral figure retains all eleven multipliers for each profile.
Overlapping markers do not remove multiplicities. The reference center and
error bars are numerical; one energy half-width and connecting display
segments establish neither derivative convergence nor a validated critical
enclosure. Full matrices, values and source identities are retained in the
[figure data](../Research_v3/PKBounding/Core_Audits/Shorter_PK_Critical_Spectrum_20261109/figure_data.mat).

## Exact vertical benchmark and limitations

At baseline p, w=sqrt(40), yeq=.975 and a=.025. For E>1, set
v=sqrt(2*(E-1)) and theta=atan2(v/w,a). First-LO stance duration is
`(2*pi-2*theta)/w`; flight is 2*v. Scheduled histories add
`n*2*pi/w`. Positive leg length requires `1<E<20`. Every n>=1 requires
missing the first eligible LO and a tensile stance interval. Therefore these
delayed histories cannot be copied into the compressive autonomous model.
At E->1 their limits are multiple covers of a grazing all-stance oscillator,
not proved regular connections. The full derivation is in the model audit.

Local theorems cannot imply global connectivity, unique maximally symmetric
roots, exhaustive class/orbit discovery or dynamic stability. Disconnected
components, higher primitive periods, additional symmetry types, secondary
bifurcations and singular boundaries remain possible. Numerical absence
within the registered budget is unresolved. A complete H_global claim would
need substantial additional global certification.

Ordinary converged floating-point shooting, derivative agreement and sampled
coverage are numerical evidence. The term **computer-assisted proof** is
reserved for validated residual/derivative/event-location bounds and an
existence argument covering the claimed theorem. Solver exit, small Newton
step, point cap, time limit and an unverified revisit supply no nonexistence
or scientific completion certificate.

## Verified primary literature

The following originals were inspected online on 2026-10-07. No cited source
proves a quadruped gait network.

1. M. G. Crandall and P. H. Rabinowitz, *Bifurcation from Simple Eigenvalues*,
   Journal of Functional Analysis 8 (1971), 321–340. DOI
   [10.1016/0022-1236(71)90015-2](https://doi.org/10.1016/0022-1236(71)90015-2).
   Theorem 1.7, pp. 325–326; sufficient C^2 formulation above.
2. N. J. Kong, J. J. Payne, J. Zhu and A. M. Johnson, *Saltation Matrices:
   The Essential Tool for Linearizing Hybrid Dynamical Systems*, Proceedings
   of the IEEE 112(6) (2024), 585–608. [Author manuscript](https://arxiv.org/html/2306.06862v3),
   equation 9 and event assumptions 11.
3. S. A. Burden, S. S. Sastry, D. E. Koditschek and S. Revzen,
   *Event-Selected Vector Field Discontinuities Yield Piecewise-Differentiable
   Flows*. [Author manuscript](https://arxiv.org/html/1407.1775v3), definitions
   1–2 and theorem 3. Its discontinuous-vector-field domain is not a blanket
   theorem for arbitrary noninvertible resets or grazing.
