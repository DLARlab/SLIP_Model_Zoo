# Antigravity (Gemini, model tier "pro") answer, 2026-12-10

Received through the Antigravity conversation API; text unchanged.

### Q1
Mechanisms (a)–(c) genuinely produce stored-state jumps without missing orbits, so your conclusion is likely right—**but evidence (1, 2, 5) has one contradiction and two gaps:**

1. **Contradiction in (1) ("and vice versa"):** At a `2→1` break, orbit $k$ is stored at dying apex $A_k$ while orbit $k+1$ has only $B_{k+1}$. Comparing $B_{k+1}$ to the nearest apex of $k$ ($B_k$) gives ~1 step, **but the reverse cannot**: $k+1$ has *no* apex near $A_k$. Unless "and vice versa" meant only the `1→2` side or full-trajectory matching, verify what was actually compared.
2. **Insufficient uniqueness in (1, 2) and multi-step gap in (5):** A `0.3–1.9`-step shift and needing `1–4` continuation steps to bridge the break do not rule out skipping a small fold, thinned steps, or jumping onto a symmetry-conjugate/bifurcated branch (which can share identical mean speed, $T$, energy, and Floquet moduli).

**Additional checks required:**
- Re-anchor orbits $k$, $k+1$, and run (5)'s intermediates onto a **common surviving transversal event** (e.g., a shared TD/LO) or phase-aligned full trajectories. Verify $O(1\text{-step})$ continuity across **all 13 state components, all 8 event times (identical hybrid mode order), all 7 parameters**, and tangent alignment ($\langle v_k, v_{k+1}\rangle > 0$).
- Explain why (5) took `1–4` steps instead of `1`, and check that all TD/LO events stay transversal ($\dot{g}_e \neq 0$) across the break (ruling out physical grazing).

---

### Q2
**No.** No single-valued, globally defined apex choice can guarantee continuity across general gait families.

- **(a) Rule switch — avoidable.** Purely an artefact of changing the selection criterion at BD2 thresholds (`0.3`/`0.7`).
- **(b) Key crossing — locally avoidable, globally not.** Tracking a single labeled apex removes key crossings on branches where that apex persists everywhere. However, any stateless `argmax` rule jumps when peaks swap rank, and globally on loops permuting symmetric apexes (monodromy of a multi-sheeted cover) no continuous single-valued section exists.
- **(c) Apex born or lost — unavoidable.**
  - *Smooth birth/death* ($\dot{y}=0, \ddot{y}=0, \dddot{y}\neq 0$): a local max and min collide in a fold; the apex sheet terminates and cannot be continued past the fold.
  - *Event collision* ($\dot{y}=0$ meets TD/LO where $\ddot{y}$ jumps from $<0$ to $>0$): since body velocities are continuous ($y \in C^1$), a local max requires $\ddot{y} \le 0$ on both sides, so it annihilates at the boundary.
  - Any branch going $\{A\}\to\{A,B\}\to\{B\}$ has **no** apex surviving end-to-end, forcing a jump.
  - *Subtlety:* Under `argmax y`, a peak cannot die while strictly global-max (nearby points exceed $y(t_*)$ at both $\ddot{y}=0$ and sign-changing corners), so `argmax y` merely converts (c)-deaths into earlier (b)-crossings—still discontinuous. `argmax dphi` hits (c) directly.

---

### Q3
Let $h(z)=\dot{y}$, so $\dot{h}=\ddot{y}$, and let $M$ be the full-period monodromy matrix (including saltation matrices $S_e$ at TD/LO events). On $\Sigma_{\text{apex}}$:
$$\nabla\tau = -\frac{\nabla h\,M}{\ddot{y}}, \qquad DP_\Sigma = \left(I - \frac{f\nabla h}{\ddot{y}}\right)M\Big|_{\ker\nabla h}.$$

- **Section-independence:** While the orbit sits strictly inside a smooth mode ($\ddot{y}\neq 0$) with transversal events, saltation matrices satisfy $S_e f_- = f_+$, giving $Mf = f$. Linear algebra then guarantees that the $n-1$ nontrivial eigenvalues of the **exact** $DP_\Sigma$ equal those of $M$ and remain section-independent even for small $|\ddot{y}|$. At $\ddot{y}=0$ strictly, $DP_\Sigma$ does not exist (return time has a square-root singularity), though $M$ and the orbit's true Floquet multipliers stay smooth. At a transversal event where $\ddot{y}$ changes sign, $P_\Sigma$ is undefined on one side, while $M_\pm$ still share the same multipliers.
- **Does this explain point 4?** **Yes.** Even before $\ddot{y}=0$, the oblique projection scales as $O(1/|\ddot{y}|)$, making $DP_\Sigma$ severely ill-conditioned. Worse, **finite-differencing** $P_\Sigma(z_0+\epsilon e_j)$ pushes perturbed trajectories past the fold (missing the dying apex) or across the nearby TD/LO event—causing bogus slopes or failed return-map hits specifically on those 1–2 columns.

---

### Q4
**Do not leave as is (v)**: it creates false plot gaps and breaks Floquet near dying apexes.

**Recommendation — separate solver/Floquet from visualization, and combine (ii) + (i) (with optional (iii)):**
1. **Fix Floquet separately:** Compute multipliers from $M$ (with saltation matrices) anchored at a **healthy transversal section** (e.g., the apex with largest $|\ddot{y}|$ farthest from events, or a transversal TD). This removes point 4 without changing stored orbits.
2. **Adopt (ii) for branch storage/plots:** Track one apex by continuity with hysteresis, switching preemptively before $|\ddot{y}|$ or time-to-event nears zero. This eliminates all (a) and (b) breaks and avoids near-singular sections.
3. **Add (i) (plus optional (iii)) for remaining (c) jumps:** Classify unavoidable (c) switches via full-orbit/nearest-apex checks and draw a dotted connector, keeping unverified breaks as gaps. Use (iii) only as a single-branch inspect toggle (too cluttered across 17 branches).
4. **Canonical apex & junctions (key downside):** Tracking removes canonical uniqueness on stored points, so keep canonical apex as derived metadata—**but** note that canonical matching itself fails when branches meet near a BD2 threshold or key crossing, so match candidate junctions against *all* apexes (or event-aligned trajectories).
5. **Reserve (iv)** (integral phase condition or fixed TD) for the **internal continuation solver**; as a primary plotted state, integral phase sacrifices physical clarity and a fixed TD fails if a gait drops or grazes that leg.

*Skipped/not checked:* No codebase, saved branches, or solver tolerances were inspected; conclusions assume the stated piecewise-smooth SLIP model with isolated transversal events (risk: an unverified true grazing bifurcation or branch jump in the raw data cannot be excluded without the Q1 checks).