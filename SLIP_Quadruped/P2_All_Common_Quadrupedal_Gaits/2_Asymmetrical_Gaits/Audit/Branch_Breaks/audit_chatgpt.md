# ChatGPT (chat mode, model "6 Pro") answer, 2026-12-10

Read from the ChatGPT desktop app (worked 4 min 32 s, three sub-agents, web search).
Transcribed from the screen; the one formula the app failed to render is written out.

## Q1. What your evidence establishes

**Assumptions:** horizontal translation is reduced, and comparisons include the complete state,
parameters, and hybrid modes.

**Claim:** your evidence strongly supports discontinuities of the selected representative. It does
**not prove** that no branch segment was skipped or that no bifurcation coincides with a switch.
Invariants and three multiplier moduli do not uniquely identify an orbit.

I would require a bridge computed using a regular phase condition, with:

- Step halving reproducing the same path.
- Small periodicity/event residuals, admissible events, consistent tangents, and the expected
  corrector-Jacobian rank.
- Agreement with the far endpoint to solver tolerance using full phase-aligned trajectories,
  labelled event phases modulo T, and parameters.

This supports "no unresolved interruption of this tracked branch." Mathematical certification
requires existence/uniqueness bounds, for example validated continuation. Neither establishes
completeness of other branches.

## Q2. Can an apex choice be globally continuous?

**Definition:** for family parameter s, let the admissible apex states be
A_s = { X_s(θ) : ẏ_s(θ) = 0, ÿ_s(θ) < 0 }, where θ denotes phase. A continuous representative is a
continuous selector a(s) ∈ A_s. Inside smooth modes, transversality supplies local apex tracks by
the implicit-function theorem.

**An apex-count change creates no universal obstruction:** another apex might persist throughout
the family. However, if the selected track terminates and the remaining apexes stay separated from
its limiting state, that selection cannot extend continuously. Switching earlier merely relocates
the jump.

- **(a):** avoidable by abandoning the hard classification rule.
- **(b):** unavoidable when retaining exact maximization of crossing keys at distinct states;
  avoidable by tracking one apex. Tie-breaking cannot repair unequal one-sided limits.
- **(c):** a new preferred apex does not force switching. Actual termination prevents continuation
  of that track, but not necessarily every possible global selection.

To decide global existence, trace the apex tracks; counts alone are insufficient. Closed families
can additionally permute apex labels after one circuit, obstructing a globally consistent choice.

**Correction:** entering stance does not destroy an apex under your definition. At an event,
ÿ⁻ < 0, ÿ⁺ < 0 preserves a height maximum, although the smooth-section definition needs one-sided
treatment. A flight-only restriction is an additional convention. Moreover, ÿ = −g in ballistic
flight, so smooth zero-acceleration degeneracy cannot occur there.

## Q3. Return maps and Floquet multipliers

Let h(x) = ẏ, f be the vector field, and Φ the fixed-time hybrid variational matrix. For a regular
event sequence and an apex inside a smooth mode, the return-map derivative, restricted to the
section tangent space, is

DP = (I − f Dh / (Dh f)) Φ,  Dh f = ÿ.

Thus approaching ÿ = 0 can make the computation badly conditioned; at tangency, a unique
differentiable return may fail. This plausibly explains observation 4, but verify the actual
rejection reason. Event coincidence can instead produce unequal one-sided derivatives without small
acceleration. For an autonomous guard g = 0 and reset R, saltation is
S = DR + (f⁺ − DR f⁻) Dg / (Dg f⁻).

This requires guard transversality. Continuous body velocities do not imply S = I. Saltation does
not repair a nontransverse apex section.

**Section independence is conditional:** regular sections related by an invertible differentiable
transfer H satisfy DP₂ = DH DP₁ (DH)⁻¹, so their spectra coincide. For general hybrid systems,
including dimension-changing resets, nonzero spectra are the guaranteed common invariant. These
results do not supply a Jacobian at a singular apex.

An alternative regular section may retain valid multipliers. Actual guard grazing or unresolved
simultaneous events can invalidate classical differentiability there too. Always compare
**full-stride returns**, not "next-apex" maps.

## Q4. Recommended changes

**Use (ii)+(iv), with (i) for confirmed switches and (iii) diagnostically.**

Preserve existing solutions. Store continuously anchored and canonical representations separately,
together with phase offset, apex identity, transversality, and event proximity. Switch numerical
sections before conditioning deteriorates. If swing variables reset, continuity of full X also
requires compatible hybrid-state coordinates.

Hysteresis makes tracking history-dependent, so it cannot supply a unique cross-branch canonical
representative. Keep canonical features for candidate matching; confirm equality and junctions
through full-orbit comparison optimized over phase and intended spatial symmetries.

A fixed touchdown works only while it exists and is transverse; simultaneous contacts require care.
An integral phase condition likewise needs a nonzero derivative along time shifts and an appropriate
reference. Neither guarantees global regularity.

Store event phases on S¹, or unwrap them along the branch: modulo-T timestamps can jump
independently.

A dotted connector should mean "same branch, changed representative"; its interior need not contain
valid apex states. Your step-ratio rule should flag candidates, not classify genuine holes. Plotting
all apexes reveals track endings but adds clutter and does not eliminate degeneracies.

I would reject **(v)**: retain the solutions, but correct the interpretation and compute stability
using regular sections.
