# Breaks in the BG2 and GG2 lines (2026-12-10)

**Question.** In the GUI, BG2 and GG2 are drawn in pieces. Are there jumps in the solution
manifold, is that mathematically right, and should it be fixed?

**Answer.** No orbits are missing. Every break is the *stored apex* moving to another apex of the
same orbit. The GUI draws three of the 13 apex states, so the drawn point jumps while the orbit
moves by one ordinary step. The data are right. What could be better is the choice of apex for
storage, the plot, and the Floquet computation next to an apex fold (below).

## The 11 breaks

`branch_breaks.csv` lists them (17 BG2/GG2 files, the four tree sets and the legacy J 2 set):

| reason the stored apex moved | breaks | where |
|---|---|---|
| rule switch: the hind–fore mid-stance gap enters the 0.3–0.7 window, so the key changes from height to pitch rate | 3 | `C2_BG2_H` at ll 0.65, 0.70, 0.80 |
| key crossing: two apexes swap order (heights, or pitch rates) | 2 | `C2_BG2` J 2 col 30; `C2_GG2_H` ll 0.70 col 450 |
| an apex is born or dies | 6 | `C2_GG2` J 2 (tree 480, 603; legacy 746, 896, 1328); `C2_GG2_H` ll 0.70 col 480 |

At every break, quantities that do not depend on the stored apex step normally:

| check | jump step / neighbouring steps |
|---|---|
| mean speed, period, energy | 0.82–1.70 |
| three largest Floquet multipliers (where both columns are accepted) | 0.98–1.00 |
| full orbit at the BL touchdown (13 states, 8 event phases on the circle, period) | 1.00–1.01; 1.57 and 3.29 where the continuation step size itself changes |
| direction of the branch at that section (cosine of successive tangents) | 0.987–1.000 |
| stored apex state (BranchBreaks: step / median step) | 33–715 |

A continuation started from the two columns before each break, at half the median step
(`RepairBranchJumps_Quadruped_v2` with `SectionFactor` 0, so every break is treated as a hole),
matches an apex of the column after the break with its first new point, at all 11 breaks. The one
real hole found on 2026-12-09 (legacy `C2_BG2`, speed 10.62–11.25) is filled.

**How apexes are born and die here.** Leg forces are zero at touchdown and liftoff (≤ 5e-12), so
the body's acceleration is continuous at contact events. Every apex that appears or disappears
does so in a smooth fold (ÿ → 0, apex and height minimum meet) inside a one-leg stance, 0.02–0.09
of a stride from the nearest event. The pitch-rate key picks the apex next to the fold: next to the
break the stored apex has ÿ = −0.002 to −0.14, against −1 in flight. Floquet is rejected for the
2–4 columns stored there, because that section is almost tangent to the orbit.

## Three audits compared

The same question (`audit_question.md`) went to ChatGPT (chat mode, "6 Pro") and Antigravity
("pro"). Their answers are `audit_chatgpt.md` and `audit_antigravity.md`.

| | Claude (with the data) | ChatGPT | Antigravity |
|---|---|---|---|
| breaks are the stored apex moving, no orbit missing | yes; checked at a touchdown section and by a half-step continuation bridge | strongly supported, not proved; asks for a regular-phase bridge with step halving; proof needs validated continuation | likely right; asks for a check at a shared transversal event and tangent alignment |
| flaw found in the question | — | "entering stance does not destroy an apex"; ÿ = −g in flight, so a fold cannot happen in flight; saltation ≠ I in general | "vice versa" claim impossible at a 2→1 break (right: the measure is the smaller of the two directions) |
| (a) rule switch avoidable | yes | yes | yes |
| (b) key crossing avoidable | yes, by tracking one apex | yes, by tracking one apex | locally yes |
| (c) apex born or lost avoidable | on 15 of 17 branches yes (another apex lasts); not on GG2 at J 2 | not necessarily: trace the apex tracks, counts are not enough | no (argument uses an acceleration jump at events, which this model does not have) |
| Floquet failure next to the fold | ill-conditioned section; data agree | DP = (I − f·Dh/ÿ)Φ blows up as ÿ → 0; verify the rejection reason | same formula; finite differences cross the fold |
| recommendation | (ii) + (i), regular section for Floquet | (ii) + (iv), (i) for confirmed switches, (iii) as a check | (ii) + (i), Floquet at a healthy section, (iv) for the solver only |
| all three | reject leaving it as is (v) | | |

My question had one error: it said the body's acceleration jumps at contact events. It does not
(zero leg force at touchdown and liftoff). Antigravity's argument for (c) relied on that.
ChatGPT's correction matches the data.

**Effect of tracking one apex (option ii, tested, not applied).** Keep the apex closest to the
previous column. Switch only when it disappears or its ÿ rises above −0.05 (event gap ≥ 1e-4 of a
stride, as in `ApexStructure`). Result:

- 15 of the 17 branches keep one apex from end to end.
- `C2_BG2` at J 2 has one switch, where its apex really ends (col 107).
- `C2_GG2` at J 2 still has 2 switches (tree) and 3 (legacy) when switching only on real loss:
  every apex there is born or dies somewhere along the branch.

So 8 of the 11 breaks would disappear, and no stored column would sit at a near-fold apex.

## What to fix

1. **Nothing to trim or fill.** All 11 breaks are continuous orbits.
2. **Plot (small).** Classify each break with `BranchJumps` when the line is drawn. Join a
   "section" break with a dotted connector ("same orbit, other apex"). Keep a gap only for a
   "hole". All three audits agree on this.
3. **Floquet (small).** For a column stored at an apex with |ÿ| < 0.05, compute the multipliers at
   a regular apex of the same orbit. Regular sections give the same spectrum. This fills the 1–2
   rejected columns at each GG2 fold.
4. **Storage (larger, a decision).** Store each branch at a tracked apex with that transversality
   guard. Keep the canonical apex in `section_info` for identification. Junction matching already
   uses `OrbitSignature`, which does not depend on the apex. But every stored branch would be
   re-anchored (rows 1–21; same columns), Floquet eigenvectors recomputed, and readers of the stored
   apex (`Gait_Identification`, the GUI) checked.
5. **Not as the stored state:** plotting all apexes (iii; clutter), or a touchdown section (iv; in
   bounds BL and BR touch down together). Item 5 is revisited below (*Backup plan*): a tie is no
   problem for storage, only for a touchdown-section Floquet map.

The main `README.md` said the pitch-rate rule applies at mid-stance gaps of 0.3–0.5; the code
(`PoincareSectionRegulation`, `Regime`) uses 0.3–0.7. Fixed in the README on 2026-12-10.

---

# Backup plan: store and analyse at BL touchdown (second audit, 2026-12-10)

**Question.** Would switching the Poincaré section from the canonical apex to BL touchdown fix
the breaks everywhere: in storage, in the solution manifold, in Floquet and in the plots? Or does
the zone without flight bring problems no section can fix? Is the section definition the only
problem?

**Short answer.** BL touchdown is a better *storage anchor* than the canonical apex, and it
removes every break in the body coordinates. It does not fix everything, and the section is not the
only problem:

- The **solution manifold** never had a problem: every section describes the same orbits.
- **Storage and plots** become continuous in the body state, the leg angles, the period and the event
  phases. Leg *rates* still jump where another leg's touchdown passes through the anchor. No
  13-D record taken at one instant can avoid that, so the check skips those rates.
- **Floquet** needs a section-free method. No single section works on all orbits. Next to a
  tangential touchdown, every section fails, because the stride map itself has a pole there.
- **Losing flight is not a new singularity.** The in-place branches end where all touchdown
  velocities and liftoff rates reach zero together (duty factor → 1). They do not end at a
  standing equilibrium.
- **Other problems that no section fixes:**
  - tangential touchdowns and liftoffs (poles, and admissibility boundaries);
  - a suspension letter that depends on where the stride is sampled;
  - one real coarse step;
  - error growth when a strongly unstable orbit is re-anchored;
  - left/right relabelled copies.

## What a BL-touchdown section fixes

The test ran on all 91 branch files of `2_Asymmetrical_Gaits` (44,665 orbits):

- the four tree sets (`10_20_2`, `10_20_0p85_ll0p65`, `10_20_0p85_ll0p7`, `10_20_1_ll0p8`: 74 files);
- the 17 files at the top level (`C0`, `C1`, `C2`);
- 20 of the 91 have no-flight columns (4,178 orbits).

| area | fixed by BL touchdown? | evidence |
|---|---|---|
| solution manifold | nothing to fix | Apex → BL TD → apex round trips match to 2.5e-9 (`C2_GG2` legacy, 1,360 orbits) and to 1.8e-6 (`C2_BG2` at J 2, the usual polish drift). The timing formulation (X, E, T) does not depend on the section. |
| stored state, body coordinates | **yes** | 39 apex breaks (`BranchBreaks` on the stored apex) → 12 breaks in the full 13-D state at BL TD → 0 breaks in the body coordinates. BL touchdown exists on every 8-event orbit, including no-flight ones. |
| stored state, leg rates | no (cannot be fixed) | 11 of the 12 state breaks are the rate of a leg whose touchdown passes through t = 0 (`td_breaks.csv`). On one side the stored rate is its swing value; on the other it has been reset at touchdown. Both audits show that no convention for a single-instant 13-D record avoids this. |
| continuity check, plots | **yes**, with the live check | `PoincareSectionCheck` compares the body state, leg angles, period and the 8 event phases on the circle. It includes a leg rate only where that leg swings and its touchdown is untied in both columns. Of the 12 state breaks, it keeps only `C2_GG2` (legacy) col 842, a real coarse step 14.4× the median step. |
| Floquet | **no** | See *Floquet* below: event sections are refused at ties, the apex fails at folds, every section fails next to a tangential touchdown. The section-free pencil works everywhere it was tried. |
| suspension letter | no | The letter changes with the sampled apex: 17,921 orbits get a different letter at another flight apex, and 18,438 differ between the stored apex and BL TD. It needs a per-flight definition (below). |

**Ties.** BL touches down within 1e-8 T of another leg in 56 of the 91 files: every gait whose hind
pair lands together (pronks, bounds, `F` half-bounds). The anchor itself is fine there: it is a tie cluster stored
as its left limit. But a touchdown section *map* cannot be differentiated at a tie (see Floquet).

## The zone without flight

- **Losing flight is a change of contact order, not a singularity.** The last liftoff and the next
  touchdown of two *different* legs swap order. Both audits note that leg forces are zero at both
  events, and the resets act on different legs, so their saltation matrices commute
  (S_i S_j = S_j S_i). The stride map is then expected to stay C¹ through the swap. ChatGPT gives
  this block argument, but says a full proof needs the model's own reset details. The BL-touchdown records are
  continuous through all 4,178 no-flight orbits.
- **What does go wrong there:**
  - Apex sections become poor. A no-flight apex is a stance apex with small |ÿ| (0.0036 on
    `C0_BIPE0` at ll 0.65, where apex Floquet rejects columns 1–9). BL TD stays regular.
  - The suspension letter has no flight to refer to.
- **How the in-place branches end.** They end at a **duty factor → 1 grazing**, not at a standing
  equilibrium. On `C0_BIPE0` at J 2, between columns 420 and 421, all four touchdown velocities
  and all four liftoff leg rates pass through zero at once (|v| = 0.0012 → 0.0020, with the sign
  flipped). Past that point a foot rises up through the ground at touchdown. Both audits show
  that a standing-equilibrium limit is impossible here. The gravity balance gives 1 ≤ Σ k_i D_i
  (D_i is the hip excursion in stance), so the amplitudes cannot all shrink to zero. My question
  had suggested such a limit; that was wrong.
- **The multipliers grow much less at that grazing.** The section-free pencil gives |λ|max = 15
  at |v| = 0.0012 on `C0_BIPE0`, far below the 1/v growth seen on `C2_FN2` (below). Antigravity
  explains why: as the swing time goes to zero, the touchdown reset of the leg rate shrinks
  together with v. That explanation is not checked. No section-FD value exists for comparison
  (columns 417–424 are rejected), and the pencil shows equal pairs there (1.216 twice at column
  418, 7.457 twice at column 420). Those pairs are not explained yet.

## Tangential touchdown: a pole at every section

At a touchdown with foot velocity v → 0, the saltation term (f⁺ − DR f⁻)·∇h / v blows up. The
touchdown reset of the leg rate stays finite (the pinned foot still moves horizontally), so the
numerator does not vanish. Floquet multipliers are the same at every section, so **no section
removes the pole**. Moving the section only moves where the singular step sits inside the stride.

`C2_FN2` (J 2) near column 545 shows this:

| | col 540 | 543 | 544 | 545 | 546 | 547 | 548 | 552 |
|---|---|---|---|---|---|---|---|---|
| v_BL = v_BR | −0.069 | −0.029 | −0.016 | −0.004 | +0.008 | +0.020 | +0.031 | +0.075 |
| apex FD, max\|λ\| | 7.59 | 19.4 | rejected | rejected | rejected | rejected | 23.8 | 12.7 |
| liftoff/FR FD | 7.59 | 19.4 | rejected | rejected | rejected | rejected | 23.8 | 12.7 |
| touchdown/BL FD | refused (BL tied with BR) | | | | | | | |
| pencil, two largest | −7.6 | −19.4 | −35.1, +24.4 | −146, +131 | −75.7, +74.0 | −34.4, +30.6 | −23.8, +19.7 | −12.7, +8.7 |

- BL and BR touch down together, so **two legs graze at once**. That gives a rank-2 pole: two
  multipliers of opposite sign, both growing like 1/v. Antigravity found this from the numbers
  alone. My question had missed that BR grazes too.
- |λ|max·|v| stays between 0.52 and 0.91 across the window.
- The pencil gives values through the window but does not remove the pole: the pole is real.
- v > 0 means the foot rises up through the ground at touchdown. v changes sign for BL on 12
  branches and for some leg on 15. The admissibility audit reports these columns; they are not
  rejected.
- A pole is not a bifurcation. When one multiplier passes through ∞, det(DP − I) and det(DP + I)
  change sign without a +1 or −1 crossing. A test based on those determinants would report false
  folds or period doublings there. Tangential liftoff (leg rate → 0 at liftoff) gives the same
  kind of pole (Antigravity).

## Floquet: section finite differences vs the monodromy pencil

**Section FD** (`SectionFloquet_Quadruped_v2`; the apex uses `FiniteDifferenceMethod_Quadruped_v2`):

| section | works | fails |
|---|---|---|
| apex | regular apexes | near apex folds (\|ÿ\| → 0); next to tangential touchdowns |
| touchdown or liftoff of one leg | when the event is untied: on `C2_GG2` (legacy), BL TD, FL TD and FR LO match the apex FD to ≤ 8.4e-7 at 14 columns, including 3 just after an apex switch (747–749) | at a tie (56/91 files at BL TD: pronks, bounds, `F` half-bounds); next to tangential touchdowns |

**Monodromy pencil** (section-free; scratch test `Sections/evidence/scripts/tpencil.m`):

- At fixed T, take the 8 event rows and 13 periodicity rows of `Quadrupedal_ZeroFun_v2`. The
  pencil is A = [I − ∂Per/∂X, −∂Per/∂E; ∂Ev/∂X, ∂Ev/∂E], B = blkdiag(I₁₃, 0₈).
- `eig(A, B)` gives the 9 finite nonzero multipliers (7 nontrivial, and 1 twice: flow and energy).
- It needs no section, no elimination of a coordinate and no solve inside the finite differences.
- **Results on 52 columns (5 files):**
  - 9 finite nonzero multipliers at every column;
  - 0.2–0.9 s per orbit;
  - agrees with every accepted apex FD to 1.4e-4 or better, relative to |λ|; the difference
    comes from the central-difference Jacobian with h = 1e-6;
  - also gives values on columns where the section FD is rejected (FN2 544–547; BIPE0 417–424) and on
    columns 1–5 of BIPE0 at ll 0.65, where the stance apex is not transverse (apex FD rejects
    columns 1–9 there). These values have no independent check yet. On BIPE0 at ll 0.65 they
    fall smoothly (9.14, 9.00, …, 8.54 at column 5) towards the first accepted apex value (7.67
    at column 10).

All three answers agree that **Floquet should not depend on one stored section**:

- Antigravity: use the pencil at the middle of the longest gap between events. The test above
  used the stored apex record, where no event sits at t = 0. At an event anchor (E = 0) the
  time wrap needs care; starting inside a gap avoids it.
- ChatGPT: a preferred section per branch with fallback and overlap checks, plus an affine section
  inside a mode interval for tied gaits.
- The pencil is the simplest of these. Section FD stays useful as an independent check where the
  section is regular.

## New section functions (Codex; reviewed, 1 fix round)

A section is now a value you pass around, not a fixed rule, so another section type can be added
without touching the rest:

| function | job |
|---|---|
| `PoincareSection(label, Name, Value)` | the registry: builds a section definition from `'apex'` (= `'apex/option2'`, the canonical apex), `'apex/highest'`, `'apex/target'`, `'touchdown/<leg>'`, `'liftoff/<leg>'` (legs BL FL BR FR). Tolerances: `TransversalityTol` 1e-2, `EventGapTol` 1e-4 T, `TieTolerance` 1e-8 T. |
| `SectionCrossings(Z, Para, sec)` | every crossing of that section on one stride: time, signed rate, transversality (R1), distance to other events (R2), tie mask, contact mode |
| `PoincareSectionResidual(Z, Para, sec)` | orbit residual written for that section (an event section fixes its own time at 0 and drops the dy row) |
| `PoincareSectionShift(results, sec)` | re-anchors a branch at the section and polishes it (chord Newton, tied times fixed at 0). Each column gets a status: `canonical`, `shifted`, `polish-failed`, `integration-failed`. |
| `PoincareSectionCheck(results, sec)` | per column: on section?, residual, crossing rate, ties, flights, state/body/**live** steps and breaks, reset crossings |
| `SectionReturnMap_Quadruped_v2`, `SectionFloquet_Quadruped_v2` | full-stride return map and FD Floquet from any registered section |

**Event-anchor convention.** At an event section:

- E(anchor) = 0 exactly;
- the stored state is the **left limit**, before the resets at t = 0;
- events within 1e-8 T of the anchor count as tied and are set to 0.

The current pipeline (continuation, `FloquetAnalysis_Quadruped_v2`, the GUI, `Gait_Identification`)
still uses the canonical apex. Nothing outside this audit calls the new functions yet.

## Shifted copies for review

`Sections/touchdown_BL/` holds every branch file re-anchored at BL touchdown. The relative paths
match the originals (`10_20_2/C2/...`; `C0/...`, `C1/...`, `C2/...` for the files at the top level). The originals are untouched.
`Sections/README.md` lists the variables in each copy and the columns of `manifest.csv`.

**Result** (`manifest.csv`; 91 files, 44,665 columns):

| | count |
|---|---|
| shifted and polished | 44,664 |
| `polish-failed` | 1: `C1_BE2` (legacy) col 455, residual 9.5e-9, still at E_BL = 0 |
| `integration-failed` | 0 |
| residual of the copies | ≤ 9.5e-9; 5 columns above 1e-9, all in `C1_BE2` (its source columns reach 2.6e-9) |
| breaks: source apex → full state at BL TD → body → live check | 39 (20 files) → 12 (9 files) → 0 → **1** (`C2_GG2` legacy col 842) |
| reset crossings (another leg's touchdown passes t = 0) | 38 columns in 27 files |
| \|v_BL\| < 1e-2 (BL touchdown nearly tangential) | 125 columns in 15 files |
| BL tied with another event | 28,739 columns in 56 files |
| no-flight columns | 4,177 in 20 files (the first survey's own flight test counted 4,178) |

The two MATLAB jobs (single-threaded) took 41 min of CPU in total. The folder is 16 MB.

## Second audit: three answers compared

The question is `audit2_question.md`. It went to ChatGPT ("6 Pro", 12 min 54 s, three sub-agents)
and to Antigravity (Gemini 4 Neon, Extra High). Their answers are `audit2_chatgpt.md`
(transcribed from the screen) and `audit2_antigravity.md`.

| point | Claude (with the data) | ChatGPT | Antigravity |
|---|---|---|---|
| E_BL = 0 as anchor | transversal everywhere (∂E/∂shift = −1); body record continuous | a regular time-origin condition; **not** a smooth 13-D chart (time wrap, reset crossings) | same as ChatGPT |
| rank at v = 0 | — (asked) | no mandatory rank loss; test the smallest nonstructural singular value | full rank through v = 0 |
| \|λ\| ~ 1/\|v\| | observed, \|λ\|·\|v\| 0.52–0.91 | plausible, not universal; check v·M(v) → rank-1 limit | yes; **−23.8 with +19.7 means two legs graze (BL and BR)** |
| another section removes the pole | no | no (spectra are conjugate) | no |
| v = 0 and admissibility | v > 0 inadmissible | boundary of this contact sequence only; a branch may come back | one of three boundaries: also mid-swing scuffing and tangential liftoff |
| rate jumps at reset crossings | mask dead rates | unavoidable; keep full record; check continuous observables | unavoidable; mask exactly as done in the live check |
| ties | event sections refused | resets commute (block structure), so C¹ is plausible; FD failure may be the chart; **do not snap ties for FD, do not force ties in perturbations** | C¹/C² across distinct-leg ties; **do not snap 1e-8 T ties in stored data** |
| no flight | no new singularity | agrees; **standing-equilibrium limit impossible** (1 ≤ Σ k_i D_i) | agrees; ends at duty → 1 grazing |
| suspension letter | depends on the apex | define per flight interval: cyclic signature [(c_j, \|I_j\|/T, s̄_F, s̄_H)] | per flight interval, flight-averaged posture; `none` for 0 flights |
| Floquet policy | pencil | preferred section per branch + fallback + hysteresis; add an affine section inside a mode | drop section FD; use the pencil; section FD only as a cross-check |
| plots | — | phase-independent observables; store bifurcation orbits as shared end points | section-free invariants; leg-phase differences for symmetry breaking |
| continuation phase | — | labelled event condition, pseudo-arclength | event-timing phase condition with t = 0 inside a gap; re-anchor only when saving |
| also missing | — | eliminating α_BL fails at a vertical leg (eliminate y instead); liftoff guard (ℓ − l)·cos θ; the energy +1 multiplier | tangential liftoff; same-leg TD–LO collapse; multiple shooting for very unstable orbits; left/right relabelled copies |

**Errors in my question.**

- I missed that BR grazes together with BL in `C2_FN2`.
- I suggested the in-place branches approach a standing equilibrium; that was wrong.

**Points from the audits that apply to the new code:**

- `SectionFloquet_Quadruped_v2` removes the section leg's angle. Removing y would be safer: ∂h/∂y = 1
  always, while ∂h/∂α = 0 for a vertical leg.
- `PoincareSectionShift` snaps ties within 1e-8 T to exactly 0. Both audits advise keeping the
  unsnapped times.
- The rank-8 restriction (Uᵣᵀ M Uᵣ, with Uᵣ spanning the image) keeps the nonzero spectrum. ChatGPT
  states this as the condition, and the code meets it.

## Recommendations

1. **Storage: BL touchdown**, full 13-D left-limit state with E and T, polished after
   re-anchoring.
   - Keep the canonical apex in `section_info` for identification.
   - Keep unsnapped tie times, or record the snap.
   - This removes all body-coordinate breaks. It costs re-anchoring every file and updating
     every reader of the stored state (see the main README).
2. **Continuity check: the live check** (`PoincareSectionCheck`), not raw 13-D steps.
3. **Floquet: the section-free pencil as the main method.** Keep section FD as a cross-check
   where the section is regular.
   - Mark tangential touchdowns and liftoffs (v_i = 0, leg rate at liftoff = 0) with test
     functions.
   - Do not classify +1 / −1 crossings across a pole.
4. **Suspension letter per flight interval**, with N_f = 0 recorded for no-flight orbits.
5. **Bifurcation plots: phase-independent coordinates** (mean speed, period, energy, oscillation
   amplitudes, leg-phase differences). Section-sampled states are not needed for these plots.
6. **Not yet decided, left open:**
   - the continuation phase condition (apex today);
   - multiple shooting for strongly unstable branches;
   - eliminating y instead of α in `SectionFloquet`.

Items 1, 3 and 4 change the pipeline and the stored data, so each needs your go-ahead. This audit
only adds functions and copies.

## Files (second audit)

| file | content |
|---|---|
| `audit2_question.md` | the question sent to both models |
| `audit2_chatgpt.md`, `audit2_antigravity.md` | their answers |
| `Sections/README.md` | layout of the shifted copies, variables, manifest columns |
| `Sections/touchdown_BL/` | 91 branch files at BL touchdown, and `manifest.csv` |
| `Sections/evidence/section_quality.csv` | per file: sign changes of v per leg, no-flight columns, letters that differ between apexes, smallest \|v\| and \|ÿ\| |
| `Sections/evidence/td_summary.csv` | per file: apex vs BL-TD breaks, residual, smallest \|v\|, tie gaps, reset crossings, no-flight columns |
| `Sections/evidence/td_breaks.csv` | the 12 state breaks at BL TD and the event that crosses t = 0 |
| `Sections/evidence/*_test.txt`, `Sections/evidence/scripts/` | the test logs and the scripts that wrote them |
