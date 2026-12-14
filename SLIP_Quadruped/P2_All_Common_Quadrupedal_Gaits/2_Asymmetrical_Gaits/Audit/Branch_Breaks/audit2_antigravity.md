# Antigravity (Gemini 4 Neon, Extra High) answer to the second audit, 2026-12-10

Question: `audit2_question.md`. Received through the Antigravity conversation store; text unchanged.

### Summary: where I agree and where I disagree

Your diagnosis of the apex breaks is right, and moving the canonical archive to `E_BL = 0` eliminates every body-coordinate break. However, I disagree with five parts of your reading and proposed architecture:

1. **Q1 (Chart smoothness):** `E_BL = 0` is indeed everywhere transversal to time-shift, and the timing-formulation Jacobian stays **non-singular right through $v_{\text{BL}} = 0$**. However, anchoring *on* an event does **not** make the 13-D record smooth across the whole family: it guarantees $\dot{\alpha}_j$ jumps whenever $E_{\text{TD},j}$ crosses $E_{\text{BL}}$ (your 11 breaks) and causes boundary-wrap failures whenever BL TD is tied (your 56 files).
2. **Q2 (The `-23.8 (with +19.7)` sequence & grazing boundaries):** A single grazing leg has a **rank-1** $1/v$ pole whose multiplier **must flip sign** across $v = 0$; seeing `-19.4` on one side and `-23.8 (with +19.7), -18.9, -16.0, -14.1` on the other points to a **second** leg (almost certainly BR) grazing in or near the same window. Also, $v_{\text{TD}} = 0$ is not the only grazing boundary: **tangential liftoff ($\dot{r}_i = 0$)** produces an identical $1/\dot{r}_i$ Floquet pole and marks tensile-stance inadmissibility, and **mid-swing scuffing** bounds admissibility without $v_{\text{TD}} \to 0$.
3. **Q4 (In-place bounding limit):** With $g = 1$ and finite $k_b, k_f$, a static standing equilibrium has strictly compressed springs ($r_{i,\text{eq}} < \ell$). An 8-event orbit where all legs lift off ($r_i = \ell$) cannot shrink to zero amplitude around it (without tensile stance); it instead hits a **finite-amplitude duty-factor $\to 1$ grazing boundary** ($\Delta t_{\text{swing}} \to 0$, $v_i \to 0$, $\dot{r}_i \to 0$) where fore/hind pitching cancels in $\ddot{y}$.
4. **Q5 (Misclassified & missing issues):** Reset coincidences and symmetric-gait ties are **not** section-independent singularities—the stride map is $C^1$ (in fact $C^2$ in body states) across ties of distinct legs. They only broke because the anchor sat *on* an event. Missing from your audit: tangential liftoffs ($\dot{r}_i = 0$), same-leg TD–LO collapse, single-shooting conditioning (your 68 unstable orbits), and left-right leg-relabeling conjugates at bifurcations.
5. **Q6 (Floquet registry):** Building a section registry (`apex`, `TD/leg`, `LO/leg`) for return-map FD Floquet is the wrong abstraction. On a no-flight bound, *all* TDs are tied, *all* LOs are tied, and $|\ddot{y}| = 0.003$; and *every* section's return map fails near $v_k = 0$. Use the **section-free monodromy matrix pencil $(A, B)$** (solved by QZ) evaluated at the midpoint of the longest inter-event gap.

---

### Q1. Global anchor & smoothness at $v = 0$

#### 1. Phase-condition transversality
Under the time-shift symmetry $\mathcal{S}_\tau(X, E_1,\dots,E_8, T) = (\Phi_\tau(X), E_1 - \tau,\dots,E_8 - \tau, T)$:
- For $\psi_{\text{ev}} = E_{\text{BL}} - c = 0$, $D\psi_{\text{ev}} \cdot v_{\text{shift}} = \partial E_{\text{BL}}/\partial \tau = -1$ **everywhere**, independent of $v_{\text{BL}}$, $\ddot{y}$, flight phase, or ties.
- For $\psi_{\text{apex}} = \dot{y}(0) = 0$, $D\psi_{\text{apex}} \cdot v_{\text{shift}} = \ddot{y}(0)$, which vanishes at every apex fold.

#### 2. Does the timing-formulation Jacobian lose rank at $v_{\text{BL}} = 0$?
**No — generically it stays full rank (rank 21 for the 22 equations, non-singular on the isoenergetic slice) right through $v_{\text{BL}} = 0$.**

*Proof.* Eliminate the 7 other (transversal) event times $E_{2..8}$ and restrict to a fixed-energy (12-D) shell $H(X) = E_0$ (removing the 1-D conserved-energy degeneracy so periodic orbits are isolated). With $E_{\text{BL}} = 0$, the remaining 13 equations in $(x \in \mathbb{R}^{12}, T)$ are $\tilde{\Psi}(R_{\text{BL}}(x), T) - x = 0$ and $h_{\text{BL}}(x) = 0$. Its Jacobian is
$$J_{\text{iso}} = \begin{pmatrix} M_0 - I & f^-(x) \\ \nabla h_{\text{BL}}(x) & 0 \end{pmatrix}, \qquad M_0 = D\tilde{\Psi} \cdot DR_{\text{BL}},$$
which has **no $1/v_{\text{BL}}$ anywhere** and is smooth at $v_{\text{BL}} = 0$. Writing $J_{\text{iso}}$ in a basis of $\ker(\nabla h_{\text{BL}})$ plus $f^-/v_{\text{BL}}$ and taking the Schur complement yields the exact identity (generalizing to all 8 events $\dot{g}_k \in \{v_i, \dot{r}_i\}$):
$$\det(J_{\text{timing, iso}}) = \pm \left(\prod_{k=1}^8 \dot{g}_k\right) \det(DP_{\text{iso}} - I)$$
for an event-timing phase condition $E_{\text{BL}} = c$, versus an extra factor of $\ddot{y}(0)$ for the apex phase condition:
$$\det(J_{\text{timing, apex, iso}}) = \pm\,\ddot{y}(0)\left(\prod_{k=1}^8 \dot{g}_k\right) \det(DP_{\text{iso}} - I).$$

At a tangential touchdown $v_{\text{BL}} \to 0$, let $w_{\text{BL}} = DR_{\text{BL}} f^- - f^+$ be the switching-time sensitivity vector. Because forces vanish at TD and body states don't reset, $w_{\text{BL}}$ vanishes on body and other-leg components, and on leg BL has $\alpha_{\text{BL}}$ component $-\Delta \dot{\alpha}_{\text{BL}}$ where (with $\theta_i = \phi + \alpha_i$):
$$|\Delta \dot{\alpha}_i| = |\dot{\alpha}_i^+ - \dot{\alpha}_i^-| = \frac{1}{\ell}\left|v_{x,\text{foot}}^- \cos\theta_i \pm v_i \sin\theta_i\right|.$$
At $v_{\text{BL}} = 0$, the foot generically has non-zero horizontal slip $v_{x,\text{foot}}^-$, so $w_{\text{BL}} \neq 0$. The saltation matrix $S_{\text{BL}} = DR_{\text{BL}} - \frac{1}{v_{\text{BL}}} w_{\text{BL}} \nabla h_{\text{BL}}$ gives $DP_{\text{iso}} = B + \frac{1}{v_{\text{BL}}} u c^T$ (rank-1 pole), so one multiplier diverges as $\lambda_{\max} \sim \frac{c^T u}{v_{\text{BL}}}$ while the others stay finite. Multiplying by $v_{\text{BL}}$ cancels the pole:
$$v_{\text{BL}} \det(DP_{\text{iso}} - I) \xrightarrow{v_{\text{BL}} \to 0} (c^T u)\prod_{j \ge 2}(\lambda_j - 1) \neq 0.$$
*(This cancellation also holds for simultaneous or half-stride symmetric double grazings $v_{\text{BL}} = v_{\text{BR}} = v$: $v^2$ cancels the $1/v^2$ from either two $O(1/v)$ multipliers or one $O(1/v^2)$ multiplier.)*

**Consequence:** In the timing formulation, the 1-parameter family $(X(s), E(s))$ is **analytic right through $v = 0$** (matching your smooth body coordinates). Where I qualify your reading: pinning the chart specifically to $E_{\text{BL}} = 0$ (rather than an interior time) still loses continuity in $\dot{\alpha}_j(0^-)$ whenever $E_{\text{TD},j}$ crosses $0$, because $\dot{\alpha}_j(t)$ itself has a step discontinuity at $E_{\text{TD},j}$.

---

### Q2. Tangential touchdown

#### 1. Is $|\lambda| \sim 1/|v|$ the universal saltation singularity?
**Yes — it is a coordinate-invariant property of the full-stride monodromy matrix $M$, so it appears at every Poincaré section.** Switching sections cannot remove it.

**However, check your example sequence carefully:**
> `-7.6, -9.7, -13.1, -19.4, [4 columns rejected], -23.8 (with +19.7), -18.9, -16.0, -14.1`

For a **single** grazing leg ($v_{\text{BL}} \to 0$, all other $v_j$ bounded away from 0), $DP = B + \frac{1}{v_{\text{BL}}} u c^T$ sends **one** real multiplier to $\infty$ as $\lambda_1 = \frac{c^T u}{v_{\text{BL}}} + O(1)$, which **must flip sign** across $v_{\text{BL}} = 0$, while all other 7 multipliers approach finite limits. It cannot by itself produce a decaying negative tail `-23.8, -18.9, -16.0, -14.1` on the opposite side of $v = 0$ from `-7.6, ..., -19.4`.

The simultaneous appearance of `-23.8` and `+19.7` right after the gap is the signature of a **rank-2 $1/v$ pole** (two legs grazing together or nearly together inside that 4-column window — almost certainly BL and BR):
- If BL and BR touch down together (or close in time), $\nabla h_{\text{BR}} \cdot w_{\text{BL}} = 0$ (no instantaneous cross-coupling), so $S_{\text{BR}} S_{\text{BL}}$ has **no** $1/(v_{\text{BL}}v_{\text{BR}})$ term — only a rank-2 $O(1/v)$ pole! By left-right symmetry, the two diverging multipliers scale as $\lambda_\pm \sim (a \pm b)/v$. Whenever $|b| > |a|$, the two residues have **opposite signs**, so on *both* sides of $v = 0$ one diverging multiplier is large negative and the other is large positive (matching `-23.8` with `+19.7` and constant $|\lambda|_{\max}|v|$).
- *(By contrast, in a half-stride symmetric trot/pace where $M = H^2$ and $v_{\text{BL}} = v_{\text{BR}} = v$ half a period apart, $\lambda_{\max} = \mu_{\max}^2 \sim \gamma^2/v^2$ would scale as $1/v^2$ and stay positive on both sides.)*

**Quick diagnostic:** check $v_{\text{BR}}$ (and plot the two largest multipliers on *both* sides of the 4-column window) on that branch.

#### 2. Is $v = 0$ the grazing boundary of the admissible set, with everything beyond it unphysical?
- **Locally on the $v > 0$ side: yes.** If $h_i(E_{\text{TD}}^-) = 0$ and $v_i = \dot{h}_i(E_{\text{TD}}^-) > 0$, then $h_i(E_{\text{TD}} - \epsilon) = -v_i\epsilon + O(\epsilon^2) < 0$, so the swing foot is strictly underground immediately before TD. Along the smooth algebraic branch, the local minimum of $h_i(t)$ stays $\le 0$ on both sides ($h_{\min} \approx -v_i^2/(2\ddot{h}_i^-)$ for $\ddot{h}_i^- > 0$): at $v_i = 0$ the timing solver smoothly switches from tracking the descending root $t_-$ to tracking the ascending root $t_+$.
- **Two caveats (where I disagree with "the" boundary / "everything beyond it"):**
  1. It is only **one of three** admissibility boundaries. A leg can also violate admissibility via **mid-swing scuffing** ($h_i(t^*) = \dot{h}_i(t^*) = 0$ at an interior swing time $t^*$ while $v_{\text{TD}} < 0$ stays bounded away from 0) or **tangential liftoff** ($\dot{r}_i(E_{\text{LO}}^-) = 0$, beyond which the leg pulls in tension $r_i > \ell$ before LO and penetrates the ground immediately after LO since $\dot{h}_i(E_{\text{LO}}^+) = \dot{r}_i \cos\theta_i$).
  2. Globally along a branch, $v_i(s)$ can cross $0$ into $v_i > 0$ and later cross back to $v_i < 0$, so an inadmissible segment can bridge two physically valid pieces of a branch.

#### 3. Stability and bifurcation detection when $\lambda \to \infty$
- **Stability:** Near $v_i = 0$, $|\lambda_{\max}| \sim |\gamma|/|v_i| \to \infty$, so the orbit is **strictly unstable** in a neighborhood of the grazing point. Any stable branch must lose stability *before* reaching $v_i = 0$. (On the physical one-sided system, $1/|v_i|$ is the exact derivative of the Nordmark square-root grazing map $\sqrt{-2 h_{\min}/a_i}$ evaluated on the impacting side.)
- **Bifurcation detection trap:** When a single multiplier jumps from $-\infty$ to $+\infty$:
  - $\det(DP_{\text{iso}} - I)$ changes sign (through $\infty$, not $0$) $\Rightarrow$ **false fold / pitchfork / transcritical detection!**
  - $\det(DP_{\text{iso}} + I)$ changes sign (through $\infty$, not $0$) $\Rightarrow$ **false period-doubling detection!**
  - The counts of multipliers in $(-\infty, -1)$ and $(+1, +\infty)$ both change by 1, while the total number of unstable multipliers ($|\lambda| > 1$) is unchanged.
  - In the **timing formulation**, $v_i = 0$ is **not** a bifurcation (no branch spawns; $\det J_{\text{timing, iso}} \neq 0$). In the **physical hybrid system**, it is a **grazing (discontinuity-induced) boundary** where the 8-event orbit terminates.

#### 4. How the code should treat $v_i = 0$ (and $\dot{r}_i = 0$)
1. **Continuation:** Let the timing solver step smoothly through $v_i = 0$ (it is nonsingular there), detect zero-crossings of all four $v_i$ and four $\dot{r}_i$ via dedicated grazing test functions, and locate exact grazing points by bisection/secant so the admissible boundary is recorded sharply.
2. **Floquet & bifurcation test functions:** Do **not** compute $DP$ by dividing by $v_i$ (which destroys the 4-column window). Use the **monodromy pencil $(A, B)$** (see Q6(b)):
   - QZ (`eig(A, B)`) tracks $\beta_j / \alpha_j = 1/\lambda_j$ smoothly through $0$ with **zero rejected columns** and keeps all other 7 multipliers accurate to full precision right at $v_i = 0$.
   - Detect $\lambda = +1$ and $\lambda = -1$ bifurcations from the **pole-free** pencil determinants (equivalently multiplying $\det(DP_{\text{iso}} \mp I)$ by $\prod_{k=1}^8 \dot{g}_k$), which never change sign at $\dot{g}_k = 0$.

---

### Q3. Reset coordinates

Compare your three options:

- **Option 2 (store a reduced 8-D state): No.** Do not conflate the **full-stride return-map rank (8)** with the **instantaneous Cauchy state dimension**. At $t = 0$ with $s$ legs in stance, forward integration requires $5 + s\cdot 1 + (4-s)\cdot 2 = 13 - s$ numbers (up to 13 in flight, 11 at BL TD when the other 3 legs are in swing), because every swing leg solves a 2nd-order ODE. Storing 8 numbers cannot be integrated forward without solving an implicit reconstruction BVP.
- **Option 3 (a storage convention keeping the 13-D instantaneous record continuous): Impossible cleanly.** On the $E_{\text{TD},j} = 0^+$ side, the integrator *needs* $\dot{\alpha}_{j,\text{swing}}(0^-)$; once leg $j$ is deep in stance at $t = 0$, no canonical "swing velocity at $t = 0$" exists. Any workaround either breaks self-contained forward integration or stores multi-time data.
- **Option 1 (store full 13-D $X(0^-)$ + $E, T$, and mask dead coordinates in checks/plots): Right practice.**
  - **Storage:** Always store the exact 13-D left-limit Cauchy state $X(0^-)$ plus $(E_1,\dots,E_8, T)$ so every record integrates directly with zero unpacking logic.
  - **Continuity check:** Check the **9 everywhere-continuous state coordinates** $(\dot{x}, y, \dot{y}, \phi, \dot{\phi}, \alpha_{\text{BL}}, \alpha_{\text{FL}}, \alpha_{\text{BR}}, \alpha_{\text{FR}})$, period $T$, and the **8 circular event phases** $E_k/T \pmod 1$ (shortest arc distance on $S^1$). Check $\dot{\alpha}_j$ **only when leg $j$ is strictly in swing (neither stance nor tied TD) at both adjacent orbits**.
  - Because a TD crossing $E_{\text{TD},j} = 0$ always has leg $j$ in swing on one side and stance (dead) on the other—and $\dot{\alpha}_j$ is continuous across LO—this removes all 11 false reset-crossing breaks while still catching your 1 real coarse step (via both continuous states and circular event phases).

---

### Q4. No flight & small-amplitude normalisation

#### 1. Does losing the flight phase bring a genuinely new singularity?
**No**, provided the flight phase vanishes via a **distinct-leg** LO–TD coincidence ($E_{\text{LO},i} = E_{\text{TD},j}$, $i \neq j$). Because leg forces vanish at both events and the resets act on disjoint legs, the stride map is $C^1$ (and $C^2$ in body states) across the transition from flight to double/multi-stance.

The genuinely new degenerate boundaries that *can* be reached in the no-flight regime are **same-leg** event collapses:
- **Zero swing duration** ($E_{\text{TD},i} - E_{\text{LO},i} \to 0^+$, duty factor $\to 1$), where $\dot{r}_{\text{LO},i} \to 0$ and $v_{\text{TD},i} \to 0$ simultaneously as the leg approaches permanent stance;
- **Zero stance duration** ($E_{\text{LO},i} - E_{\text{TD},i} \to 0^+$, duty factor $\to 0$), where the leg barely taps the ground;
- **Leg hyper-compression** ($r_i \to 0$), where kinematic $\dot{\alpha}_{i,\text{stance}} \propto 1/r_i$ blows up.

#### 2. In-place bounding & transversality normalisation
First, a physical sanity check: at static standing equilibrium under $g = 1$ with finite $k_b, k_f$, every supporting spring is compressed ($r_{i,\text{eq}} < \ell$). An 8-event orbit where all four legs lift off ($r_i = \ell$) cannot approach that equilibrium with zero oscillation amplitude unless legs go into tension. Instead, an in-place no-flight bound approaches the **finite-amplitude duty-factor $\to 1$ grazing boundary** of the all-stance pitching mode: $\Delta t_{\text{swing}} \to 0$ sends all four $|v_i| \to 0$ and $|\dot{r}_i| \to 0$, while nearly out-of-phase fore/hind spring forces cancel in $F_y$, driving $|\ddot{y}| \to 0$ even though pitch $\phi(t)$ still has finite amplitude.

For **normalising section transversality** of any section $g(X) = 0$ (apex, TD, or LO), the raw rate $|\dot{g}| = |\nabla g \cdot f|$ is the wrong metric because the condition number of the Poincaré projection $\Pi = I - \frac{f\,\nabla g}{\nabla g \cdot f}$ is $\|\Pi - I\|_2 = \frac{\|f\|\,\|\nabla g\|}{|\nabla g \cdot f|}$. Use the **dimensionless incidence sine** (with state-scaling matrix $D$ if coordinates aren't already $O(1)$):
$$\sin\theta_{\text{trans}} = \frac{|\nabla g(X) \cdot f(X)|}{\|\nabla g(X)\|\,\|f(X)\|} \in [0, 1].$$
Look at what this cleanly separates:
- **True small-amplitude harmonic limit ($A \to 0$):** $|\dot{g}| = O(A)$ and $\|f\| = O(A)$ shrink together, so $\sin\theta_{\text{trans}}$ stays **$O(1)$** (the section is geometrically well-conditioned; only the FD step size $\epsilon$ needs to scale with orbit excursion $\Delta X$).
- **Genuine grazing / apex fold / pure-pitching mode ($\|f\| = O(1)$ while $|\dot{g}| \to 0$):** $\sin\theta_{\text{trans}} \to 0$ cleanly flags real geometric loss of transversality (e.g. showing that $\dot{y} = 0$ and $h_i = 0$ are genuinely poor sections on a near-pure-pitching in-place bound, whereas a pitch section $\phi = 0$ would have $\sin\theta_{\text{trans}} = O(1)$).

Separately, for **dynamical saltation blowup** at an event $g_k = 0$ (distinct from section choice!), the dimensionless singular norm is $\frac{\|w_k\|\,\|\nabla g_k\|}{|\dot{g}_k|}$ — for TD, $\approx \frac{|\Delta\dot{\alpha}_i|\,\|\nabla h_i\|}{|v_i|}$. Notably, in an in-place zero-swing limit ($\Delta t_{\text{swing}} \to 0$), a leg leaves the ground with zero foot velocity ($v_{x,\text{foot}}(E_{\text{LO}}^+) \to 0$), so both $\Delta\dot{\alpha}_i$ and $v_i$ are $O(\Delta t_{\text{swing}})$ and their ratio can stay $O(1)$ even while $|v_i| \to 0$ — completely unlike a running tangential TD where $v_{x,\text{foot}}^- = O(1)$ drives $|\lambda| \sim 1/|v_i| \to \infty$.

---

### Q5. Is the section the only problem?

#### 1. Audit of your two lists (reclassifications & missing items)
- **Misclassified as section-independent:**
  - *Reset coincidences* and *ties in symmetric gaits* (distinct legs): the stride flow is $C^1$/$C^2$ across them. The 11 state jumps and 56-file TD-FD failures are **section/anchor-dependent** artifacts of placing $t = 0$ on an event.
- **Missing section-independent issues:**
  1. **Tangential liftoffs ($\dot{r}_i(E_{\text{LO}}^-) = 0$):** Even though $\dot{\alpha}_i$ is continuous at LO, $\ddot{\alpha}_i$ jumps (stance kinematics $\to$ swing pendulum), so $w_{\text{LO}} = f^- - f^+ \neq 0$ (in the $\dot{\alpha}_i$ component) and $S_{\text{LO}} = I - \frac{w_{\text{LO}}\nabla r_i}{\dot{r}_i}$ has the **same $1/\dot{r}_i$ Floquet pole** as TD grazing, while marking tensile-stance / post-LO ground-penetration inadmissibility.
  2. **Mid-swing ground penetration** ($h_i(t^*) = 0$ strictly inside swing) and **same-leg TD–LO collapse** (duty factor $\to 0$ or $1$).
- **Missing section-dependent / representation issues:**
  3. **Anchor-dependent single-shooting error amplification:** Your 68 unstable orbits jumping from $\le 10^{-8}$ to $3.6\times 10^{-5}$ residual upon re-anchoring reflect non-normal transient growth $\|M(t_0)\|$ depending on $t_0$. On strongly unstable branches, single shooting from any fixed anchor eventually loses precision; **multiple shooting** over the 8 inter-event segments removes this.
  4. **Discrete symmetry / leg-relabeling conjugates:** When a child branch breaks left-right symmetry (or half-stride symmetry), it has conjugate copies (e.g. BL-leading vs BR-leading). Even with a global `E_BL = 0` anchor, a child stored with BL/BR swapped relative to its parent will not coincide in leg-specific coordinates.

#### 2. Gait suspension letter (G / E / N)
**No — a single suspension letter is mathematically ill-defined for a two-flight gait** (e.g. bounding or rotary galloping with one gathered and one extended flight) and meaningless for a zero-flight gait (your 4,178 orbits). Picking one apex arbitrarily forces 17,921 orbits to flip letters when two flight apexes trade height.

**Section-free definition:**
1. Partition the cyclic stride $S^1 = \mathbb{R}/T\mathbb{Z}$ into maximal **aerial (flight) intervals** $I_m = (t_{m,\text{start}}, t_{m,\text{end}})$ where all 4 legs are in swing. This partition is strictly time-shift invariant.
2. On each flight interval $I_m$ of duration $\Delta t_m > 0$, compute the **flight-averaged** (or interval-midpoint) posture score $\bar{s}_m = \frac{1}{\Delta t_m}\int_{I_m} s(t)\,dt$, using your existing fore/hind $\sin\alpha$ spread formula $s(t)$ (avoids even needing $\dot{y} = 0$ inside a brief flight).
3. Assign the discrete label **per flight interval**:
   - 0 flights $\to$ `none` (grounded);
   - 1 flight $\to$ `G`, `E`, or `N` on $I_1$;
   - 2 flights $\to$ a pair such as `GE`, `GG`, `EE` (either as an unordered multiset for gait class, or tagged intrinsically by the bounding leg events, e.g. post-hind flight vs post-fore flight).
4. Store the continuous section-free tuples $(\Delta t_m / T, \bar{s}_m)$ so classification thresholds never corrupt the archive.

---

### Q6. Architecture recommendations & pitfalls

The cleanest design **decouples four jobs that are currently conflated** — archive storage, continuation solving, Floquet/bifurcation analysis, and bifurcation plotting:

#### (a) Stored representation: **one global anchor (`E_BL = 0`) for all files**
- **Recommendation:** Store every file at the single canonical anchor `E_BL = 0` (full 13-D left-limit state $X(0^-)$ + 8 event times $E$ + $T$), polished after re-anchoring.
- **Why:** BL TD exists on every 8-event orbit (including all 20 no-flight files), gives 0 breaks in body coordinates and $\alpha_i$, and makes two records of the same orbit directly comparable across files without per-branch anchor metadata.
- **Pitfalls:**
  - **Do not snap $|E_j| < 10^{-8}T$ to `0` destructively in stored data.** $10^{-8}T$ is larger than solver tolerance and close to FD step sizes, creating artificial dead zones when an asymmetric branch crosses $E_j = 0$. Keep exact floating-point $E_j \in [0, T)$ (with $E_{\text{BL}} = 0$ exact), and handle near-ties in the integrator cleanly by sorting events (see (d)).
  - **Always polish after re-anchoring** (especially on unstable branches — your 68 orbits). If single-shooting polish ever struggles ($|\lambda|_{\max} \gtrsim 10^6$), polish with 8-segment multiple shooting and extract $X(0^-)$ at the end.

#### (b) Floquet policy: **drop section-FD Floquet; use the section-free monodromy pencil $(A, B)$**
- **Primary recommendation:** Do **not** compute Floquet multipliers through a section registry at all. Neither "one per branch" nor "best per orbit" handles all orbits cleanly: a no-flight bound has tied TDs, tied LOs, *and* $|\ddot{y}| = 0.003$; and *every* Poincaré section's return-map FD breaks in the 4-column window around $v_k = 0$ (and $\dot{r}_k = 0$).
- **Concrete method (reuses your existing timing integrator directly):**
  1. Shift the orbit forward to $t_0 =$ **midpoint of the longest inter-event gap** (pigeonhole principle guarantees distance $\ge T/16$ from all 8 events — zero boundary wraps, zero ties at $t = 0$).
  2. Integrate at **fixed $T$ and fixed prescribed event times** $E_1,\dots,E_8$ (sorting events by time on each call so perturbations across ties are $C^2$-smooth; **no inner root-finding!**). Compute the sensitivities $(D_X\Phi, D_E\Phi, D_X F_{\text{ev}}, D_E F_{\text{ev}})$ by central FD (or variational equations) — 21 perturbations total (or $21 - s$ after dropping the $s$ stance-leg $\dot{\alpha}_j$ zero columns/rows at $t_0$).
  3. Solve the generalized eigenvalue problem $A v = \lambda B v$ via QZ (`eig(A, B)`):
     $$A = \begin{pmatrix} D_X \Phi & D_E \Phi \\ D_X F_{\text{ev}} & D_E F_{\text{ev}} \end{pmatrix}, \qquad B = \begin{pmatrix} I_{13} & 0 \\ 0 & 0 \end{pmatrix}.$$
  4. **Built-in self-checks (reject nothing blindly):** verify $(A - B)[f(X(t_0)); -\mathbf{1}_8] \approx 0$ (flow mode $\lambda = 1$), $[\nabla H(X(t_0)), 0](A - B) \approx 0$ (energy mode $\lambda = 1$), 8 structural $\infty$ modes ($\beta = 0$), and 4 zero modes ($\alpha = 0$). Extract the remaining 8 non-zero multipliers (7 non-trivial + 1 energy).
  5. **Right through $v_k = 0$ / $\dot{r}_k = 0$:** QZ smoothly moves one $\beta_j$ through $0$ ($1/\lambda_j \to 0$) while returning all other 7 multipliers to full precision with **no rejected 4-column window**.
  6. **For extreme instability ($|\lambda|_{\max} \gtrsim 10^6$):** upgrade the exact same pencil to an 8-segment multiple-shooting block-cyclic pencil (periodic QZ) so errors never grow across a full period.
- **If you still keep a section-FD implementation as an independent cross-check:** use **most regular untied section per orbit** (maximizing $\sin\theta_{\text{trans}} = \frac{|\nabla g\cdot f|}{\|\nabla g\|\,\|f\|}$, disqualifying any TD/LO with another event within $10^{-3}T$), since Floquet multipliers are conjugacy invariants and switching sections between orbits does not break them.

#### (c) Plot coordinates of the bifurcation diagram: **section-free invariants**
- **Recommendation:** Never use raw section-evaluated state coordinates for the primary bifurcation diagram. Plot **time-shift-invariant observables** so identical orbits always land on the exact same point:
  - **Horizontal axis:** mean forward speed $\bar{v}_x = \Delta x / T$ (or energy $E$).
  - **Vertical axis (overview):** period $T$, energy $E$, mean duty factor $\bar{\beta}$, total flight fraction $\Delta t_{\text{flight}}/T$, or torso excursion $\max y - \min y$, $\max\phi - \min\phi$.
  - **Vertical axis (unfolding symmetry-breaking child branches):** relative leg phases $\Delta\varphi_{\text{hind}} = \text{wrap}_{[-0.5, 0.5)}((E_{\text{TD,BR}} - E_{\text{TD,BL}})/T)$, $\Delta\varphi_{\text{fore}}$, $\Delta\varphi_{\text{fh}}$, or duty-factor asymmetries $\beta_{\text{BL}} - \beta_{\text{BR}}$.
- **Pitfalls:**
  - Fully left-right symmetric invariants ($E, T, \bar{\beta}$) fold both arms of a pitchfork onto one half-parabola (still visibly meeting the parent).
  - Circular phase lags wrap at $\pm 0.5$ (use $\cos(2\pi\Delta\varphi)$ / $\sin(2\pi\Delta\varphi)$, or unwrap each branch starting from the parent's value).
  - If a child branch splits from an *asymmetric* parent, ensure child seeding preserves the parent's leg labeling so leg-specific phases visibly join.

#### (d) Continuation phase condition: **interior event-timing phase condition (neither apex nor pinned `E_BL = 0`)**
- **Recommendation:** Use a linear event-timing phase condition
  $$E_{\text{BL}} - E_{\text{BL}}^{\text{ref}} = 0 \qquad \text{or} \qquad \frac{1}{8}\sum_{k=1}^8 (E_k - E_k^{\text{ref}}) = 0$$
  while keeping the continuation base time $t = 0$ **strictly in the interior of an inter-event gap** (re-centering $t = 0$ to the midpoint of the longest gap *between* continuation steps only if any event drifts within, say, $0.05 T$ of $0$ or $T$). Re-anchor a copy to `E_BL = 0` only when writing to the archive.
- **Why this beats both alternatives:**
  - Beats **apex** ($\dot{y}(0) = 0$): shift derivative is identically $-1$ everywhere (never singular at apex folds, no-flight orbits, or small $\ddot{y}$).
  - Beats **pinned `E_BL = 0` inside Newton**: keeping all 8 events strictly inside $(0, T)$ means another leg's $E_{\text{TD},j}$ crossing $E_{\text{BL}}$ never wraps across $t = 0$, $\dot{\alpha}_j(0)$ never jumps mid-step, tied touchdowns ($E_{\text{BL}} = E_{\text{BR}}$) stay $C^2$-smooth (with time-sorted events in the integrator), and the converged continuation Jacobian **already contains the monodromy pencil $A$ for free** (drop the phase row and $T$ column, add $I_{13}$ to the top-left block).

---

*Note on scope/risks:* All conclusions are derived analytically from the stated model and summary statistics without inspecting your branch files or integrator code; verify two assumptions directly against your codebase—(1) that your timing integrator sorts events by time rather than assuming a fixed sequence during perturbations, and (2) whether $v_{\text{BR}}$ also vanishes in the 4-column window of your `-23.8 (with +19.7)` example branch.