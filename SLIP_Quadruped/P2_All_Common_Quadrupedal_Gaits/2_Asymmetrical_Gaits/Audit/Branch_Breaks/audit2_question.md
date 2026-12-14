<!-- Second audit question (touchdown section), sent unchanged to ChatGPT (6 Pro, top thinking effort) and Antigravity (Gemini 4 Neon, Extra High) on 2026-12-10. -->


# Second math audit: would a touchdown Poincaré section fix the branch breaks of a quadruped SLIP model?

Please reason at your highest level. State plainly where you disagree with our reading.

## Model

- **Body:** a planar quadruped. Rigid torso, mass 1, g = 1, torso length 1, pitch inertia J. Hip and shoulder sit lb and 1 - lb from the centre of mass along the torso.
- **Legs:** four massless spring legs BL, FL, BR, FR, with rest length l and stiffness kb (hind) or kf (fore).
  - **Swing:** the leg is a pendulum hung at its hip, with a torsional spring ks toward 0. It is driven by the body's acceleration. Its angle alpha and rate dalpha are states.
  - **Stance:** the foot is pinned, alpha is slaved to the body, and dalpha takes the kinematic value.
- **Events:**
  - Touchdown (TD) of a leg is where its foot height h = hipHeight - l*cos(phi + alpha) reaches 0. At TD dalpha is reset from its swing value to the stance value; the body is not affected.
  - Liftoff (LO) is where the leg length returns to l. Its dalpha "reset" does not change the value.
  - Leg forces are zero at TD and LO, so body accelerations are continuous at every event.
- **State:** 13-D, X = [dx y dy phi dphi aBL daBL aFL daFL aBR daBR aFR daFR]; x is cyclic.
- **Stride:** every leg touches down once and lifts off once per stride, so there are 8 event times plus the period T.
- **Timing formulation:** the event times E are unknowns. A periodic orbit solves 22 equations in X and E:
  - 8 event conditions (foot height 0 at each event time);
  - 1 phase condition;
  - 13 periodicity conditions.
- **Families:** the system conserves energy, so orbits form one-parameter families at fixed parameters. Branches are continued in speed.
- **The swing foot may pass below the ground**, since there is no ground check during swing. A separate admissibility audit flags such orbits.

## What a first audit established

The stored branch lines show isolated breaks: 39 of them over 44,665 orbits in 91 branch files.

- Each orbit is stored at a canonical apex (dy = 0, ddy < 0): the highest apex, or the apex with the largest pitch rate for one gait class.
- All the breaks are the stored apex switching to another apex of the same orbit, by a rule switch, by two apexes swapping order, or by an apex being born or dying at a fold where ddy → 0.
- Invariants (mean speed, period, energy, multipliers) are continuous across the breaks, and no orbit is missing.
- Floquet multipliers come from finite differences of the apex return map (structural rank 8). They are rejected next to the folds.

## New test: every orbit re-anchored at BL touchdown

**Convention.**
- The stored state is the left limit just before all resets at t = 0.
- Events are timed from BL TD, with E_BL = 0.
- Events within 1e-8·T of BL TD are set to exactly 0.
- The integrator is unchanged and applies those resets at t = 0.

**Results.**

1. **Residual (no Newton polish).** At most 1e-8 on 44,597 orbits. 68 orbits on two strongly unstable branches have 1e-7 to 3.6e-5: the re-anchoring changes how integration error is amplified, so a polish is needed.
2. **Continuity.** The detector flags a step that is above 10× the branch median, above 4× both neighbouring steps, and above 0.05, in the rows [13 states, T].
   - The 39 breaks at the apex become 12 at BL TD.
   - In body coordinates (dx, y, dy, phi, dphi, T) there are 0 breaks on every branch.
   - Of the 12:
     - 11 are another leg's touchdown crossing BL touchdown. The jump is in that leg's dalpha (swing value on one side, reset value on the other).
     - 1 is a real coarse step in an old file: all event phases jump 8× their usual step. The apex chart did not flag it.
3. **Ties.** In 56 of the 91 files, BL TD coincides with another touchdown somewhere: hind pair together, as in bound, half-bound and pronk patterns.
4. **Transversality of the touchdown section.** v is the BL foot's vertical speed just before touchdown.
   - v changes sign inside 12 branches; some leg's v changes sign in 15. A positive v means the swing foot rises up through the ground; these orbits are already flagged inadmissible.
   - Taking at each orbit the best of the four legs' |v|, the minimum along a branch is at least 0.07, except on two in-place bounding branches and one BG2 branch (0.0012 to 0.03).
   - The best apex |ddy| is at least 0.011, except on in-place bounding without flight (0.003).
5. **No flight phase.** 4,178 orbits in 20 files have none.
   - The BL TD anchor stays continuous there.
   - The apex count reaches 3, and stance apexes have |ddy| down to 0.003.
6. **Floquet at BL TD.** Finite differences of the TD return map:
   - E_BL = 0; the unknowns are the other 7 events and T; the return condition is BL foot height at T = 0.
   - 12 coordinates, without alpha_BL. Zero columns: the BL rate, stance-leg rates and tied touchdown rates. Restricted to rank 8.

   Results:
   - **Next to apex folds** (apex FD rejected, ddy = -0.002 to -0.008): the TD FD is accepted and its multipliers continue smoothly from the neighbours. Where both are accepted they agree to 1e-7 to 5e-7.
   - **At a tangential BL touchdown** (v changes sign): both the apex FD and the TD FD fail in a window of about four columns. Outside the window, |lambda|max·|v| stays between 0.52 and 0.91. Example sequence of the largest multiplier at the apex: -7.6, -9.7, -13.1, -19.4, [4 columns rejected], -23.8 (with +19.7), -18.9, -16.0, -14.1. Another leg's touchdown has |v| ≈ 0.5 there.
   - **Tied BL touchdown** (F, B patterns): the TD FD fails, because the event order changes under perturbation.
7. **Gait label.**
   - The suspension letter is G (gathered), E (extended) or N (neutral). It is computed from fore and hind sin(alpha) at the stored apex.
   - It differs between apexes of the same orbit on 17,921 orbits in 53 files.
   - It differs between the stored apex and BL TD on 18,438 orbits.

## Questions

**Q1. Global anchor.**
- In the timing formulation, is the phase condition "E_BL = 0" transversal to the time-shift symmetry everywhere (its derivative along the shift is -1)? If so, the event-anchored record is a smooth chart of the whole family wherever the family itself is smooth, including at v = 0. Compare the apex phase condition dy(0) = 0, whose derivative is ddy.
- Is the family smooth through a tangential touchdown (v = 0) in the timing formulation, or does the Jacobian lose rank there? Our data show the body coordinates continuous through v = 0.

**Q2. Tangential touchdown.**
- Is |lambda| ~ 1/|v| the expected timing/saltation singularity (dt_TD/dx = -grad h / v), present in the stride map at every section?
- Is v = 0 the grazing boundary of the admissible set, with everything beyond it unphysical?
- What happens to stability and bifurcation detection when a multiplier passes through infinity?
- How should the code treat these points?

**Q3. Reset coordinates.** A dalpha jumps when another touchdown crosses the anchor, and any section has this when an event crosses it. What is the right practice:
- leave dead coordinates out of continuity checks and plots;
- store a reduced 8-D state;
- or a storage convention that keeps the 13-D record continuous?

**Q4. No flight.**
- Does losing the flight phase bring a genuinely new singularity, beyond tangential touchdowns, stance apexes with small ddy, and event coincidences (which stay C1 because forces vanish at events)?
- In-place bounding branches approach a standing equilibrium, where every section's rate shrinks with the amplitude. How should transversality be normalised there?

**Q5. Is the section the only problem?**
- Section-dependent outputs we found: the stored state and its breaks, the plot coordinates, the gait suspension letter, the Floquet chart, and the continuation phase condition.
- Section-independent issues: tangential touchdowns, reset coincidences, real coarse steps or holes, and ties in symmetric gaits.
- Is anything missing?
- Is a single suspension letter even well defined for a two-flight gait (one gathered and one extended flight)? What would a section-free definition be?

**Q6. Architecture.** We are adding a registry of section types: apex rules, touchdown/leg and liftoff/leg. Each type comes with re-anchoring, a check, a residual, a return map and finite-difference Floquet. What do you recommend for:
- (a) the stored representation: one global event anchor for all files, or one per branch;
- (b) the Floquet section policy: the most regular section per orbit, or one per branch;
- (c) the plot coordinates of the bifurcation diagram, so that a child branch visibly starts on its parent;
- (d) the continuation phase condition: apex or event anchor.

Name any pitfalls. Be concrete and give your reasoning.
