I would like an independent mathematical audit. Please answer in text only (do not create or edit any files). Be critical: if you think my reasoning is wrong, say so.

SETUP
- Model: planar quadruped spring-loaded inverted pendulum (rigid torso with pitch, four massless spring legs). Hybrid, piecewise-smooth dynamics: each leg alternates flight and stance; touchdown and liftoff are state-dependent events. Legs are massless, so body velocities are continuous at events, but accelerations jump (ddy switches between -g and a spring-force value).
- A periodic gait is stored as one vector Z = [X(13); event times(8); period T] plus 7 parameters. X is the body + swing-leg state at one chosen Poincare section: an "apex" of the torso (vertical velocity dy = 0 with ddy < 0). Event times are measured from that apex.
- A branch is a 1-parameter family of periodic orbits found by pseudo-arclength continuation of Z. Each stored column is then re-anchored to a "canonical apex" before saving:
    * an orbit has one or more apexes per stride (in these gaits usually 2, one per flight phase, sometimes 1 or 3);
    * if the orbit is "BD2-type" (hind and fore mid-stance instants 0.3-0.7 of a stride apart), choose the apex with the largest pitch rate dphi; otherwise choose the highest apex;
    * ties within 1e-8 are broken by the apex followed soonest by a particular touchdown.
- The GUI plots each branch as a curve through three components of the stored apex state X (by default forward speed, pitch rate, height at the apex). It breaks the curve (draws a gap) where one continuation step is > 10x the median step and > 4x both neighbouring steps.

OBSERVATION
On the BG2 (bound) and GG2 (gallop) families, 11 such breaks were found over 17 stored branches. At every break:
1. Re-anchoring: the stored state after the break, compared with the nearest apex of the orbit before the break (and vice versa), differs by 0.3-1.9 median continuation steps. The raw stored states differ by 6-523 median steps.
2. Section-independent quantities change by an ordinary step: mean speed, period and mechanical energy each change across the break by 0.8-1.7 times the neighbouring steps; where computed, the three largest Floquet multiplier moduli change by 0.98-1.00 times the neighbouring steps.
3. The selected apex changed for one of three reasons:
   a) rule switch (3 breaks): the orbit crossed the BD2-type threshold (mid-stance separation 0.3 or 0.7), so the key changed from height to pitch rate and the other apex was chosen;
   b) key crossing (2 breaks): two apexes' keys (heights, or pitch rates) crossed;
   c) apex born or lost (6 breaks): the apex count changed (2->1, 1->2, 2->3); the chosen apex ceased to exist (it moved into a stance phase / reached ddy = 0, or met an event) or a new, higher-key apex appeared.
4. Near the "apex lost" breaks, the Floquet computation (finite differences of the Poincare map at the stored apex section) is rejected for the 1-2 columns stored at the dying apex; elsewhere it is fine.
5. A separate continuation started from the pair of columns before each break reaches the orbit after the break within 1-4 ordinary steps. (Note added later: this point came from an earlier survey of other branches; on these 11 breaks the bridge, run afterwards at half the median step, arrives with its first new point.)

QUESTIONS
Q1. Is it mathematically correct that these breaks are artefacts of the section choice and that no periodic orbits are missing between the two sides? Is the evidence above (1, 2, 5) sufficient, or what additional check would you require?
Q2. Can any single-valued, globally defined apex-section choice make the stored-state curve continuous along such a family? In particular, is there a topological obstruction when an apex is born or dies (dy = 0 with ddy = 0, or dy = 0 at a touchdown/liftoff event)? Which of the three mechanisms (a, b, c) are avoidable and which are not?
Q3. Hybrid-systems subtlety: at an apex birth/death, the apex section is non-transversal (ddy -> 0) or touches an event. What does this do to the Poincare map, its Jacobian and the Floquet multipliers computed on that section (are multipliers still section-independent here, with saltation matrices)? Does it explain point 4?
Q4. Should anything be fixed, and how? Options I am considering:
   (i) keep the data, and in the plot connect the two sides of a "section switch" with a marked connector (e.g. dotted) while keeping true gaps (holes) as gaps;
   (ii) store each branch with a section chosen by continuity (track the same apex along the branch, with hysteresis), switching only when that apex ceases to exist or becomes non-transversal, and keep the canonical apex only for identifying/comparing orbits;
   (iii) plot all apexes (multi-valued curve), so each apex track is continuous;
   (iv) use a different section that always exists along a gait family (e.g. a fixed touchdown event, or an integral phase condition) instead of an apex;
   (v) leave as is.
   Give a recommendation with reasons, including any downside (e.g. canonical representatives are used to compare orbits across branches and to detect junctions).
Please keep the answer under about 900 words and number it Q1-Q4.
