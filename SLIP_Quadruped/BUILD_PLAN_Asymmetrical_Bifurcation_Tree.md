# Build Plan — Bifurcation tree of the asymmetrical gaits (C0 → C1, C2)

Status 2026-12-08 (revision 13): at (10, 20, 2) C1 is as expected, C2 is not
(FG3 is not on BG2, BG2 reaches bounding in place only through orbits where legs pull). §1.7 says why and
which parameters repair it. Phase 10 has built the tree at three new sets: (10, 20, 0.85) at leg length
0.65 (D6) and 0.70 (D9), and (10, 20, 1.0) at a dog's leg length, 0.80 (D10). At all three C1
keeps its structure, BG2 starts from bounding in place, and HG2 and FG3 branch from
BG2, every link certified. The slow half-bounds exist at all three; at 0.80 both hang on the tree, but with
the contact rules that tree has two parts (§1.7j). The slow gallop of (10, 20, 2, 1) is a valid branch there, shrinks
on the way to the new sets and does not exist at J 0.85; (10, 10, 2, 1) changes C1's point B; BIP reaches
(10, 20, 2, 1), but BG2 stops branching from its pushing part at J 1.02 (§1.7k).
(10, 20, 2, 1) is now built again with the same scripts, bounding in place included, in `2_Asymmetrical_Gaits/10_20_2/`
(Phase 10.8): one part, every link certified; BG2 leaves bounding in place on its pulling arc, and HG2_L and FG2 leave
BG2 and come back to it at 0.33 and 0.34 (§1.7m). Phase 11a maps where each feature of the tree switches on or off in
two parameter planes, starting with the (J, ll) plane (the user's choice, 2026-12-07). Slice 11a.1 (2026-12-08) located
event E1, where BG2 stops starting from bounding in place with every leg pushing, at BG2 speed 0.01, and slice 11a.2
traced it at low speed. Those low-speed orbits turned out to lie on side pieces of BG2. Slice 11a.3 measured E1 on the
tree's own BG2, followed down from its orbit at speed 0.4: the tree's BG2 reaches bounding in place with every leg
pushing for J below 0.943, 0.969, 1.021, 1.119 and 1.237 at leg lengths 0.60, 0.70, 0.80, 0.91 and 1.0. Just past
that J, up to ll 0.91 a leg starts to pull on the way down; from ll 0.94 the branch turns back before it reaches
bounding in place. These values lie inside all four brackets of the screening solver (§1.7k). The built set
(1.0, 0.80) lies only 0.021 inside, and (2, 1) far outside (Phase 11a).
**Reference set: (10, 20, 0.85), leg length 0.70** (D9, decided by the user), in `2_Asymmetrical_Gaits/10_20_0p85_ll0p7/`.
The slow gallop is shown at (10, 20, 2, 1). At the reference set two more gallops are stored (§1.7l): a fast gallop
that leaves FG2 at 6.027 and a closed loop of gallops at 4.44–7.60 that is joined to nothing.
Results: §1.7h–m, §5 (Phase 10) and the README of `2_Asymmetrical_Gaits`. Progress: §7.

Revision 4 (2026-12-02): Phases 0–7 and 9 done, Phase 1b in part (the
September BP1 on the delayed PIP), Phase 8 scoped and not needed. C0 → C1 and
C0 → C2 are certified; every stored C2 branch except FG3/FN2 hangs on the tree; the September chain delayed PIP → pronking → BG2
is certified as a pulling (search) chain. §1 is the starting point of
2026-12-01; what was found since is in §7, in
`2_Asymmetrical_Gaits/bifurcation_tree_edges.csv` and in that folder's README
(section Bifurcation tree). Scope: asymmetrical gaits at Para = [kl ks J ll
osa lb krl] = [10 20 2 1 0 0.5 1] (the reference until D9). Symmetrical gaits and other parameters
come later (Phase 11); the second parameter set is Phase 10.

## 0. Vision

Follow-up of Ding & Gan, *Breaking symmetries leads to diverse quadrupedal
gaits* (RA-L 2024, arXiv 2303.04857). The paper starts the pronking
continuation from an in-place jump and finds the tree PF → BG, BE (A, 4.4) →
HG (B, 4.6), HE (C, 6.1), FG (D, 5.7), FE (E, 4.8) → GG (F, 6.0), GE (G, 6.2).
It does not show that pronking leaves the in-place jump, has no Floquet
analysis, and has no gaits with a flight between the hind and the fore stances.

Here: one tree rooted at the gaits in place (C0) that reaches every common
asymmetrical gait.
* C0 → C1: pronking in place → pronking → the paper's tree (C1 part done, §1.1).
* C0 → C2: pronking in place → … → BG2 and its daughters, drawn as a tree like
  C1, every link computed here from PIP (U3).
* Two stages. **Search**: the bifurcations are found with the physics relaxed,
  legs may pull and speeds may be negative (U1). **Acceptance**: every orbit of
  the tree is checked against the rules of §2 F1; orbits without swing-leg
  retraction are not accepted (U2); how pulling and backward orbits appear in
  the tree is D3, D4.
* Every edge certified: the parent-tangent-removed multiplier crosses +1 and a
  daughter ray lands on the stored branch.

## 1. Current status

### 1.1 C1 — certified (v2 Floquet, 2026-11-29, `C1/_Floquet/Bifurcation_Audit`)

| Parent → daughters | dx | Nullity of M − I | Paper |
|---|---|---|---|
| PK → BE, BG, FE, FG, HE, HG | 4.434062 | 4 | A |
| BE → FE | 4.833638 | 2 | E |
| BE → HE | 6.048070 | 2 | C |
| BG → HG | 4.506161 | 2 | B |
| BG → FG | 5.645662 | 2 | D |
| FG → GG | 5.911649 | 2 | F |
| HE → GE | 6.136223 | 2 | G |

Ten high-speed critical orbits are refined but not switched: PK 17.42
(nullity 4), 19.74; BE 17.62, 17.99, 19.78; BG 12.94, 17.45, 17.81, 19.39
(nullity 3), 19.67. The high-speed ends of `C1_BE2` and `C1_BG2` come back to
PK near dx 17.42 (phase-free distance 0.04 and 0.08 to PK1 columns 669, 672):
the high-speed counterpart of point A.

### 1.2 C0 → C1 — evident, not certified

`C1_PK1` crosses dx = 0 between its columns 1 and 2, at the PIP orbit of apex
height 1.117112 and period 1.564519 (PIP column 81, phase-free distance
1.5e-3; interpolated to dx = 0 the PK1 leg angles and rates are 0). This is the
paper's starting jump. No Floquet record exists for it.

### 1.3 The September study — not trusted, to be re-derived from PIP (U3)

Results at the top of the P2 folder (`Stages/`, `Audit/`), kept only as
hypotheses to test; nothing is taken over.

| Claimed edge | Critical orbit | Claimed evidence | Stance legs (audit 2026-12-01) |
|---|---|---|---|
| PIP → spread PIP (in place; hind legs +a, fore legs −a) | y 1.223958, T 1.908623 | 4 unit multipliers ("+1 cluster") | push; 356 of 648 spread orbits have a foot below the ground before touchdown |
| delayed PIP → `PK_B2_Parent` (BP1) | dx 0, E 1.087456, T 2.440936 | multiplier 0.99710 → 1.00000 → 1.00298 | pull: delayed PIP stays in stance through one extra vertical oscillation (1472 of 1586 columns) |
| `PK_B2_Parent` → B2 (BP2) | dx 0.593431, T 2.297828 | 0.99409 → 1.00000 → 1.00590 | pull: all 259 `PK_B2_Parent` columns; `B2_10_20_2_G` columns 220–761 |
| ordinary PIP ↔ delayed PIP | zero-flight limit | singular double cover, not a bifurcation | — |
| standing bounding BS → BIP | T 2.982228 | drift bifurcation | pull: BS 144 of 213, BIP 751 of 904 |

`B2_10_20_2_G` (1358 columns) holds `C2_BG2` as its columns 761–1199; its
pulling stretch 220–761 contains BP2 (columns 522–523) and the orbit of zero
mean speed (column 372, T 2.3401, no flight). Its run archive
(`P2_Numerical_Run_Archive`) is no longer in the repository, so none of it can
be rerun as it was.

### 1.4 C2 — no Floquet yet; candidate links from the stored data

Phase-free distance (period, event phases relative to BL touchdown, apex
speed / 5) between the ends of a branch and the nearest orbit of another. The
stored C2 branches come from the earlier road map; their links are re-derived
from PIP (U3) and these numbers only say where to look.

| Candidate link | Columns | Distance | dx |
|---|---|---|---|
| HG2_L leaves BG2 and rejoins it | BG2 #6, #86 | 0.097, 0.0054 | 0.33, 2.24 |
| FG2 leaves BG2 and rejoins it | BG2 #10, #105 | 0.022, 0.0078 | 0.35, 2.98 |
| GG2 crosses FG2 | FG2 #354 = GG2 #1094 (where two GG2 pieces were joined) | 0.009 | 2.85 |
| FG3 ends where FN2 starts (one family, two labels) | FG3 #835–837, FN2 #1 | 0.0048 | 16.74 |
| HG2_H starts at C0, next to the spread point | y 1.2188 vs 1.2240, T 1.9033 vs 1.9086 | 0.052 | 0 |
| HG2_H ends on C1_BG2 | C1_BG2 #243 = the unswitched BG critical orbit 12.936 | 0.0076 | 12.94 |

Unattached ends: BG2 at dx 19.49, FN2 at 25.0, FG3 at 19.76, GG2 at 3.72 and
2.93. BG2's low-speed end (dx 0.27, T 2.157, no flight) is where a stance
leg's force reaches zero (column 1: −8.9e-4); the earlier continuation stopped
there. FG2 and HG2_L start next to it (dx 0.35, 0.33). C2 so far repeats the
gathered half of C1 (BG → HG, BG → FG, FG → GG); no C2 branch with extended
suspension is linked.

### 1.5 Admissibility (`2_Asymmetrical_Gaits/Audit/Admissibility_Audit`)

* **Leg force.** Every stored C1 and C2 column pushes on the ground, except
  `C2_BG2` column 1.
* **Swing-leg retraction** (leg angle rate dalpha just before touchdown; the
  leg retracts when dalpha < 0). C1: every column retracts (`C1_PK1` column 1
  moves backwards, dx −0.007, where the sign flips). C2: `C2_FN2` columns
  510–1273 (dx 1.55–25.0, all four legs), `C2_FG2` columns 23–147 (dx
  0.45–1.24, fore legs only, rate up to 0.38) and `C2_HG2_H` columns 1–17
  (within 0.01 of dx = 0) land without retraction; the other C2 branches
  retract everywhere. So FN2 is the main case, but not the only one (D5).
  Gaits in place land with dalpha = 0 (PIP) or with legs swinging both ways
  (spread PIP): retraction has no direction there.
* **Swing-foot clearance.** A swinging foot passes below the ground in
  mid-swing on every C1 branch (except `C1_PK1` below dx 3.95) and every C2
  branch: the model swings the legs at rest length, which assumes they shorten
  in swing. Reported, not a rule.

### 1.6 What this means for the vision

* C0 → C1 is one Floquet run and one switch away (Phase 2).
* C0 → C2: BG2 stops where a leg stops pushing. With legs allowed to pull and
  speeds allowed to turn negative (U1), BG2 can be continued past that point
  and its bifurcations found (Phase 5); whether the chain reaches PIP, and
  through which families, is computed here, not taken from September (U3).
  The other route seen in the data is HG2_H from the spread point (Phase 3).

### 1.7 Why C2 is not as expected at (10, 20, 2), and where it is (2026-12-03)

Expected: BG2 starts at a gait in place, as PK1 starts at PIP, and FG3 (F2_H
of the old road map) leaves BG2, as FG1 leaves BG1. Found at (10, 20, 2): BG2
stops at a push boundary (mean speed 0.28) and its fore-leg crossing at 2.97
gives FG2, not FG3. Evidence: the 3,860 branches of the old scans
(`SLIP_Quadruped/S2_Asymmetrical_Gaits_1D`, 357 parameter sets) and a
screening of 594 sets started from them
(`2_Asymmetrical_Gaits/Audit/Parameter_Selection`). Speeds below are mean
speeds; `ll` is the leg length. The screening uses its own fast solver of the
v2 equations; what the repository's code has confirmed is said below.

**a. Links switch partner when a parameter moves.** At (10, 20, J), ll 1:

| Link | Holds for | Today (J = 2) |
|---|---|---|
| FG3 leaves BG2 (else FG2 does) | J ≤ 1.9 (FG2 from 1.95) | just on the wrong side |
| HG1 joins A to C1's BG (point B; else it runs to C0) | J ≥ 1.55 (C0 at 1.5) | holds |
| BG2 reaches zero speed with all legs pushing (else a push boundary) | J ≤ 1.2 (boundary from 1.25) | fails |
| C1's BG and BG2 are two branches (else they exchange arms) | J ≥ 1.1 (exchanged at 1.05) | holds |

(Steps of 0.05 in J, `series_10_20_J_ll1.csv`.) At ll 1 and kl ≥ 6 no set of
the grid satisfies all of them: lower ks, higher kl or longer legs help BG2 and
break HG1. Shorter legs move the HG1 limit below the BG2 limit, and the windows
overlap. lb ≠ 0.5 and krl ≠ 1 (24 sets
each) gave no improvement and break the mirror symmetry (D4).

**b. Pronking in place cannot be BG2's parent.** On PIP the legs are vertical
and pitch decouples. With a = lb/√J, ω² = 4 kl lb²/J, stance T_s and flight
T_f, the pitch mode has trace 2 cos ωT_s − ωT_f sin ωT_s, and it equals 2
(a bound with one contact per leg leaves PIP) only for J ≤ lb² = 0.25, for
every kl, ks and ll. Checked numerically: no pitch crossing at J 0.3–2, one at
J 0.15 at the predicted height. Where C1 could be traced at J ≤ 0.5 its order
is broken, so this route and the present C1 exclude each other. (For J > 1 the
same mode passes −1: period doubling, two contacts per leg, Phase 8.)

**c. The parent in place is bounding in place (BIP).** Where BG2 reaches zero
speed, its hind and fore pairs are half a stride apart and it crosses a family
in place. At the proposed set that family starts at full duty (1.00), period
1.831 and E 0.649: the pitch oscillation of quiet standing at the amplitude
where a leg first unloads (linear period 2π/ω = 1.832, E 0.650). PIP starts
the same way from the vertical oscillation. So the picture at the new set is

    standing ─ vertical mode → PIP → PK1 → A → C1
             └ pitch mode    → BIP → BG2 → HG2, FG3 → C2

A bifurcation between PIP and BIP has not been found and is not claimed.

**d. Candidates.**

| Set (kl, ks, J, ll) | C1 | FG3 on BG2 | BG2's low end | Remarks |
|---|---|---|---|---|
| (10, 20, 2, 1), today | intact | no (FG2) | push boundary 0.28 | reference |
| **P1 (10, 20, 0.85, 0.65)**, recommended | intact, same order | yes, at 3.97 | BIP, all legs pushing | inside a wide region (below); HG2, FG3, GG2 push and retract everywhere; BG2 lands without retraction below 0.10 |
| P2 (5.5, 15, 0.975, 1) | intact, same order | yes, at 3.64 | BIP, all legs pushing | keeps ll 1 and GG2 leaves FG3 (3.15), but only 4 neighbouring sets qualify; BG2 does not retract below 0.25, HG2_L in 0.27–0.74, part of FG3 from 1.45 |
| P3 (10, 20, 1.8, 1) | intact, unchanged links | yes, at 3.05 | push boundary 0.25 | smallest change, every branch is in the old scans; does not solve BG2's parent |
| (10, 20, 1.2, 1), (10, 10, 2, 1) | HG1 runs to C0, not to BG | yes | BIP, all legs pushing | the old road map (10, 10, 2) is complete, but point B changes |

127 of the 594 sets meet every criterion, 4 of them with ll 1 (kl 5–5.5, ks
12–15). Around P1, the screening left ten of the 81 sets of the grid kl 9, 10,
11 × ks 17, 20, 23 × J 0.8, 0.85, 0.9 × ll 0.6, 0.65, 0.7 unresolved or failed.
These were bad seeds (no BG2 orbit, or one that had landed on C1's BG): rerun
with BG2 carried over from P1 at fixed speed, all ten pass, so all 81 do.
Margins of P1, one parameter moved at a time (`margins_10_20_0p85_ll0p65.csv`):

| Parameter | Meets every criterion | What happens outside |
|---|---|---|
| J (0.85) | 0.725–0.95 | 0.70: C1's BG and BG2 exchange arms; 0.975: BG2 stops at a push boundary (speed 0.12) |
| ll (0.65) | 0.5–0.75 | 0.775: HG1 no longer ends on C1's BG; 0.8: arms exchanged; below 0.5 not tested |
| kl (10) | 7–13, all tested | no limit found |
| ks (20) | 12–28, all tested | no limit found |

So P1 is in the middle of its window, and the window in J (about ±0.11) is
the narrow one.

**e. The tree at P1** (traced with the screening solver; the same code
reproduces every certified C1 edge and the C2 links of §1.4 at (10, 20, 2)):

| Orbit | Mean speed | E | T | At (10, 20, 2) |
|---|---|---|---|---|
| PIP → PK1 | 0 (apex height 0.690) | 0.690 | 1.224 | height 1.117 |
| A: PK → BE, BG, FE, FG, HE, HG | 4.898 | 12.60 | 0.868 | 4.417 |
| BG → HG (B) | 4.417 | | | 4.496 |
| BG → FG (D) | 5.494 | 15.67 | 0.855 | 5.637 |
| BE → FE (E) | 5.265 | | | 4.823 |
| BE → HE (C) | 6.234 | 20.00 | 0.840 | 6.035 |
| FG → GG (F) | 5.747 | 17.09 | 0.851 | 5.898 |
| HE → GE (G); GG and GE are one gallop | 6.139 | 19.42 | 0.842 | 6.124 |
| BIP → BG2 | 0 | 0.661 | 1.865 | — |
| BG2 → HG2 | 3.359 | 6.21 | 0.901 | 2.227 (HG2_L) |
| BG2 → FG3 | 3.968 | | | 2.965 (FG2) |
| HG2 → C1's BG | 8.649 | 37.91 | 0.814 | 12.92 (HG2_H) |
| HG2 → GG2 | 4.287 | 9.77 | 0.878 | 3.713 |
| GG2 → FG2 | 3.708 | 7.46 | 0.884 | 2.835 |
| FG3's far end, on a bound not yet identified | 13.22 | 87.85 | 0.712 | 19.74 |

What differs from today besides BG2 and FG3: HG2_L and HG2_H are one branch
HG2 that links BG2 to C1's BG and no longer starts at PIP's spread point; FG2
hangs on GG2, not on BG2, and its ends are not identified.

**f. Confirmed with the repository's code** (v2 residual,
`ContactAdmissibility`, `Gait_Identification`, `FloquetAnalysis_Quadruped_v2`
on `candidate_orbits_10_20_0p85_ll0p65.mat`): residual at most 6e-10 (FG3:
5e-8); no leg pulls on PK1, BG2, HG2, FG3, BG or BE; 4 of 174 BG2 columns land
without retraction (speeds 0.05–0.10); +1 on BG2 at 3.34–3.36 and 3.94–3.98,
on BG at 4.39–4.43 and 5.49–5.55, on BE at 5.22–5.26 and 6.21–6.25. Not yet
done with it: refinement, switching, A itself, BIP, GG2, FG2, and every branch
continued in full.

**g. A second leg length, 0.70, for comparison (2026-12-03).** `ll` is the
resting leg length over the torso length, hip to shoulder. References for
animals and robots: `Audit/Parameter_Selection/leg_length_references.md`.
Robots run at 0.65–0.80 (Mini Cheetah 0.76, Cheetah 3 0.75, ANYmal C 0.69). Cats,
from the domestic cat to the tiger, have about 0.65–0.75, whatever their size;
dogs 0.79–0.97 (mean 0.86), a Thoroughbred horse 1.39; cheetahs and greyhounds
0.76 and 0.74 of a longer body measure. 0.65 and 0.70 are both values of a cat
or a robot; a dog needs 0.80 or more. (An earlier version of this paragraph called
0.65 the lower edge of all of them; it did not have the cats.) The tree at
(10, 20, 0.85, ll 0.70),
traced with the screening solver (`tree_10_20_0p85_ll0p7.txt`):

| Orbit | ll 0.65 | ll 0.70 |
|---|---|---|
| PIP → PK1, apex height | 0.690 | 0.748 |
| A | 4.898 | 4.802 |
| BG → HG (B) | 4.417 | 4.290 |
| BE → HE (C) | 6.234 | 6.143 |
| BG → FG (D) | 5.494 | 5.328 |
| BE → FE (E) | 5.265 | 5.191 |
| FG → GG (F) | 5.747 | 5.614 |
| HE → GE (G) | 6.139 | 6.056 |
| BIP → BG2, energy | 0.661 | 0.713 |
| BG2 → HG2 | 3.359 | 3.405 |
| BG2 → FG3 | 3.968 | 4.062 |
| HG2 → C1's BG | 8.649 | 7.007 |
| HG2 → GG2 | 4.287 | 4.387 |
| GG2 → FG2 | 3.708 | 3.595 |
| FG3's far end | 13.22 | 14.19 |
| lowest speed of HG2; stretch that lands without retraction | 3.22; none | 0.51; 0.51–0.87 |

Same links, same order. The difference that counts is the last row: at 0.70
HG2 goes down to mean speed 0.51 on its way from BG2 to C1's BG and lands
without retraction there; up to ll 0.69 it stays above 3.2 and keeps every rule
(`trees_0p85_ll0p67_to_0p75.txt`). At 0.75 HG2 no longer reaches C1's BG: it
ends at a push boundary at mean speed 0.67.

**h. Found while building with the repository's code (2026-12-03).** Columns and
mean speeds at ll 0.65 / ll 0.70.

* *C0 and C1 are stored for both sets*: PIP 163 / 163, BIP 511 / 511, PK1 732 /
  716, BG2 384 / 395, BE1 259 / 250, FG1 166 / 174, HG1 256 / 283, FE1 135 / 131,
  HE1 94 / 93, GG1 279 / 338, GE1 131 / 129. Every C1 column pushes and retracts.
* *BIP → BG2 is a certified link*, as D7 expects: +1 of BIP at E 0.66144, T 1.8646
  at ll 0.65. At ll 0.70 BG2 reaches mean speed 0 at E 0.7130, T 1.8690. The ray needs
  a small step (0.02), because a *second bound* leaves BIP next to it (ll 0.65: E
  0.65989, T 1.86038). That one runs to high speed but lands without retraction in 777 of
  782 columns, so it is listed as a ray and not stored as a branch.
* *FG3's far end is identified.* FG3 (stored as FG2_H: FG2 and FG3 get the same
  label) ends on a *bound at high speed* that is a closed loop of its own: 1030 /
  988 columns, mean speed 13.10–13.25 / 14.05–14.22, through every phase between
  hind and fore legs, all columns pushing and retracting, body very low (apex height
  about 0.2). BG2 reaches the same loop at 13.107 / 14.056. So FG3 links BG2 to
  this loop (BG2_H).
* *FG2 (stored as FG2_L) is a closed loop* at both sets: after 849 / 833 columns it
  comes back to its first orbit with the two fore legs exchanged. GG2 is its only
  link to a stored branch. At 6.245 / 6.027 another gallop (GN2) leaves it, which
  keeps every rule and is stored as a ray (at ll 0.70 since 2026-12-05 as the branch `C2_GG2_H`, §1.7l).
* *C2 is stored for both sets*: BG2 595 / 583 columns, HG2 473 / 1621, FG2_H (FG3)
  608 / 605, GG2 691 / 611, FG2_L 856 / 839, BG2_H 1040 / 998. No leg pulls in any of
  them. Without retraction: 7 / 9 columns of BG2 (mean speed 0.05–0.10 / 0.05–0.13)
  and 0 / 386 columns of HG2 (0.51–0.87).
* *HG2's lowest speed at ll 0.70 (0.51) is not a junction.* A multiplier jumps from 1.13
  to 0.77 between columns 644 and 645, where the branch turns back towards higher
  speeds; M − I has no critical direction there, and no daughter was found.
* *A junction can be found from two branches.* HG1's last column at ll 0.65 lies just
  past A, so A was listed from PK1 and again from HG1. The link table keeps it
  once, at the branch that comes first (PK1).
* *Junction A needs trials inside the planes of one leg-pair swap.* With the usual
  trial directions the switching at PK1 found BG, BE, FG and FE but neither HG nor HE:
  these two leave 21–27° from the bound, and no trial started close enough. The
  option `SwapPlaneTrials` (off by default) adds trials that keep one leg pair
  together; with 24 per plane all six daughters appear at both sets.

**i. BG2 and the gaits at low speed (2026-12-03).** Expected below HG2's junction:
a half-bound with spread fore legs and a gallop, perhaps also a half-bound with spread
hind legs. Mean speeds at ll 0.65 / ll 0.70.

*BG2's crossings.* On a bound each leg pair has one multiplier of its own for
pulling the two legs apart, λ_H (hind) and λ_F (fore). Both were followed along
the whole stored branch, with the determinant of the same block as a second test that
cannot miss a pair of crossings (`bg2_multipliers_low_speed.csv`).

| Crossing of BG2 | ll 0.65 | ll 0.70 | Leads to |
|---|---|---|---|
| λ_H = 1 | 3.352 | 3.399 | HG2 |
| λ_F = 1 | 3.957 | 4.055 | FG3 (`C2_FG2_H`) |
| +1, left and right legs together | 0.256 | 0.239 | a small loop of bounds (below) |

From speed 0 up to its crossing λ_H rises from −0.90 to 1 and λ_F from −0.94 to 1, each
once. So **no half-bound and no gallop leaves BG2 below HG2's junction**, at either leg
length. The third crossing opens a closed loop of bounds at speed 0.256–0.287 /
0.238–0.283, which joins BG2 to the second bound that leaves BIP (§1.7h); nothing
with spread legs leaves it. `FloquetAnalysis_Quadruped_v2` misses this crossing at
0.70, where a complex pair turns into two real multipliers within the same step.

*What exists at low speed.*

* **Hind legs spread: yes, at both.** At 0.70 it is the stored `C2_HG2`, which leaves BG2
  at 3.399 and first runs down to speed 0.51 (no retraction at 0.51–0.87). At 0.65 the
  same gaits are a closed loop of their own, speed 0.520–3.244, which retracts at
  0.815–3.244; stored as `C2_HG1_S`
  (1438 columns, 991 of them retract; 0 to 2 flights, most often one).
* **Fore legs spread: yes, at both, but joined to nothing found.** It retracts at speed
  1.268–2.002 / 1.335–2.196, with the fore legs 0.33–0.49 of a stride apart. Beyond both
  ends a fore leg lands without retraction and the branch runs on to high speed. Stored as
  `C2_FG2_S` up to speed 4.5 on both sides (974 / 954
  columns, 232 / 259 of them retract).
* **Gallop: none found below GG2**, whose lowest speed is 3.708 / 3.595, where it meets FG2.
  About 6,000 directed starts and 120,000 random ones per leg length gave only known
  gallops at speed 1–5: the last run of 60,000 found 221 / 235 gallops, 206 / 220 of them on GG2
  and none slower. No gallop leaves the two slow half-bounds either: on the stretches that
  retract, the stored spectra cross +1 only where the energy turns (0.65: speed 2.961, 2.997
  and 3.244 on `C2_HG1_S`, 2.003 on `C2_FG2_S`; 0.70: 2.196), and an energy turning point
  starts no branch. The search for a separate gallop is a search, not a proof.
  Added 2026-12-04: the slow gallop of (10, 20, 2, 1) carried over to these sets vanishes at
  J 0.94–0.95 on the way (§1.7k).

*Where these gaits hang on the tree.* The slow half-bound with spread fore legs is
the low-speed end of FG2. At J 0.85 the two are apart up to ll 0.78 and one branch from
0.80, where C1 is broken. With J 0.95–1.0 they are one branch from ll 0.75
(`slow_fore_halfbound.csv`). Two sets keep C1's order, start BG2 in place and have all
these links (screening solver; the first one has since been built with the repository's code, §1.7j):

| Link | (10, 20, 1.0, ll 0.80) | (10, 20, 0.95, ll 0.75) |
|---|---|---|
| BG2 → half-bound, hind legs spread, low speed (HG2_L) | 2.92, down to 0.41 | 3.05, down to 0.45 |
| BG2 → FG3 | 3.80 | 3.84 |
| C1's BG → HG2_H, down to | 7.24 → 0.79 | 7.52 → 0.73 |
| HG2_H → GG2 → FG2 | 4.24 → 3.13 | 4.25 → 3.30 |
| FG2, every leg retracting | 1.42 to 14.0 | 1.38 to 13.9 |
| C1: BG → HG, FG; BE → FE, HE; FG → gallop → HE | 4.30, 5.33; 5.05, 6.06; 5.59 → 5.99 | 4.33, 5.37; 5.10, 6.10; 5.63 → 6.02 |

This is the structure of the old road map, except that BG2's fore-spread daughter is FG3.
The slow fore-spread gait still does not branch from BG2 itself: it is reached by C1's BG → HG2_H → GG2 → FG2.
HG2_L and HG2_H end at push boundaries at speed 0.67–0.79 and do not retract below about
0.95 / 0.86. The windows are narrow: at ll 0.80, J 0.95 GG2 links to C1's FG instead, and
from J 1.04 BG2 ends at a push boundary; at ll 0.75 the slow fore-spread gait is apart at
J 0.90, and at J 1.0 BG2 ends at a push boundary (speed 0.089). The first one is the third tree (D10, §1.7j).

*Also found, not stored:* a closed loop of gallops at speed 4.40–8.04 / 4.44–7.60
(hind legs 0.38–0.48, fore legs 0.11–0.16 of a stride apart, every column retracts; at ll 0.70 stored
since 2026-12-05 as `C2_GE2`, §1.7l), and
walks with all four legs unevenly spaced at speed 0.39–0.68, which close on themselves
and never become gallops.

**j. The third tree, (10, 20, 1.0, ll 0.80), as built (2026-12-04).** A dog's leg length (D10). Built and
searched with the repository's code and the same scripts (`10_20_1_ll0p8/`); junctions in the table of the
README, checks in §5.

* C1 keeps its order. BIP → BG2, BG2 → HG2 and BG2 → FG3 are certified, as at the other two sets.
* *The slow gaits hang on the tree.* BG2's half-bound with spread hind legs goes down to speed 0.41
  (`C2_HG0_L`, HG2_L), and FG2 is one open branch that contains the slow half-bound with spread
  fore legs (speed 0.99 to 14.8, every leg retracting at 1.42–14.8). So nothing is stored
  as a separate slow branch.
* *With the contact rules the tree has two parts.* PIP is the root of PK1, the whole of C1, HG2_H, GG2 and FG2; BIP is the
  root of BG2, HG2_L, FG3 and the fast loop. The two parts meet in HG2: HG2_L ends at a push boundary at speed
  0.71 and HG2_H at 0.79, and both lie on one half-bound. Between them lie 57 orbits
  in which legs pull, by up to 0.23 of the body weight, at speed 0.58–0.79 (continued from both ends, `hg2_pulling_stretch_10_20_1_ll0p8.mat`).
  At ll 0.70 the same branch runs through without pulling.
* *Contact rules.* Every column of C0, C1, GG2, FG3 and the fast loop keeps them. Without retraction: 9 of 423 columns
  of BG2 (next to BIP), 197 of 415 of HG2_L (up to speed 0.96), 24 of 715 of HG2_H (below 0.87), 614 of
  1904 of FG2 (both ends). No leg pulls in a stored column.
* *Nearly singular orbits.* A few columns miss the residual limit of 1e-9 slightly, because the
  solver stops early where the equations are almost singular. PK1's column 658 was solved again after making
  its four legs equal; column 574 of FG3 and columns 362–364 of the fast loop from a start shifted slightly along the
  branch (`RepairColumns`). They move by 4e-4 at most.
* *The fast loop's stage is not robust yet.* The stage takes its seeds from FG3's end, columns 551 and 574 of the stored branch. From these the columns of the loop
  fall so that column 701 stops at 2.45e-9, which the shifted starts do not repair. The stored loop was traced with the
  same code from columns 550 and 573 (its `build.seed`), as FG3 ended before its last column was repaired. So the stage, run again as it is, does not reproduce the file.
  Cause: where a bound passes pitch 0 one singular value of the equations is about 1e-5, and the
  damped steps of the solver become smaller than its step limit. Newton steps with the position along the branch
  held fixed reach 1e-12 in two to four steps at every such column tried; the brief for that change is ready
  (`Audit/Parameter_Selection/code/set_10_20_1_ll0p8/brief_repair_by_newton_steps.md`), not sent: the three fix rounds were used.
* *Margins.* At J 0.95 GG2 links to C1's FG instead, and from J 1.03–1.04 BG2 ends at a push boundary (§1.7i, k). This set is
  the narrowest of the three.

**k. Three questions of 2026-12-04: the slow gallop, (10, 10, 2, 1), and BIP at (10, 20, 2, 1).**
Screening solver unless it says otherwise; end orbits of each path checked with the
repository's code. Mean speeds.

*The slow gallop* (reference: `BD2_10_20_2_G2_LS_2.mat` in
`SLIP_Quadruped/P2_Asymmetrical_Gaits_from_Animals/5_Low_Speed_Galloping`). At (10, 20, 2, 1) it
is valid in today's model: an arc of 96 columns at speed 0.308–0.446, no flight, residual at most
1e-10. Every leg pushes at 0.318–0.446 and pushes and retracts at 0.336–0.418. It hangs on the
tree: it leaves `C2_HG2_L` at 0.336 (+1 in the Floquet analysis). Its first 28 columns are the stored ray `GG0`,
which stops where a leg lands without retraction; the whole arc is not stored.
Its other end is a half-bound with spread fore legs at 0.308, just past the push boundary.

Carried towards the new sets in small steps it shrinks and then closes
(`low_speed_gallop_paths.csv`, `low_speed_gallop_and_BG2.png`):

| Set (kl 10, ks 20) | Every leg pushes, speed | Pushes and retracts, speed |
|---|---|---|
| J 2.0, ll 1 | 0.318–0.446 | 0.336–0.418 |
| J 1.8, ll 0.96 | 0.302–0.414 | 0.317–0.378 |
| J 1.6, ll 0.92 | 0.285–0.368 | 0.294–0.332 |
| J 1.4, ll 0.88 | 0.264–0.306 | 0.264–0.283 |
| J 1.26–1.30, ll 0.80–0.86 | | last orbits that retract |
| J 1.11–1.18 | last orbits that push | — |
| J 1.0, ll 0.80 (third set) | none: an arc at 0.043–0.141 with both leg pairs at most 0.03 of a stride apart, pulling slightly | none |
| J 0.94–0.95, ll 0.65 and 0.70 | the arc closes to a point | |
| J 0.85, ll 0.65 and 0.70 | does not exist | |

Larger J widens it (J 4.25: 0.41–0.60). At J 2, ll 1 it needs ks ≥ 16 to push and ≥ 16.5 to
retract; so it is absent at (10, 10, 2, 1). 5,760 further starts from the old slow gallops at J 2, 5, 20 and 200 gave
no slow gallop at the new sets, only walks with both leg pairs about half a stride apart at speed
0.3–0.4.

*(10, 10, 2, 1)* (`tree_10_10_2_1.txt`). C2 is as expected: BIP → BG2 (E 1.0244, T 2.383, every leg
pushing), BG2 → HG2_L 1.489, BG2 → FG3 1.964, HG2_H → GG2 2.801 → FG2 3.21. C1 keeps its
order (A 2.857; BG → FG 3.983; BE → FE 3.478, BE → HE 4.336; FG → gallop 4.165 → HE 4.416), **but
point B changes**: HG1 runs from A down to pronking in place (E 1.410, T 2.362) instead of joining BG, as §1.7d
says of the old road map. BG's first crossing, at 3.201, belongs to HG2_H.

Is there a set between the two that has everything? 397 sets with kl 10, ks 4–16, J 1.1–2.5, ll
0.55–1.0 (`swing_stiffness_map.csv`): the two links "HG1 joins BG" and "BG2 starts in place" almost exclude each
other. Nine sets have both and all the rest, on a ridge one grid step wide: (10, 10, 1.2, 0.70), (10, 11, 1.2,
0.725), (10, 12, 1.2, 0.775), (10, 13, 1.2, 0.80), (10, 13, 1.1, 0.725), (10, 14, 1.1, 0.775),
(10, 14, 1.1, 0.80), (10, 15, 1.1, 0.775), (10, 15, 1.1, 0.80). None at J ≥ 1.3. 20 sets are unresolved
in at least one criterion. The window at J 0.85 (§1.7d) is wider in every direction.

*BIP carried to (10, 20, 2, 1)* (`bounding_in_place_paths.csv`, `bounding_in_place_orbits.mat`). BIP
itself stays valid all the way: at (10, 20, 2, 1) 154 of 155 columns push (E 0.867–3.54, T 2.13–2.39; checked
with the repository's code). The stored `BIP_10_20_2.mat` is mostly its pulling part (751 of 904
columns). **BG2 stops branching from it on the way:**

| Path | BG2 starts from BIP with every leg pushing, up to |
|---|---|
| straight from (10, 20, 1.0, ll 0.80) to (10, 20, 2, 1) | J 1.02 (1.03: push boundary at speed 0.09, rising to 0.278 at J 2) |
| straight from (10, 20, 0.85, ll 0.65) | J 0.946, ll 0.679 (fails at 0.994) |
| from (10, 20, 0.85, ll 0.70), J only | J 0.946 (fails at 0.994) |
| ll 1, J rising | J 1.20 (fails at 1.25) |
| (10, ks, 2, 1) | ks 12.5 (13 borderline) |
| (kl, 20, 2, 1), kl falling | kl 14.75 (fails at 14.5) |

Along the ks path the junction moves along BIP (duty factor 0.47 to 0.58) until it reaches the end of BIP's
pushing part. Beyond that only small bounds with pulling legs, speed up to 0.45, leave BIP.

*What follows.* The slow gallop was found only where BG2 ends at a push boundary, and BG2 starts in
place only where no slow gallop retracts: on the tested paths no set has both. So the parameters decide
between a tree whose C2 is rooted in place and a tree with the slow gallop. The
slow gallop can be shown at (10, 20, 2, 1), where it already hangs on `C2_HG2_L`.

**l. Two more gallops at the reference set (2026-12-05).** Both keep every contact rule in every column (no leg pulls,
none moves backwards, every leg retracts) and were followed with the repository's continuation (Phase 10.7).

* *The fast gallop `C2_GG2_H`* leaves FG2 (`C2_FG2_L`) at mean speed 6.027, between columns 542 and 543, where the
  hind pair turns one way and the fore pair the other (symmetry sB− sF+). Its first orbits are the ray GN2; most of
  it is a gathered gallop with two flights (label GG2). It runs to a fold at 14.174 and back to 14.159, where the body's
  height falls below 30% of the leg length and the continuation stops (502 columns). Neither split between the two
  legs of a pair crosses zero on the way, and the Floquet analysis finds no +1, so FG2 is its only link. The link is
  certified (mark 9 in the README).
* *The loop of gallops `C2_GE2`* (extended gallop, two flights) closes on itself after 368 columns, mean speed
  4.436–7.602, hind legs 0.38–0.48 and fore legs 0.11–0.16 of a stride apart. No multiplier crosses +1 on it, so no
  link joins it to the tree: it is stored as separate, like the slow half-bounds. Its seed is `GE2_loop` in
  `Audit/Parameter_Selection/candidate_orbits_10_20_0p85_ll0p7.mat`: 64 consecutive orbits from a continuation with
  the repository's code, started from an orbit of the screening solver (residual below 1e-12).
* *The other sets.* A ray of the same kind leaves FG2 at ll 0.65 (GN2, 6.245) and at ll 0.80 (GN3, 5.944); both stay
  rays. The loop at ll 0.65 (4.40–8.04, screening solver) is not stored.

**m. The Poincaré section, the fast loop at 0.80, and C2 at (10, 20, 2, 1) (2026-12-06).**

* *There is no extended half of C2 to build.* `PoincareSectionRegulation` writes each orbit at one apex, and the
  letter G or E of `Gait_Identification` is the leg geometry at that apex. An orbit with two flights has one apex in
  each flight, so for those orbits G and E are two cuts of the same orbit; in C2 the chosen apex is in the gathered
  flight. An "extended" copy of the C2 tree would hold the same orbits. BIP's rays BE0, FE0 and GIPE0 are real
  crossings (Floquet multipliers do not depend on the section), and BG2's own first column is labelled BE0, but none of
  them starts a second tree. `C2_GE2` at the reference set is a different family: there the highest apex is in the
  extended flight, and it stays separate (§1.7l). The proposal to build an extended half is dropped.
* *The fast loop at 0.80 now builds from scratch.* `RepairColumns` takes up to 8 Newton steps with a central-difference
  Jacobian and one extra row that holds the column's position along the branch (the direction from its two
  neighbours). The damped solver used before stalled where a singular value is about 1e-5. Stage `BG2_H` at
  (10, 20, 1.0, ll 0.80) now builds from an empty folder: 923 columns (921 before), the same loop. In the edge table only
  the link to FG2_H moves, from columns 914–915 to 917–918 (energy 129.810487 instead of 129.810497). V10.2 to V10.6 pass
  at all three sets with the new files (`Audit/Parameter_Selection/checks_2026-12-06.txt`). This closes the open point
  of §1.7j that the fast loop's stage was not robust.
* *C2 at (10, 20, 2, 1), traced with the build's rules* (pulling allowed, retraction not required, no negative speed;
  seeds from the old J 2 branches; scripts and logs in `Audit/Parameter_Selection/code/j2_traces`):

  | Branch | Leaves | Ends | Notes |
  |---|---|---|---|
  | BG2 | BIP at zero speed (E 1.0245, T 2.3401) | body-height stop near 19.9 | pulls from BIP up to speed 1.362 and back down to its push boundary at 0.284, then pushes |
  | HG2_L | BG2 at 2.226 | BG2 at about 0.33 | closed bubble on BG2; every column pushes and retracts |
  | FG2 | BG2 at 2.965 | BG2 at about 0.35 | the same bubble for the fore pair; 80 orbits at 0.65–1.24 do not retract |
  | HG2_H | C1's BG at 12.92 | zero speed, with both splits zero | pushes and retracts; its end is 0.63 (signature distance) from the stored PIP |
  | GG2 | HG2_H at 3.713 | FG2 at 2.835 | loop of gallops through both points |
  | FG3 with FN2 | — | — | separate: its fore split vanishes only at 19.74, on a bound that is not BG2 (distance 2.7) |

  BIP's junction with BG2 lies on BIP's pulling arc, 24 columns past the end of its pushing arc (E 1.0175). The old
  traces of HG2_L and FG2 seemed to end next to BIP because past their second junction (0.33, 0.35) the continuation
  switched onto BG2 and followed its pulling stretch down to BIP.
* *What this means.* With BG2's pulling stretch counted, the tree at J 2 is one part: PIP → PK → C1, C1's BG → HG2_H →
  GG2 → FG2 → BG2 → BIP. Only the stretch between BIP and BG2's push boundary pulls (grey, D3). Compared with the
  expected structure, two things are still missing at J 2: FG3 does not branch from BG2, and BG2 reaches BIP only
  through pulling orbits. Phase 10.8 has rebuilt J 2 in the build's format and certifies these links (next point).
* *The rebuild (Phase 10.8, 2026-12-07)* in `2_Asymmetrical_Gaits/10_20_2/` gives the same tree. Every junction agrees
  with the traces to 0.001: BIP → BG2 at E 1.024461, T 2.340137; BG2 → HG2_L 2.2261, BG2 → FG2 2.9652; C1's BG → HG2_H
  12.9223; HG2_H → GG2 3.7127; GG2 → FG2 2.8353. `C2_HG2_L` ends at 0.3303, 0.005 from BG2 (column 167), and
  `C2_FG2_H` at 0.3403, 0.007 from BG2 (column 168). These two returns are certified from the ends of the branches.
  They lie just past BG2's push boundary (column 162), where the Floquet analysis rejects columns 160–163 and the
  multipliers near 1 jump, so branch switching finds no daughter there. The tree has 16 branches in one part,
  19 certified links, 27 links to rays and none undecided. Legs pull in 384 of BIP's 804 columns and in 161 of BG2's
  542 (speed up to 1.362). 80 columns of FG2 land without retraction, at speed 0.445–1.233 (the traces gave
  0.65–1.24), and 4 of BG2, at 0.052–0.090. The ray `GG0` at the
  end of `C2_HG2_L` (0.337) is the start of the slow gallop (§1.7k). FG3 is not built at J 2.

**n. In C2 the F and H families come in a low-speed and a high-speed piece (2026-12-09).** The user's remark:
in C2 the F and H solutions usually break into two pieces, one at low and one at high speed, and for some parameters
they join. The branch the user did not want at J 2 was FN3 (the old `C2_FN2`, which continues FG3 past 16.74), not FG3.

* *At (10, 20, 2, 1).* F: the low piece is `C2_FG2_H` (BG2 at 2.965 and back to BG2 at 0.34; the old `F2_L`),
  the high piece is FG3 (the old `F2_H`): 837 columns from a bound at 19.74 down to a fold at 3.45 and up to 16.73,
  where FN2 continues it. Every FG3 column pushes and retracts, the residual is at most 8e-9 and the label is FG3,
  so FG3 is stored again in `10_20_2/C2/C2_FG3_10_20_2.mat` as a separate branch (stage `FG3` of `BuildC2`, from
  `C2/C2_FG3_10_20_2.mat` and its Floquet files). FN2 stays out. With it the J 2 tree has 17 branches (FG3 the
  one separate), one connected part and 19 certified edges; no ray of the tree reaches FG3. H: low piece `C2_HG2_L` (BG2 at 2.226 and
  back at 0.33), high piece `C2_HG2_H` (C1's BG at 12.92 down to zero speed).
* *The old scans* (`S2_Asymmetrical_Gaits_1D`, 536 F2 and H2 files tagged `_L` and `_H`; table in
  `Audit/Parameter_Selection/old_scans_F2_H2_pieces.csv`, speeds are the stored dx), at kl 10, ks 20, ll 1 unless
  stated:

  | Family | Two pieces | One piece, or the low piece runs on to high speed |
  |---|---|---|
  | F | J 2–100: the low piece ends at 3.0 (J 2) down to 2.2 (J 100); the high piece folds at 3.42–3.48 and reaches 17.4–19.8. At J 2 also kl 5, 7–10 and 13–15 | J 0.6–1.8: the low piece runs on from 1.4–0.3 up to 17–29, and the high piece is still there (its fold moves from 4.4 to 2.95). kl 6, 11 and 12 at J 2 (to 16–20). J 0.3–0.5: only the high piece (fold 4.0–4.4, up to 19.3) |
  | H | J 1–1.8: low up to 2.6, high from 3.9 to 4.25 (J 1) growing to 3.3–11.4 (J 1.8). J 2: low 0.36–2.25, high 3.16–12.94; kl 5–15: low up to 1.9–2.4, high from 2.65–3.3 up to 7–18. J 2.5–3: high 3.1–19.6. J 5–100: the high piece reaches down to 1.1–0.3 | ll 1.1 and 1.4 at J 2: one piece (0.42–18.7, 1.15–23.4). J 0.6–0.9: only the low piece (up to 1.1–2.9) |

  The F switch between J 1.8 and 2 is E2 (slice 11a.4: J 1.907 at ll 1, 1.854 at ll 0.9). At the three new sets
  BG2's F daughter is the high piece (FG3, stored as `C2_FG2_H`) and the low piece is `C2_FG2_L`; HG2 is one branch
  at the two sets with J 0.85 and two parts at (10, 20, 1, 0.80) (§1.7e, j).
* *Consequence for the build.* At every set both pieces of F and of H have to be looked for. Branch switching on
  the tree finds only the piece that hangs on it; the other piece is reached by carrying a stored piece in a parameter
  from a set where it exists (FG3 and `HG2_H` from (10, 20, 2, 1), the low pieces from the new sets), with
  `ParameterVarying2D_Quadruped_v2` or the event-map tracker at a fixed orbit measure. Where the two pieces of a family
  exchange arms the junction is an event of the map: E2 for F; the H event (one HG2 at the new sets, two pieces at J 2)
  is not traced yet.

## 2. Flaws of the framework for this work

| # | Flaw | Evidence | Fix |
|---|---|---|---|
| F1 | The admissibility rules are neither checked nor part of the continuation setup. `Quadrupedal_ZeroFun_v2` only asks that a foot is on the ground at its events, so legs may pull; nothing tests swing-leg retraction; negative speed is handled differently by the GUI (`PromptVelocityZeroCrossing = false`: continues silently) and by a stand-alone run (default on: a dialog that stops after 5 s without an answer), and it tests the stored apex dx, not the mean speed (B2: dx = 0 at column 367, mean speed 0 at 372). | §1.3, §1.5, code | Phase 0.1 |
| F2 | One touchdown and one liftoff per leg per stride. Where a leg's force reaches zero mid-stance the leg would lift off and land again; a period-doubling (−1) daughter of PIP lands each leg twice per doubled stride. `BranchSwitching_Quadruped_v2` returns no seeds for '−1'. | BG2's low end; switching code | Phase 8, if needed |
| F3 | Gaits in place are not told apart: `Gait_Identification` labels PIP `PK1` (10 of 10 samples), like forward pronking. `BranchNameParts` does not read `IP`; `RegulateBranchFolder` ranks `C0_` last. | checked 2026-12-01 | Phase 0.2 |
| F4 | Mirror symmetry (x → −x, hind ↔ fore) is not used. For lb = 0.5, krl = 1 a backward orbit is the mirror of a forward one, with F and H swapped and the retraction sign flipped. `B2_10_20_2_G` covers dx −20 … 20; rays at a dx = 0 pitchfork come in mirror pairs; duplicate removal does not see mirrors. | §1.3 | Phase 0.3 |
| F5 | Switching at highly symmetric orbits. PIP keeps every leg permutation; the spread point is claimed to have 4 unit multipliers. Switching samples a sphere of the critical space (axes plus a Fibonacci sphere in 3-D); in more dimensions, and with symmetry, daughters in fixed-point subspaces can be missed or mixed. | switching code | Phase 0.4 |
| F6 | Bifurcation records are scattered (C1 CSVs with earlier names, the September `branch_tree.json`, nothing for C2) and there is no tree plot. In (dx, dphi) the whole PIP family is one point. | — | Phase 0.5 |
| F7 | No Floquet analysis of C0 or C2 (no `C2/_Floquet`). | — | Phases 1, 5, 6 |
| F8 | Continua are defined by the mid-stance spacing (README), but `C2_HG2_H` starts at C0 and ends on `C1_BG2`: one branch links two continua. | §1.4 | D2 |
| F9 | The September files are outside the convention, cannot be rerun (missing archive) and are not trusted (U3). | §1.3 | Phases 1b, 5; D3 |
| F10 | Found on the way (2026-12-02): `FloquetAnalysis_Quadruped_v2` misses a +1 crossing stored twice (two identical columns: the crossing multiplier is 1 at both and is set aside as the family tangent); a long-running MATLAB process keeps a function edited outside it (`BranchFileName`), so background jobs must `rehash` and `clear` edited functions. | delayed PIP 431–432; 15 ray files renamed | open (README, Open items); jobs clear functions |
| F11 | The former reference set (10, 20, 2) lies next to a reconnection of FG2 and FG3 (J 1.9–1.95) and on the far side of BG2's push boundary: the C2 tree computed there is right but not the generic one. | §1.7a | D6, Phase 10 |
| F12 | The steps Floquet → refine → switch → continue → match → tree row were run from scratch jobs that were removed afterwards; a second parameter set would repeat them by hand. | §6 | Phase 10.1 |

## 3. Decisions

### Taken (2026-12-01)

* **U1 — relaxed search.** For the bifurcation search, solutions whose legs
  pull (non-positive leg force) and solutions with non-positive speed are
  allowed. Both are settings of the continuation setup, the same in the GUI and
  in stand-alone calls.
* **U2 — retraction.** Solutions whose swing leg does not retract at
  touchdown (leg angle rate ≥ 0) are not accepted.
* **U3 — C2 from PIP.** The earlier C2 bifurcation runs (September) are not
  trusted; every C2 link is computed again starting from PIP.

* **D3 — pulling orbits found by the search stay in the tree, drawn grey.**
* **D4 — tested (2026-12-01).** Mirrored orbits solve the model on every
  branch tested (8 branches, residual ≤ 2.5e-8; `PK_B2_Parent` 5.6e-6): at
  lb = 0.5, krl = 1 the body is mirror-symmetric. Zero mean speed is crossed by
  five branches: `C1_PK1`, `PK_B2_Parent`, `B2_10_20_2_G`, `BIP_10_20_2`,
  `C2_HG2_H`. For the first three (both pronking families and B2) the backward
  part is the mirror of the forward part (median distance 1e-5–5e-5) and the
  orbit at zero speed is its own mirror, so crossing zero gives nothing new.
  For BIP and HG2_H it is not (median 0.7; the zero-speed orbit is not its own
  mirror): their backward orbits are new solutions, and the mirror of each is a
  forward orbit with F and H exchanged. So the negative-speed setting stays (the
  search needs it at HG2_H-type crossings), and a backward orbit is stored as
  its forward mirror (Phase 0.3).
* **D5 — retraction rule as recommended** (below).
* **D1, D2 — the recommendations are used until you decide otherwise.**

### Decided (2026-12-03): the new set, with the recommendations of D7 and D8

* **D6 — the parameter set: P1.** (10, 20, 0.85, ll 0.65) is
  the only candidate that repairs both C2 links, keeps all of C1 and has room
  on every side (nearest reconnection: J 0.70–0.725). It changes the leg length.
  Not chosen: P2 (ll 1, thin margins), P3 (repairs FG3 only).
* **D7 — BG2's parent.** Bounding in place (BIP) is the root of C2, next
  to PIP as the root of C1 (§1.7b shows PIP itself is excluded while J > 0.25).
* **D8 — retraction next to BIP.** BG2 lands without retraction below mean
  speed 0.10 at P1 (0.05 is exempt today). The rule and the 0.05 stay; that stretch is
  continued with the search preset and drawn grey (D3).

* **D9 — a second set for comparison (user, 2026-12-03).** The tree is built at
  ll 0.65 and at ll 0.70, the other parameters equal, with the same scripts and
  side by side in `10_20_0p85_ll0p65/` and `10_20_0p85_ll0p7/`. Which of the two
  becomes the reference is decided when both are built. Both are built. Leg lengths of
  animals do not decide it (both are a cat's); what does is how the slow half-bound
  with spread hind legs is stored: part of HG2 at 0.70, a separate loop at 0.65
  (§1.7i).
* **D10 — a third set, (10, 20, 1.0, ll 0.80): built (user, 2026-12-04).** A dog's leg
  length, and the only kind of set found where the slow half-bounds of both kinds
  hang on the tree and C1 keeps its order (§1.7i). Built as slice 10.6, results in §1.7j.
  Its margins are narrow (J 0.95 and J 1.04 already change a link), and with the contact rules its tree has two parts.
* **D9 decided (user, 2026-12-04): (10, 20, 0.85), ll 0.70 is the reference set.** The other sets stay next to it for comparison.
  The three candidates were: 0.65: the widest margins, every link in one tree, no leg ever fails to retract on HG2, but
  both slow half-bounds are separate. 0.70: the same tree, the slow half-bound with spread hind legs is part
  of HG2. J 1.0, ll 0.80: both slow half-bounds on the tree, narrow margins, HG2 cut by a pulling stretch.
  Reasons for 0.70: every link in one tree without pulling legs; more room in J than at 0.80; and the slow half-bound with
  spread hind legs on the tree. Room in J at 0.70 (`screening.csv`, `bounding_in_place_paths.csv`): C1's order, HG1 on BG, BG2 from bounding
  in place and FG3 on BG2 hold at J 0.80, 0.85, 0.90 and 0.95; at 0.994 BG2 no longer starts in place. J below 0.80 was not
  screened, and the links of GG2 were traced at 0.85 only. Accepted with it: the one with spread fore legs is separate,
  and there is no slow gallop (§1.7k); that one is shown at (10, 20, 2, 1).

### Details (D1 and D2 still open)

* **D1 — names of gaits in place.** Recommended: `[pattern][IP][G|E][flights]`,
  `IP` when the mean speed over the stride is zero, the suspension letter kept
  when G or E and dropped when N for PK, APC, ATR (forward pronking stays
  `PK1`). Ordinary PIP: `PKIP1` (`C0_PKIP1_10_20_2`, used now); spread halves
  `PKIPG1`, `PKIPE1`; bound in place `BIPG2`, … Alternative: `IP` replaces the
  suspension letter everywhere (`PKIP1`, `BIP2`); the spread halves then collide
  with ordinary PIP and need tags.
* **D2 — continuum of a branch that links two.** (a) where it was found
  (today's rule); (b) the C0 junction it descends from; (c) the mid-stance
  spacing. Recommended (b), with the other link recorded as an edge.
* **D5 — the retraction rule (decided):** (a) the sign follows the
  direction of travel, sign(mean speed) · dalpha < 0 for every landing leg, so
  a backward orbit retracts with dalpha > 0; (b) the rule is not applied to
  gaits in place and below |mean speed| 0.05 (PIP lands with dalpha = 0 and is
  the root; `C2_HG2_H` columns 1–17 lie within 0.01 of dx = 0); (c) dalpha
  relative to the torso, as you stated (dalpha + dphi gives the same verdict on
  all but 19 of the 8,827 moving C1 and C2 columns, all in FG2). With this rule `C2_FG2` columns
  23–147 are rejected (fore legs), which cuts FG2's link between BG2 #10 and
  #105 in two; and 764 of FN2's 1273 columns are rejected.

## 4. Phases

**Phase 0 — framework (F1, F3–F6)**
* 0.1 **Admissibility settings.** `ContactAdmissibility(results)` in
  `4_Solution_Management` (from `Admissibility_Audit/AdmissibilityScan.m` and
  `RetractionScan.m`): per column the min stance leg force, the mean speed, the
  leg angle rate before each touchdown, and the verdict of three rules,
  *push* (min leg force ≥ −1e-6), *forward* (mean speed ≥ 0, or in place) and
  *retract* (D5). Continuation settings with one name everywhere:
  `AllowTension` (default false), `AllowNegativeSpeed` (default false),
  `RequireRetraction` (default true). A rule that is not allowed stops the run
  at the first column that breaks it and records that column as a boundary; an
  allowed rule only flags the columns. Preset *Bifurcation search* (U1, U2):
  `AllowTension = true`, `AllowNegativeSpeed = true`, `RequireRetraction =
  true`; a link that is blocked only by retraction is reported, not crossed.
  * Stand-alone: `runOptions` of `NumericalContinuation1D_Quadruped_v2`,
    `scanOptions` of `NumericalContinuation2D_Quadruped_v2`, the options of
    `ParameterVarying2D_Quadruped_v2`, `switchOptions` of
    `BranchSwitching_Quadruped_v2` (rays) and the runs of
    `CriticalOrbitRefinement_Quadruped_v2`.
  * GUI: three check boxes and the preset in the Continuation tab's setup,
    used by 1D, Para and 2D and, through `Host.ContinuationOptions`, by the
    Floquet tab's ray continuation; the Solve tab shows the three verdicts of
    a solved orbit; the State Plot draws columns that break a rule grey.
  * Zero speed is detected from the mean speed; `AllowNegativeSpeed`
    replaces `PromptVelocityZeroCrossing` (kept as an alias).
  * Saved with every branch: the settings in `continuationInfo`, the
    verdicts per column; `FloquetAnalysis_Quadruped_v2` flags columns.
* 0.2 `IP` (D1): mean speed from the stride `Gait_Identification` already
  integrates for the apex count; `BranchNameParts`, `BranchFileName`,
  `RegulateBranchFolder` (rank C0 first), README.
* 0.3 `MirrorOrbit` and a mirror-aware `OrbitSignature`; D4 in
  `RegulateBranchFolder` and in switching (one ray per mirror pair).
* 0.4 Symmetry-split switching: project the critical space on the
  fixed-point subspaces of the leg permutations (left ↔ right, hind ↔ fore with
  mirror, diagonal) and switch in each; sample the sphere only in what remains.
* 0.5 `2_Asymmetrical_Gaits/bifurcation_tree.csv` (nodes: branch file,
  continuum, label, verdicts; edges: parent and bracket, daughter and column,
  dx, E, T, multipliers, nullity, symmetry of the kernel, rules broken on the
  way, status certified / evident / candidate) and `BifurcationTreePlot` (tree
  graph; mean speed vs energy with dphi). The C1 rows come from
  `bifurcation_links.csv`.

**Phase 1 — C0 from PIP** (search preset)
* 1a Floquet along `C0_PKIP1` (y 1–3, 228 columns): every +1, −1 and complex
  crossing, refined. Extend PIP above y = 3 if a crossing lies near the end
  (the family exists up to y 20, where the stance leg length reaches 0).
* 1b Delayed PIP from PIP: continue `C0_PKIP1` towards its zero-flight end
  (y → 1) with legs allowed to pull and test whether the run, or a switch
  there, enters the delayed family. If the singular limit blocks it, solve one
  delayed orbit with the v2 solver from the vertical stance–flight solution,
  continue the delayed family with v2 and run Floquet along it. Its crossings
  are checked against the September BP1 claim (E 1.087456) only afterwards.

**Phase 2 — C0 → C1**: switch at y ≈ 1.117; rays continued both ways.

**Phase 3 — the spread point** (y ≈ 1.224): nullity, symmetry split, every
ray continued; daughters in place go to C0 (spread halves), travelling ones to
C2. Look for a hind/fore antiphase daughter (bound in place → BG2?).

**Phase 4 — other C0 crossings** from Phase 1 (ordinary and delayed PIP), the
same way. A −1 crossing is recorded; its daughter needs Phase 8.

**Phase 5 — BG2 search (U1)**: continue `C2_BG2` past its low-speed end
(dx 0.27) with the search preset: through the stretch where legs pull and
through zero mean speed. Floquet along the whole extended BG2; refine and
switch every crossing; follow each daughter, in particular the family in
place met at zero mean speed and any pronking family met on the way, until a
chain reaches ordinary or delayed PIP (Phases 1, 4). That chain is C0 → C2.
Only then compare with the September BP2 claim (dx 0.593431).

**Phase 6 — the rest of C2 from the BG2 chain**: Floquet along every C2
branch; every +1 refined and switched; each §1.4 candidate confirmed or
refuted; parents of the unattached ends; the ten C1 high-speed critical orbits
switched (BG 12.94 should give HG2_H).

**Phase 7 — boundaries of the accepted tree**: locate and refine each orbit
where a rule starts to fail (extra equation: min leg force = 0, or the
touchdown rate = 0): BG2 at dx 0.27 (push), FN2 near column 510 and FG2 at
columns 23 and 147 (retract), the zero-speed crossings (forward).

**Phase 8 — conditional: two contacts per leg per stride.** Needed if a −1
crossing of PIP leads towards C2, or to continue BG2 past its push boundary
with legs that lift off. A new zero function with two touchdowns and liftoffs
per leg (17 event times), its continuation and Floquet; scoped after Phases 1
and 5.

**Phase 9 — tree, figures, README**: C0, C1, C2 tree (graph and mean speed vs
energy) with the rules each node and edge breaks, side by side with the
paper's points A–G; table of the common asymmetrical gaits reached;
`2_Asymmetrical_Gaits/README.md`; what of the September files stays (D3).

**Phase 10 — the tree at the new parameter sets** (D6, D9, D10; eight
slices, each one Codex run, reviewed before the next)

Data go to `2_Asymmetrical_Gaits/10_20_0p85_ll0p65/`,
`…/10_20_0p85_ll0p7/`, `…/10_20_1_ll0p8/` and (10.8) `…/10_20_2/`, each with its own `C0`, `C1`, `C2`,
`bifurcation_tree_edges.csv` and `_nodes.csv`, so `BifurcationTreePlot` works on
them as they are. The scripts are shared and stay in
`2_Asymmetrical_Gaits/Tree_Build/`; their first argument is the name of the set
(the folder name), and `TreeParameterSet` holds what differs between the sets.
File names follow the convention (`BranchFileName`), e.g.
`C2_BG2_10_20_0p85_ll0p65.mat`. The older (10, 20, 2) files directly in `2_Asymmetrical_Gaits/` are not touched;
`10_20_2/` is a new build of that set.

*Common constraints:* MATLAB R2025b, no new toolbox; no change to
`1_Dynamic_Frameworks`, to existing function signatures or to existing data
files; long runs in the background in a `_scratch_*` folder, but every script
that makes a stored result is kept next to it (F9, F12); no commit, push or new
branch by Codex. *Path* for every command, from the `SLIP_Quadruped` folder:
`P="for d={'1_Dynamic_Frameworks','2_Graphic_ToolBox','3_Numerical_Search','4_Solution_Management'}, addpath(genpath(d{1})); end"`
(checked: every pipeline function resolves). `G=P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits`,
`B=$G/Tree_Build`. Every check script uses `assert` with the numbers of
its validation rows, so a failed row ends `matlab -batch` with a non-zero exit.
MATLAB does not start in Codex's sandbox: Codex checks its code with `mlint` and
`git diff --check`, Claude runs the builds and the checks.

* **10.1 Daughters of a branch in one call — built (2026-12-03), V10.1 pass.**
  * Goal: Floquet, refinement, switching, continuation of the rays and matching
    against stored branches in one function.
  * Files: new `3_Numerical_Search/2_Floquet_Algorithm/BranchDaughters_Quadruped_v2.m`;
    new `2_Asymmetrical_Gaits/Audit/Parameter_Selection/CheckBranchDaughters.m`;
    one line in the root `README.md` where the Floquet tools are listed.
  * Interface: `[edges, info] = BranchDaughters_Quadruped_v2(branchFile,
    knownFolders, outFolder, opts)`. `edges`: a table with the columns of
    `bifurcation_tree_edges.csv`. `opts`: `Indices`, `Radius`, `RaySteps` (60),
    `AdmissibilityPreset` ('search'), `RequireRetraction` ([] = the preset's; the
    preset `search` still asks for retraction, so rays next to a gait in place
    need `false`), `MatchTolerance` (1e-3, polyline distance in `OrbitSignature`
    space), `SpeedRange`, `Root`, `Reuse`, `Verbose`.
  * Steps: (1) `FloquetAnalysis_Quadruped_v2` on `Indices`, one call per run of
    consecutive columns, repeated columns left out (F10); (2) each '+1' →
    `CriticalOrbitRefinement_Quadruped_v2`, widening the bracket by one column
    when it fails at the ends; (3) `BranchSwitching_Quadruped_v2`; (4) each ray
    → `NumericalContinuation1D_Quadruped_v2` (`PreserveSeedOrder`,
    `DirectionCount` 1), saved in `outFolder/_Rays` with `BranchFileName`;
    (5) match each ray, also with left and right relabelled and mirrored, to the
    branches in `knownFolders`; (6) one row per daughter (relabelled copies
    share it), status `certified` when
    the ray lands on a stored branch, `new` otherwise, `rules_broken` from
    `ContactAdmissibility`. '−1' and complex crossings are listed in `info`.
  * Tests: `matlab -batch "$P; addpath('$G/Audit/Parameter_Selection'); CheckBranchDaughters"`
    runs it on `C1/C1_BG2_10_20_2.mat` (columns 30–75 and 235–250) and on
    `C2/C2_BG2_10_20_2.mat` (columns 80–110), output in a temporary folder.
  * Done when: V10.1.
* **10.2 C0 and C1 at the new sets — built (2026-12-03), V10.2 and V10.3 pass at both.**
  * Goal: PIP, BIP, PK1 and the eight C1 branches, certified.
  * Files: new folder `$B` with `TreeParameterSet.m`, `BuildC0C1.m` and
    `CheckC0C1.m` (kept). `BuildC0C1(set, stage)` runs one stage,
    `BuildC0C1(set)` all of them in order; stages that do not need each other run
    as separate `matlab -batch` processes (continuation takes 1–3 s per column,
    Floquet 3–5 s).
  * Steps: (1) seeds from `candidate_orbits_<set>.mat` (PK1, BG);
    PIP from the closed-form vertical orbit; BIP from the zero-speed end of
    BG2; (2) continue them. C1's BG and BE are one curve through A (tested
    2026-12-03: 643 columns from either seed cover the same orbits): one run,
    cut at A, where the gap between the hind and fore mid-stances changes sign;
    (3) `BranchDaughters` on PIP and PK1 → the six rays at A; (4) FG1, FE1,
    HG1, HE1 continued in full from their rays and cut at the bound, where the
    split of the leg pair changes sign; the gallop the same way from FG1's
    crossing F to HE1 (G), cut into GG1 and GE1 where the gap changes sign (the
    same cuts as in the (10, 20, 2) files); (5) `RegulateBranchFolder`;
    (6) `BranchDaughters` again on the regulated files, mean speed ≤ 9, for the
    edge table.
  * Fallback for a missing seed: `ParameterVarying2D_Quadruped_v2` from the
    (10, 20, 2) branch, **ll first, then J**: C1's order holds at every step
    of that path (`fallback_path_ll_then_J.csv`, `margins_…csv`); with J first,
    C1's BG and BG2 exchange arms at ll 1 (§1.7a). Only for C0, C1 and BG2: the
    F gait on BG2 changes partner on the way, so C2's daughters come from
    switching at the new set (10.3), never from moved (10, 20, 2) files.
  * Tests: `matlab -batch "$P; addpath('$B'); CheckC0C1('<set>')"` for both sets.
  * Done when: V10.2, V10.3.
* **10.3 C2 at the new sets — built (2026-12-03), V10.4 and V10.5 pass at both.**
  * Goal: BG2 from BIP, HG2, FG3, GG2, FG2, certified, and the open ends named.
  * Files: `$B/BuildC2.m`, `$B/CheckC2.m` (kept; `BuildC2(set, stage)` as in
    10.2), `C2/` of each set.
  * Names: FG2 and FG3 get the same label, and so do BG2 and the fast loop of
    bounds. They are stored as `C2_FG2_L` (FG2), `C2_FG2_H` (FG3), `C2_BG2` and
    `C2_BG2_H` (the loop).
  * Steps, one stage each: (1) `BG2`: from its orbit with mean speed 0 up to its
    torso stop, search preset with `RequireRetraction` false and
    `AllowNegativeSpeed` false (the preset alone still stops where a leg does not
    retract, and runs on through zero speed into the mirrored backward half);
    (2) `daughters-BIP`: the ray that leaves BIP lies on BG2; radius 0.02, because
    a second bound leaves next to it; (3) `daughters-BG2` → HG2, FG3, loop;
    (4) `HG2` up to C1's BG and `FG2_H` up to the loop, each with its daughters;
    (5) `GG2` from HG2 to FG2; (6) `FG2_L` and `BG2_H` as closed loops, stored from
    column 11 of the run so that the junction they were started from is not on
    the seam, each with its daughters; (7) `edges`: match every ray against all
    stored branches.
  * Dropped: `RuleBoundaryRefinement_Quadruped_v2` for BG2's retraction boundary.
    The columns that break a rule are counted in `bifurcation_tree_nodes.csv`; the
    boundary itself is at mean speed 0.10 or below and no junction lies near it.
  * Tests: `matlab -batch "$P; addpath('$B'); CheckC2('<set>')"` for both sets.
  * Done when: V10.4, V10.5.
* **10.4 Trees, figures, README — built (2026-12-03), V10.6 passes at both.**
  * Goal: the new trees in the same form as the (10, 20, 2) one, and the three sets
    side by side.
  * Files, per set: `bifurcation_tree_edges.csv`, `_nodes.csv`,
    `_Tree/bifurcation_tree.png` (stored branches) and
    `_Tree/bifurcation_tree_with_rays.png`; `$B/BuildTree.m`, `$B/CheckTree.m`.
    For all three: `$B/CompareTrees.m`, `$B/Comparison/tree_links.csv` and
    `tree_branches.png`; a section in `$G/README.md`. `BifurcationTreePlot` has the
    option `'Rays'` ('show' or 'hide').
  * Steps: (1) `BuildTree(set)`: nodes with the rules each breaks, both figures;
    (2) `CheckTree(set)`; (3) `CompareTrees()`; (4) README.
  * Tests: `matlab -batch "$P; addpath('$B'); CheckTree('<set>')"`.
  * Done when: V10.6.
* **10.5 Slow half-bounds — built (2026-12-03), V10.7 passes at both.**
  * Goal: store the half-bounds at low speed that lie on no branch of the tree
    (§1.7i), with a check that they stay apart from it.
  * Files: `$B/TreeParameterSet.m` (field `separate`), `$B/BuildC2.m` (stages `FG2_S`,
    `HG2_S` and their daughter stages), `$B/CheckC2.m`, `$B/CheckTree.m`,
    `$B/CompareTrees.m` (a fourth row, low speed). Data: `C2/C2_FG2_S_<set>.mat` at
    both sets, `C2/C2_HG1_S_<set>.mat` at ll 0.65.
  * Steps: (1) `FG2_S` from the middle of the seed arc in both directions up to mean
    speed 4.5; (2) `HG2_S` as a closed loop; (3) daughters on the columns that
    retract. The stage `edges` was not run again: no daughter was found, and none of
    the 110 / 99 stored rays comes closer than 0.5 to the new branches (a match is
    below 0.001).
  * Done when: V10.7.

* **10.6 The third set, (10, 20, 1.0, ll 0.80) — built (2026-12-04), V10.2 to V10.6 pass.**
  * Goal: the same tree at a dog's leg length (D10), with the scripts of 10.2 to 10.5.
  * Files: `$B/TreeParameterSet.m` (third set; names and ends of HG2, the expected number of
    connected parts), `$B/BuildC0C1.m`, `$B/BuildC2.m` (HG2 as one branch or as two, `HG2_L` and `HG2_H`, that end at a push boundary;
    FG2 as a closed loop or an open branch), the three checks, `$B/CompareTrees.m` (four
    sets), `$B/private/{FindDaughters, FollowRay, PlotTreeComparison, TreeBuildSettings, RepairColumns}.m`.
  * Fixes after the first run (three rounds): (1) PK1's column 658 stopped beside the orbit with the legs
    slightly apart: made equal and solved again; (2) `HG2_H` is started from column 61 of its ray, where the first solve
    converges; (3) columns just above the residual limit next to nearly singular orbits are solved again from a start
    shifted along the branch (`RepairColumns`). None of them touches the two sets built before.
  * Done when: V10.2 to V10.6 for the third set, and again for the first two.

* **10.7 Two more gallops at the reference set — built (2026-12-05), V10.2 to V10.7 pass at all three sets.**
  * Goal: store the fast gallop that leaves FG2 and the loop of gallops of §1.7i at (10, 20, 0.85, ll 0.70) (§1.7l).
  * Files: `$B/TreeParameterSet.m` (`GG2_H`, `GG2_H_top`; a third separate entry, `C2_GE`), `$B/BuildC2.m` (stages
    `GG2_H`, `GE2` and their daughter stages), `$B/CheckC2.m`, `$B/CompareTrees.m` (link 9),
    `$B/private/{FollowRay, TreeBuildSettings}.m` (a ray ends at a crossing, a push boundary or the stop at low body
    height). Data: `C2/C2_GG2_H_10_20_0p85_ll0p7.mat`, `C2/C2_GE2_10_20_0p85_ll0p7.mat`, the seed `GE2_loop`.
  * Steps: (1) `GG2_H` from the ray GN2 up to the body-height stop (22 min); (2) `GE2` as a closed loop (11 min);
    (3) daughters on both: none; (4) `edges` (1.1 h), `BuildTree`, the checks at all three sets, `CompareTrees`.
  * Done when: V10.4, V10.5 and V10.7 with the new values; the other two sets unchanged.

* **10.8 The tree at (10, 20, 2, 1) in the build's format — built (2026-12-06 and 07), the checks pass at all four sets.**
  * Goal: build (10, 20, 2, 1) again, bounding in place included, in its own folder `10_20_2/` with the scripts of
    this phase, so that the links of §1.7m are certified the same way as at the other sets.
  * Files: `$B/TreeParameterSet.m` (fourth set `10_20_2`; new fields `HG2_return`, `FG2_H_return`, `FG2_L_parent`,
    `BG2_pullingTop`, `FG2_H_retractionLimit` and `bip`), `$B/private/TreeBuildSettings.m` (daughter rows only for the
    branches a set has; `returnLevel`, `returnDistance`), `$B/BuildC0C1.m` (BIP with pulling allowed where the set asks
    for it), `$B/BuildC2.m` (no `FG2_L`, `BG2_H`, `GG2_H` or separate stages at J 2), `$B/CheckC0C1.m`, `$B/CheckC2.m`
    (BG2's pulling stretch, FG2's stretch without retraction, the two returns to BG2), `$B/CompareTrees.m` and
    `$B/private/PlotTreeComparison.m` (four tree sets, the older J 2 files no longer read; links 10 and 11),
    `$B/private/{FollowRay, MeasureCrossings}.m` (a ray also ends where a split that has left zero comes back to zero).
    Data: `10_20_2/` with `C0`, `C1`, `C2`, the two tables and `_Tree`; seed
    `Audit/Parameter_Selection/candidate_orbits_10_20_2.mat`.
  * Steps: (1) C0 and C1 as at the other sets; BIP with pulling allowed (804 columns, 384 pull). (2) BG2 from BIP
    (542 columns). (3) `HG2_L` and `HG2_H`. (4) `FG2_H` stopped with `FollowRay:NoCrossing`: it comes back to BG2, and
    its fore split returns to zero without changing sign. Fix round 1 added the return rule (a ray ends at the first
    column back within 1e-7 after the split has exceeded 1e-3); the three other sets give the same check output as
    before. (5) `FG2_H` (314 columns, ends at 0.340), the daughter stages, `GG2` (726 columns, from `HG2_H` to
    `FG2_H`). (6) `edges` (1.5 h), `BuildTree`, the checks at all four sets, `CompareTrees`.
  * The two returns to BG2 are certified from the ends of the branches, not by branch switching. They lie just past
    BG2's push boundary (column 162, speed 0.28): the Floquet analysis rejects columns 160–163 and the multipliers
    near 1 at columns 164–170 jump, so switching at columns 166–169 finds no daughter. `CheckC2` certifies a return
    when the last column of `C2_HG2_L` or `C2_FG2_H` has the expected speed (± 0.02) and lies within 0.02 of a column
    of BG2 (state rows 1:13).
  * Done when: V10.2 to V10.6 at `10_20_2` with the values under the table of §5, and the other three sets unchanged.

**Phase 11a — two-parameter map of the structural events (design, 2026-12-06; not started).**

*Why.* §1.7d–k found the tree's features one path at a time: each feature switches on or off at one parameter value on
each path, and the windows where all features hold are narrow (§1.7j, k). A map of where each feature switches, in two
planes, says at once whether a set with every expected link exists, and where. The grids of §1.7k sample the
same question coarsely and with the screening solver only.

*Events.* Each is one scalar test function g(p) that changes sign where the feature switches. Each g is computed at a
fixed parameter set from one branch near a known orbit.

| Event | Feature that switches | Test function g | Known on paths (§1.7) |
|---|---|---|---|
| E1 | BG2 starts in place with every leg pushing | smallest leg force (over the stride) of the BIP orbit where BG2 leaves BIP; 0 when the junction reaches the end of BIP's pushing arc | J 1.02 (0.80 → J 2 path), 0.946 (from 0.65 and 0.70), 1.20 (ll 1), ks 12.5–13, kl 14.5–14.75 |
| E2 | FG3 branches from BG2 (its fore split vanishes on BG2) | speed gap between FG3's fore-split junction and BG2: distance of FG3's λ_F = 1 orbit from BG2, signed by which bound it lies on | FG2/FG3 reconnection at J 1.9–1.95 (F11); separate at J 2 (§1.7m) |
| E3 | the slow gallop pushes (and retracts) | largest, over the slow-gallop arc, of the smallest leg force (and of the retraction margin) | pushes to J 1.11–1.18, retracts to 1.26–1.30, closes at 0.94–0.95 (§1.7k) |
| E4 | HG1 joins C1's BG at B | which branch HG1 reaches from A: signed distance of HG1's far end to BG versus PIP | changes between ks 20 and 10 at J 2, ll 1 (§1.7k) |
| E5 | GG2 ends on FG2 (not on C1's FG) | sign of the split that GG2's end crossing zeroes | J 0.95 at ll 0.80 (§1.7j) |
| E6 | HG2_L and HG2_H join without pulling | smallest leg force along HG2 between its two parts | pulls at ll 0.80 (0.23 of body weight), not at 0.70 (§1.7j) |

*Planes.* (J, ll) at kl 10, ks 20, J 0.8–2.1, ll 0.6–1.0 (contains all four built sets); (J, ks) at kl 10, ll 0.80,
J 0.8–2.1, ks 10–20 (contains the third set and the ridge of §1.7k). J 2, ll 1 is a corner of the first plane.

*Method.* (1) Evaluate g at a fixed set: carry the needed branch from the nearest evaluated set by continuation in
one parameter (`NumericalContinuation2D_Quadruped_v2` scans a branch over a parameter; only a short stretch around
the event is needed), then locate the event on it with the existing tools: `FloquetAnalysis_Quadruped_v2` and
`CriticalOrbitRefinement_Quadruped_v2` for a multiplier at +1, `RuleBoundaryRefinement_Quadruped_v2` for the orbit
where a leg starts to pull or stops retracting. What is new is only the outer loop over parameters. (2) On each path of §1.7 the sign
change is already bracketed; bisect to 1e-3 in the parameter. (3) Trace the curve g = 0 from that point with a
predictor–corrector in the plane: step 0.02–0.05 along the tangent (from the finite-difference gradient of g), correct
along the normal by secant, and warm-start every solve from the previous point. Stop at the plane's edge or where g
cannot be evaluated (the branch or the junction is lost), and record why.

*Checks.* At every fifth point on each curve, build the branch at both sides (normal offset ±0.01) with the
repository's continuation and confirm the feature switches. At the four built sets, the signs of all g must agree
with the stored trees and edge tables.

*Outputs.* One CSV per event and plane (parameter pair, g's gradient, the orbit at the event); one figure per plane
with all curves, the four built sets, and the shaded region where every expected feature holds.

*Where the code goes.* A new folder `3_Numerical_Search/3_Event_Maps` (MATLAB, written by Codex): one function per
event that returns g and the event orbit, one curve tracer shared by all events, one script per plane. The screening
solver is used only to cross-check a few points.

*Seeds from the old gallop survey* (`S3_Galloping_Gaits_Para_Varing` of the old repository, scanned 2026-12-06,
`Audit/Parameter_Selection/s3_gallop_survey.csv`, script `code/s3survey.m`). 121 branches, all at ll 1: kl 10 with ks
moving along the branch (0.006–524, J 0.6–2.5), ks 10 with kl moving (2.5–133, J 0.5–1.5), and kl = ks = 10 with J
moving (0.22–116). Every column pushes and nearly every one retracts; labels GG1–GG4 and GE1; mean speed 1.1–25. The
old solver solved the orbit and the moving parameter with one equation fewer than unknowns, so the path through the
family is the solver's choice, not a physical condition: these branches say where gallops exist and give seeds,
but they are not event curves. 55 of them exceed today's residual limit of 1e-9 (up to 4e-7) and must be solved again
before use. The slowest are gathered gallops at speed 1.11–1.25 (J 1.8–2.5), on branches that run down to ks below 0.1.

*Order and cost.* E1 first (one branch, BIP, and one junction; all bracketing points known), then E2 and E3 (they
decide the two open items of §1.7m), then E4 to E6. A point of E1 needs BIP carried in one parameter and one Floquet
pass near the junction, about 1–3 min; a curve of 50 points about 2 h. E2 and E3 need longer branches, about 5–10 min a
point.

*Open questions for the user.* Which plane first; whether ll 0.80 is the right fixed leg length for the (J, ks) plane;
whether lb or krl (the two parameters not yet varied) should be a third plane. *Answered 2026-12-07:* (J, ll) first.
The other two questions stay open until that plane is mapped.

*Where the code goes, as built.* The parts that work for any event are in `3_Numerical_Search/3_Event_Maps`:
`TrackCrossing_Quadruped_v2` carries a +1 crossing of a parent branch to new parameters, and
`BracketEvent_Quadruped_v2` marches along a path and bisects the first sign change. The push margin of
`RuleBoundaryRefinement_Quadruped_v2` becomes a shared function, `ContactMargins_Quadruped_v2`. The study's own
code (start states read from the built trees, the paths, the plane scripts) goes in `2_Asymmetrical_Gaits/Event_Maps/`,
next to `Tree_Build`, with its output in `Event_Maps/J_ll/`.

**11a.1 E1 on four paths of the (J, ll) plane (started 2026-12-07).**
* *Test function.* g = the push margin of the BIP orbit where BG2 leaves BIP: the smallest over legs of the compression
  rate at touchdown, the extension rate at liftoff, and the force over kl·ll at stance phases 0.02–0.98, the same
  measure `RuleBoundaryRefinement` uses for push boundaries. g > 0 while every leg pushes there.
* *Tracking the junction.* From the stored junction of a built tree, the two BIP columns around the crossing are
  carried to the new parameters (`ParameterInterimSearch`). BIP is continued 8 steps each way at radius 0.02 (in-place
  columns only), the Floquet analysis is run on that stretch, and the crossing is picked by three tests:
  * its critical direction agrees with the last one (|cos| ≥ 0.9);
  * the multiplier crosses 1 the same way as energy rises;
  * it is the crossing nearest to the carried columns.

  The direction test matters because at the reference set the same multiplier also crosses at columns 59–60 (falling)
  and 93–94: the junction is at 68–69, where it rises. Every point is warm-started from the last one.
* *Paths.* J rising at ll 0.65, 0.70 and 0.80 from the three shorter-leg sets (to J + 0.25); J falling at ll 1 from
  (10, 20, 2, 1) to J 1.0. Step 0.02, halved on failure down to 0.0025; bisection to 1e-3 in J.
* *Checks* (`Event_Maps/CheckE1.m`):
  * `RuleBoundaryRefinement` gives exactly the same result as before the change (BIP at J 2, columns 420–421: s
    0.361485190511, leg 3 at touchdown, E 1.01742869241).
  * The push margin agrees with `ContactAdmissibility` on every BIP column at J 2.
  * The sign of g at the four built sets is +, +, +, −.
  * A zero step reproduces the stored junction at the reference set.
  * A step of 0.01 in J moves it smoothly.
* *Expected.* The screening solver (§1.7k) bracketed the event at J 0.946–0.994 for ll 0.70, at about 1.02 for ll 0.80
  (on the line to J 2, ll 1) and at J 1.20–1.25 for ll 1. The four located points seed the curve tracer (slice 11a.2).
* *Done when.* `CheckE1` passes; each path ends in `event` with a bracket ≤ 1e-3; `E1_events.csv` lists the four
  points and they agree with the screening brackets, or the differences are explained.
* *Status (2026-12-08).*
  * Code by Codex in session `01a253fc-264e-7aa0-b8fc-8db860e31de5`, with one fix round.
    * The first version carried the two seeds with `ParameterInterimSearch`. Because they lie on either side of the
      branch point, one of them slid onto BG2 itself: mean speed 0.00127 at J 0.86.
    * In-place parents are now carried with zero mean speed and each seed's own energy held fixed, as `SolveInPlace`
      does in the build (residual 2e-13 out to J 0.89).
  * `CheckE1` passes all five checks.
  * At the built sets (`Event_Maps/J_ll/E1_built_sets.csv`), g = +0.0019 (ll 0.65), +0.0018 (0.70), +0.0010 (0.80)
    and −0.083 (J 2, ll 1).
    * At the three positive sets the smallest term is the fore leg's force at stance phase 0.02, the edge of the
      force window. That term stays small however far the set is from the event.
    * At J 2 the negative term is the fore leg's extension rate at liftoff: the leg is still shortening when it
      lifts off.

  So g has the right sign but a flat floor on the pushing side. The curve tracer of 11a.2, which needs a gradient,
  should use the fore leg's liftoff rate (the term that crosses zero) instead of the minimum.
* *The junction tracker cannot reach the event (2026-12-08).* Following the junction itself (the Floquet method):
  * at ll 0.70, the junction pushes up to J 1.01 and is lost from 1.0125 on;
  * at ll 0.80, it pushes up to J 1.04 and is lost at 1.0425 (`Event_Maps/J_ll/E1_junction_path_*.csv`).

  The junction does not leave BIP. It moves toward BIP's push boundary, where a leg's liftoff or touchdown becomes
  tangential and BIP turns back in energy. The Floquet analysis rejects about 12 columns around that boundary: at
  J 1.04, ll 0.80, columns 19–31, with the boundary at 21–23 and the junction at 33–34. A crossing inside rejected
  columns is not reported, so the Floquet route to E1 stops just short of the event.
* *E1 from BG2 at a fixed small speed.* BG2's orbit at mean speed 0.01 solves cleanly through the event (residual
  2.5e-13). At ll 0.80, g = +4.6e-4 at J 1.04 and −1.3e-3 at J 1.05, where the hind leg's compression rate at
  touchdown turns negative. Away from the event this orbit's g is within 1e-4 of the junction's (J 1.0, ll 0.80:
  9.0e-4 against 1.0e-3; the reference set: 1.76e-3 against 1.84e-3). Near the event g falls about 0.18 per unit J,
  so measuring at speed 0.01 instead of 0 moves the event by about 2e-4 in J, below the bisection tolerance.
  *Corrected in 11a.2:* this estimate is wrong. Measured directly, the crossing moves to larger J as the speed falls,
  and at speed 0.01 it lies about 0.03 in J below its speed-0 value (11a.2 below).

  So E1 is now evaluated on BG2 at speed 0.01 (`TrackFixedSpeed_Quadruped_v2`), and the junction tracker is kept as a
  cross-check where it works. First estimates:
  * E1 at J 1.04–1.05 for ll 0.80;
  * E1 at about J 1.01–1.03 for ll 0.70, later than the screening solver's 0.946–0.994.
* *Results (2026-12-08)* (`Event_Maps/J_ll/E1_events.csv`; checks and diagnostics in
  `Audit/Parameter_Selection/code/e1_diagnostics`).
  * Fix round 2 (Codex) moved E1 to BG2 at speed 0.01 and kept the junction code as
    `E1JunctionState`/`E1JunctionEvaluate`. `CheckE1` passes all eight checks.
  * At the four built sets the two methods agree: g at speed 0.01 against g at the junction is +0.00183 against
    +0.00193 (ll 0.65), +0.00176 against +0.00184 (0.70), +0.00090 against +0.00100 (0.80), and −0.08266 against
    −0.08264 (J 2).

  | Path | E1 at J (bracket ≤ 1e-3) | Term that crosses zero |
  |---|---|---|
  | ll 0.65, J rising from 0.85 | 1.0072 (1.006875–1.0075) | hind leg's compression rate at touchdown |
  | ll 0.70, J rising from 0.85 | 1.0166 (1.01625–1.016875) | hind leg's compression rate at touchdown |
  | ll 0.80, J rising from 1.0 | 1.0466 (1.04625–1.046875) | hind leg's compression rate at touchdown |
  | ll 1, J falling from 2 | no sign change: the speed-0.01 orbit stops at J 1.5925, with g = −0.017 | — |
  | ll 1, J rising from 1.0 (scratch run, reached from (1.0, 0.80) via ll) | no sign change: g = +5.4e-4 at J 1.235, and from J 1.2375 the orbit no longer solves | — |

  * The E1 curve is nearly straight from ll 0.65 to 0.80 and lies 0.06–0.07 in J above the screening solver's values.
    *Resolved in 11a.3:* these speed-0.01 orbits lie on side pieces of BG2; on the tree's own BG2, E1 falls inside the
    screening solver's brackets.
  * From each of the three E1 points, BG2 continues as the main branch, up to speed 4.3–5.3 within 400 columns.
    But 68–83 of those columns pull. Near E1, BG2 still starts from BIP with every leg pushing, but has a pulling
    stretch at higher speed.
  * *ll 1 is different.*
    * At J 1.1, 1.2, 1.22 and 1.23, BG2 starts from BIP pushing and reaches speed 19.6 with no pulling column at
      all. This is the expected structure for BG2; whether the rest of the tree holds there (FG3, HG1 at B) is not
      checked.
    * At J 1.0, BG2 pulls in 369 of its first 400 columns.
    * Between J 1.2375 and 1.59 there is no BG2 orbit at speed 0.01.
    * Coming down from J 2, the low-speed piece of BG2 becomes a small closed bubble between two points of BIP, with
      speeds within ±0.0175 at J 1.5925 and every leg pulling. Orbits at fixed speeds 0.03 and 0.1 disappear at J 1.60
      and 1.68. So at ll 1, BG2's low-speed end changes twice:
      * near J 1.24, where the speed-0.01 orbit stops with g still positive;
      * between J 1.6 and 2, where the low-speed piece separates from the high-speed branch.

      Neither change is E1. They need their own test functions: where the low-speed piece is lost, and where it
      reconnects.
* *Review.* Approved after two fix rounds (Codex session `01a253fc-264e-7aa0-b8fc-8db860e31de5`).
  * `RuleBoundaryRefinement_Quadruped_v2` gives exactly the same result as before.
  * The new code: `ContactMargins_Quadruped_v2`; `3_Numerical_Search/3_Event_Maps` (`TrackCrossing`, `TrackFixedSpeed`,
    `BracketEvent`); and `2_Asymmetrical_Gaits/Event_Maps` (settings, start states, evaluations, `RunE1`, `CheckE1`).
* *Next (planned on 2026-12-08, done as 11a.2).* Trace the E1 curve from its three points, up in ll and down to
  ll 0.6, with a bracketing corrector along the normal.

**11a.2 The E1 curve in the (J, ll) plane (2026-12-08).** Map: `Event_Maps/J_ll/E1_map.png`.
* *Tracer.* `3_Numerical_Search/3_Event_Maps/TraceEventCurve_Quadruped_v2`:
  * predictor along the tangent (the secant of the last two points);
  * corrector along the normal: probes 0.005 apart until g changes sign, then bisection to 1e-3. Only the sign of g
    is used, so the non-smooth floor of g does no harm;
  * each evaluation is warm-started from the nearest solved point;
  * the step is halved on any failure. The tracer stops at the plane bounds (J 0.8–2.1, ll 0.6–1.0), or 'lost' below
    the minimum step.
* *Two findings changed the method.*
  * *The speed-0.01 proxy is biased.* At ll 0.70 the crossing lies at J 1.0168, 1.0280, 1.0353, 1.0400, 1.0431 and
    1.0452 for BG2 speeds 0.01, 0.005, 0.0025, 0.00125, 0.000625 and 0.0003125. Below 0.005, each halving of the speed
    shrinks the shift by about 1.5: J = J0 − c·v^p with p ≈ 0.6, the kind of law a grazing contact gives. At speed 0.01
    the crossing is 0.032 in J below J0 ≈ 1.049, not 2e-4 as estimated in 11a.1. At ll 0.80 it is the same (1.0468 at
    0.01, 1.0752 at 0.0003125, J0 ≈ 1.08).
  * *At speed 0.01 BG2 has more than one orbit.* The first upward trace at speed 0.01 mixed orbits past ll 0.77.
    * At (J 1.034, ll 0.80) three speed-0.01 orbits lie close together, with g of both signs. Which one a continuation
      reaches depends on its route; small carry steps do not change it.
    * Two of them stay apart down to speed 0.000625 (|ΔZ| 0.062, energies 0.81491 and 0.81554), so they end on two
      different points of BIP near its push boundary: two BG2-type branches.
    * Near the E1 crossing they merge: from speed 0.005 down, both give the same crossing within 1e-4 in J and the same
      energy within 4e-6.

  So the curve is traced at speed 0.000625. The seed is the 11a.1 orbit at ll 0.70, its speed lowered in four steps
  with a bracket at each. Every fifth point is extrapolated to speed 0 by fitting offset = a + c·v^p over speeds
  0.005 … 0.0003125.
* *Results* (`Event_Maps/J_ll/E1_curve_*.csv`; table in `Event_Maps/README.md`).
  * The curve runs from (J 1.0246, ll 0.60) through (1.0428, 0.70) and (1.0727, 0.80) to (1.1671, 0.983). It is
    smooth, with dJ/dll rising from 0.23 to 0.65, at 5 evaluations per point.
  * Independent check: the 11a.1 paths at ll 0.65 and 0.80, lowered to the same speed, meet the curve within 1.4e-4
    and 1.2e-4 in J.
  * Extrapolated to speed 0: J 1.0292 (ll 0.60), 1.0488 (0.70), 1.0885 (0.82), 1.1571 (0.96). The fits give p = 0.54–0.65
    with residuals below 1e-4. The speed-0 event is 0.005–0.007 in J above the traced curve and 0.03 above the
    speed-0.01 values of 11a.1.
  * *At ll 1 the curve is not single-valued.*
    * The tracer's edge point (J 1.1746) mixes two orbits: its bisection values are not monotone.
    * A speed chain from the curve gives the crossing at 1.1752, 1.1792 and 1.1821 for speeds 0.00125, 0.000625 and
      0.0003125, so speed 0 is at about 1.19.
    * The orbit the curve follows pulls at speed 0.01 from J 1.05 to 1.24. The 11a.1 orbit at ll 1, reached from
      (1.0, 0.80) at speed 0.01, still pushes up to J 1.235 and reaches speed 19.6 without pulling.

    These are the two BG2-type branches again. Near ll 1, E1 has to be defined per branch.
  * What this means for the parameter choice: for every ll from 0.60 to 1.0, BG2 leaves BIP pushing for J below
    about 1.03–1.19 (speed 0). The three built sets with J ≤ 1 lie inside that region, 0.08–0.20 in J from the
    curve; (2, 1) lies far outside it.
    *Corrected in 11a.3:* this curve belongs to BG2's low-speed side pieces, not to the tree's BG2. The tree's BG2
    stops reaching BIP pushing 0.05–0.09 in J further left for ll below 0.92 (J 0.943–1.119) and 0.05 further right at
    ll 1 (1.237). The built sets with J ≤ 1 lie 0.10, 0.12 and 0.021 inside it.
* *Review.* Approved after three fix rounds (Codex session `01a254ca-f677-73c2-b602-a3924e7c81f4`):
  * round 1: the speeds of the check chained, and the power-law fit (`FitSpeedPower`);
  * round 2: the low-speed trace and seed, the independent path check, energy and orbit jump in the tracer's history;
  * round 3: the map's labels.

  `CheckE1` passes all eleven checks, including the tracer on a known curve (to the edge, and lost where evaluations
  fail) and the power-law fit. Diagnostics: `Audit/Parameter_Selection/code/e1_diagnostics` (`e1vshift*`, `e1sheet*`,
  `e1ll1v`).
* *Next (done as 11a.3).*
  * E1 per branch: locate the two BG2-type branch points on BIP near its push boundary without Floquet analysis. A
    candidate is to follow each low-speed BG2 orbit down in speed and read its limit on BIP. Then trace E1 for each.
  * E1b: where BG2's low-speed piece is lost.
  * Then E2–E6 as designed.

**11a.3 E1 on the tree's BG2 (2026-12-08).** Map: `Event_Maps/J_ll/E1_map.png`; method and table in
`Event_Maps/README.md`.
* *Why.* Continued at fixed parameters (`e1branch`), the low-speed orbits of 11a.2 lie on side pieces of BG2 near BIP's
  push boundary. At ll 0.80 the 11a.1 orbit is on a small bubble between two BIP points, and the orbit carried from
  ll 0.70 is on a winding family that mostly pulls. The tree's own BG2, followed down from speed 0.4 (`e1main`,
  `e1main2`), meets BIP at the built tree's junction: energy 0.815520 against the tree's 0.815522 at (1.0, 0.80).
* *Method.*
  * Anchor: the tree's BG2 orbit at mean speed 0.4, the first column at that speed walking from the junction
    (`E1MainStartState`).
  * Carry: at fixed speed, in a straight line to the new (J, ll), in steps of 0.01 that halve on failure and double
    after two successes (`E1MainCarry`).
  * Descent: BG2 continued at fixed parameters toward speed 0 (`3_Numerical_Search/3_Event_Maps/DescendToRest_Quadruped_v2`,
    radius 0.02, at most 400 columns). It either joins BIP or turns back above speed 0.
  * g (`E1MainEvaluate`): if BG2 joins BIP, the smallest push margin along the descent, junction included; if it
    turns back, minus the fold speed.
  * Paths at ll 0.70, 0.80 and 1.0 (march and bisection), then the curve traced up and down from the ll 0.80 bracket
    with the tracer of 11a.2 (step 0.03, at most 0.04). An evaluation takes 70–150 s; each trace about 75 min.
* *Results* (`Event_Maps/J_ll/E1_main_*`).
  * The curve runs from (J 0.9431, ll 0.60) through (0.969, 0.70), (1.0209, 0.80) and (1.1192, 0.911) to
    (1.2366, 1.0). It is smooth, with dJ/dll rising from 0.2 to 1.5. The three path brackets lie on it within 0.001
    in J.
  * Up to ll 0.91, just past E1 a leg starts to pull on the way down, at speed 0.05–0.08, while the junction itself
    still pushes (margin +6e-4 to +1.3e-3). From ll 0.94 up, the branch turns back before it reaches BIP, still
    pushing. At ll 1 its fold speed grows about like the square root of the distance past E1 (0.010, 0.017 and 0.030
    at 0.0003, 0.0009 and 0.0034 in J), so the fold appears at BIP itself.
  * *It agrees with the screening solver of §1.7k*, which carried the tree's BG2 along four paths. All four of its
    brackets contain the new values:
    * J 0.946–0.994 at ll 0.70: E1 is at 0.969;
    * J 0.946–0.994 on the line from (0.85, 0.65): E1 is at 0.964, ll 0.684;
    * J 1.02–1.03, with a push boundary at speed 0.09, on the line from (1.0, 0.80) to (2, 1): E1 is at 1.024,
      ll 0.805;
    * J 1.20–1.25 at ll 1: E1 is at 1.237.

    The values of 11a.1 and 11a.2 (1.017 and 1.049 at ll 0.70) lay outside these brackets because they were
    measured on side pieces.
  * E1b of 11a.2 is the turn-back part of E1. At ll 1 the speed-0.01 orbit of 11a.1 is lost from J 1.2375 on. There
    the tree's BG2 turns back at speed 0.017, above 0.01.
  * The two J 0.85 sets lie 0.10 (ll 0.65) and 0.12 (ll 0.70) in J inside E1, and (1.0, 0.80) only 0.021. (2, 1) lies
    0.76 outside, in line with §1.7m, where its BG2 leaves BIP on its pulling arc.
* *What this means for the parameter choice.* C2's first link, BG2 leaving bounding in place with every leg
  pushing, holds left of this curve: J below 0.94 at ll 0.60, rising to 1.24 at ll 1. Of the built sets, the
  reference set (0.85, 0.70) has the widest margin. The dog's leg length (1.0, 0.80) is close to the edge. E2–E6
  bound C2's other links.
* *Review.* Approved after three fix rounds (Codex session `01a255e6-3595-7cd3-8aef-4fe90ec093a9`):
  * round 1: the first path to ll 1 could not carry the anchor past ll 0.99 in fixed steps. The carry now adapts its
    step, goes through waypoints, and runs inside each evaluation (check 15);
  * round 2: at ll 1, J ≥ 1.195, the descent's second seed at 1.04 times the anchor's speed did not solve in one
    step. The descent now tries several speed ratios, and failure messages reach the path tables (check 16);
  * round 3: the map's labels.

  `CheckE1` passes all sixteen checks. Left as is: the labels of the two J 0.85 sets touch the map's left axis line.
  Diagnostics: `Audit/Parameter_Selection/code/e1_diagnostics` (`e1branch`, `e1main`, `e1main2`, `e1speed`,
  `e1fold`, `e1fail`, `e1seed`).
* *Next.*
  * E2 (FG3 branches from BG2) and E3 (the slow gallop pushes), as designed, on branches anchored in the built trees
    the same way.
  * Open: where the tree's BG2 goes past E1 (past the fold above ll 0.94, through the pulling stretch below 0.91).

**11a.4 E2: FG3 on the tree's BG2 (2026-12-09/11).** Map: `Event_Maps/J_ll/Event_map.png` (E1 and E2); method,
tables and files in `Event_Maps/README.md`.
* *Test function.*
  * Anchor: BG2's fore-leg +1 crossing at (2, 1), the tree's BG2 → FG2_H edge (`E2StartState`).
  * Carry: in a straight line to the new (J, ll), in steps of 0.05 that halve on failure, down to 0.00625 (`E2Carry`).
  * Follow: the daughter 'sB+ sF-' at fixed parameters (`3_Numerical_Search/3_Event_Maps/FollowDaughter_Quadruped_v2`,
    radius 0.05, at most 1500 columns).
  * g = +1 if the daughter passes speed 9 (FG3), −1 if its fore split returns to zero (it returns to a bound). Only
    the sign is used. An evaluation takes 4–70 min.
* *Results* (`Event_Maps/J_ll/E2_*`).
  * Paths toward lower J: E2 lies at J 1.906–1.908 at ll 1, 1.845–1.847 at ll 0.98, 1.853–1.855 at ll 0.9 and
    2.397–2.398 at ll 0.70. At ll 0.80 it lies above J 2.0 (FG3 at 2.0 and 1.9875; from 2.025 up the evaluations
    stop falsely, below); at ll 0.60 past the map's edge (FG3 at 2.5). The brackets at ll 1 and 0.9 lie inside the
    screening brackets of §1.7.
  * The curve, traced from the ll 1 and 0.9 brackets: up from ll 1 it rises to the map's edge at (2.5, 1.174), about
    3.4 in J per unit of ll. Down from ll 0.9 it moves to higher J as ll falls, to (1.926, 0.843). That trace was
    stopped after seven points: the bracket ends move by up to 0.0025 from point to point, which holds the tracer's
    step at 0.01–0.015, at about 3 h a point. The straight paths at ll 0.80, 0.70 and 0.60 replace it (fix round 3).
  * Two mechanisms. The daughter's fate is decided twice: near the crossing speed (about 3) it climbs or turns down;
    if it turns down, near speed 0.5 it climbs after all or returns. From ll 0.96 up, E2 is the first decision: on
    the FG3 side the daughter dips only to 2.74–2.90, on the other it rises to 2.88–3.26 and then returns at about
    0.3. At ll 0.90–0.957 it is the second: on the FG3 side the daughter falls to 0.50 and climbs; on the other it
    returns at 0.34–0.39. At ll 0.70 it is the second again (falls to 0.44 and climbs | returns at 0.39).
  * The corner. The two boundaries cross near (1.806, 0.96). The tracer cannot pass it from either side; both lost
    ends are on the map. The path at ll 0.98 (J 1.846) shows that the first boundary runs on down to the corner.
  * Points. (0.80, 0.65) and (0.80, 0.70) give FG3. At (0.80, 0.80) the carry from (1.0, 0.80) fails at J 0.8375 (no
    +1 crossing matches the carried one; open).
  * False stops. The continuation's revisit check ('closed solution component detected') stops the daughter at every
    point tried at ll 0.80 from J 2.025 up (2.025, 2.05, 2.10 and 2.20, about 135 columns in, at speed 2.45–2.55)
    and at one point of the first upward trace. Diagnostic continuations (`e2closed`) found no closed loop. The
    check stops at once on a match with the first column (`revisit_persistence` is fixed at 2 in
    `NumericalContinuation1D_Quadruped_v2`), and `FollowDaughter_Quadruped_v2` cannot turn it off. So between ll
    0.843 and 0.70, E2 is known only to lie above J 2.0 at ll 0.80.
* *What this means for the parameter choice.* E2 lies at J 1.80 or more wherever it is known: its lowest point is
  the corner (1.806, 0.96), and it rises on both sides (to 1.93 at ll 0.843, above 2.0 at 0.80, 2.397 at 0.70 and
  past 2.5 at 0.60; to 2.5 at ll 1.17). The three new sets lie far on the FG3 side, at J 0.85 and 1.0. (2, 1) lies
  0.093 in J past E2, which is why its BG2 → FG2_H daughter returns (§1.7m). Every set left of E1 (J at most 1.24
  for ll up to 1) is also well left of E2, so E2 does not narrow the choice; E1 does. E2 matters only if J is
  raised toward 1.8.
* *Review.* Three fix rounds:
  * build and round 1 (Codex session `01a25aa4-9f48-79c1-b623-206b22f3dfb4`): the daughter's column limit raised from
    900 to 1500, because the daughters that fall to 0.5 need about 850 columns;
  * round 2 (Codex `01a25edd-04ce-7f62-b2ae-fc63211b532e`): the tracer's step stayed at its minimum, because the
    bisection tolerance exceeds a tenth of it (`GrowWithBracket`, off by default so E1 is unchanged); a second seed
    at ll 0.9 for the part past the corner; each bracket end's lowest and highest speed in the tables; one map line
    per trace;
  * round 3 (Codex `01a2627e-71b2-79c2-bb56-a262a108bdd2`): four straight paths at ll 0.98, 0.80, 0.70 and 0.60 in
    place of the slow trace; the map draws a stopped trace from its progress file.

  `CheckE2` passes all nine checks on the final code; check 9 asserts that the tracer's default is unchanged.
  Left as is: on the map the legend covers the band ll 0.62–0.93 right of J 1.3; the labels of (0.85, 0.70) and
  (2, 1) overlap the axis and the E2 line; and the E2 legend says 'inside' for the returning side, which is to the
  right.
  Diagnostics: `Audit/Parameter_Selection/code/e2_diagnostics` (`e2proto`, `e2closed`, `e2path`).
  Noted in passing (not E2): at (2, 1), three crossing records of `C0_BIPE0` columns 309–310 share the ray files
  `HE2_10_20_2.mat` and `GIPE2_10_20_2.mat`, and one has different multipliers (0.999038 / 1.00352). C2 and E2 do not
  use them.
* *Next.*
  * E3 (the slow gallop pushes).
  * Open for E2: the false revisit stop. Recommended: a run option of `NumericalContinuation1D_Quadruped_v2` that
    turns the revisit stop off, set by `FollowDaughter_Quadruped_v2` (a daughter follow has its own ends: speed 9,
    the split's return, the column limit); then `RunE2('ll0p80')`. Also open: the carry failure at (0.80, 0.80).

**Phase 11 — later**: how the two trees turn into each other (continue the
critical orbits along ll and J; locate the FG2/FG3, HG1 and BG2 reconnections
of §1.7a to three digits); the period-doubled PIP (J > 1, Phase 8) and whether
it meets BIP; lb 0.4, 0.6 as in the paper; symmetrical gaits.

## 5. Validation

| ID | Phase | Check | Pass |
|---|---|---|---|
| V0.1a | 0.1 | `ContactAdmissibility` reproduces `Admissibility_Audit/summary.csv` and `retraction_summary.csv` | equal counts; `C2_BG2` col 1 −8.9e-4; B2 pulling 220–761; FN2 510–1273, FG2 23–147 |
| V0.1b | 0.1 | the same continuation (seed pair on `C2_BG2` near dx 0.3, run towards low speed) from the GUI and stand-alone | with defaults both stop at the push boundary with the same column; with the search preset both pass it and flag the same columns |
| V0.2 | 0.2 | labels: PIP `PKIP1`; spread halves `PKIPG1`, `PKIPE1`; every C1, C2 label unchanged | 0 changes outside C0 |
| V0.3 | 0.3 | `MirrorOrbit` of every C1 and C2 column solves the model; the negative-speed columns of `B2_10_20_2_G` are mirrors of its positive-speed part (nearest-column distance today: median 0.0056) | residual ≤ 1e-8; mirrored columns lie on the positive-speed branch after correction |
| V0.4 | 0.4 | switching at PK 4.434 with the symmetry split | the six C1 daughters, no fewer rays than 2026-11-29 |
| V0.5 | 0.5 | tree CSV of C1 equals `bifurcation_links.csv` | 7 of 7 edges |
| V1 | 1 | crossings on C0 | +1 at y 1.1171 ± 1e-4 (PK1); every crossing listed with multiplicity and kernel symmetry |
| V2 | 2 | ray from y 1.117 | lands on `C1_PK1` (≤ 1e-4); multiplier below / at / above |
| V3 | 3 | rays from y 1.224 | the crossing exists in our run; whether a ray lands on `C2_HG2_H` (≤ 1e-3) and whether in-place rays reproduce the pushing part of `PIP_10_20_2_Spread` |
| V5 | 5 | extended BG2 | a chain of certified crossings from BG2 to PIP, or a documented end; September BP1/BP2 confirmed or refuted |
| V6 | 6 | each §1.4 candidate | confirmed (crossing on the parent, ray on the stored daughter ≤ 1e-3) or refuted; BG 12.94 ray on `C2_HG2_H` |
| V7 | 7 | boundary orbits | min leg force 0 ± 1e-8, or touchdown rate 0 ± 1e-8, located |
| V9 | 9 | every edge of the tree | certified, or marked evident / candidate with the reason; rules broken listed |
| V10.1 | 10.1 | `BranchDaughters` at (10, 20, 2) | C1 BG: HG at dx 4.506, FG at 5.646, HG2_H at 12.936; BG2: HG2_L at 2.241, FG2 at 2.980; each dx within 1e-3 of `bifurcation_tree_edges.csv`, every ray on the stored branch (≤ 1e-3) |
| V10.2 | 10.2 | C1 at each set | the 7 edges A–G of §1.1 with the same parents and daughters; mean speeds within 0.02 of §1.7g; BG: HG before FG, BE: FE before HE; every column pushes and retracts |
| V10.3 | 10.2 | C0 at each set | +1 of PIP at apex height 0.690 (ll 0.70: 0.748) ± 0.001 whose ray is PK1; BIP's end with the largest duty factor (≥ 0.9) has T within 0.002 of 2π/√(4 kl lb²/J) |
| V10.4 | 10.3 | C2's branches (ll 0.65 / 0.70) | a ray from BIP at E 0.6614 / 0.7130 ± 0.001, T 1.8646 / 1.8690 ± 0.002 lies on BG2; no leg pulls and none moves backwards in C2; columns without retraction only on BG2 below mean speed 0.11 / 0.13 and, at ll 0.70, on HG2 below 0.95; at ll 0.70 `C2_GG2_H` retracts in every column and reaches 14.174 ± 0.02 (10.7) |
| V10.5 | 10.3 | C2's junctions (the same), each certified and within 0.02 | BG2 → HG2 3.359 / 3.405, before BG2 → FG3 3.968 / 4.062; HG2 → C1's BG 8.649 / 7.007; HG2 → GG2 4.287 / 4.387; GG2 → FG2 3.708 / 3.595; BG2 → fast loop 13.107 / 14.056; fast loop → FG3 13.220 / 14.186; at ll 0.70 FG2 → GG2_H 6.027 (10.7) |
| V10.6 | 10.4 | every edge of each new tree | a status and evidence; the certified links join all stored branches; no junction listed twice; counts and labels of the node table as recomputed; the PNGs checked by eye |
| V10.7 | 10.5, 10.7 | the separate branches | no leg pulls, none moves backwards; one stretch that retracts, at mean speed 1.268–2.002 / 1.335–2.196 (`C2_FG2_S`), 0.815–3.244 (`C2_HG1_S`, ll 0.65) and 4.436–7.603 (`C2_GE2`, ll 0.70, every column), each ± 0.02; `C2_FG2_S` ends above 4.5 on both sides, `C2_HG1_S` and `C2_GE2` close on themselves; no certified link joins them to the tree |

Expected values of the third set (10, 20, 1.0, ll 0.80), same tolerances: V10.2 A 4.652, B 4.293, C 6.061, D 5.319,
E 5.042, F 5.592, G 5.993. V10.3 apex height 0.867. V10.4 BIP → BG2 at E 0.8154, T 1.9888; no retraction only on BG2 below 0.14, HG2_L
below 0.96, HG2_H below 0.87, and at both ends of FG2 outside 1.417–14.78; HG2_L and HG2_H end at 0.71 and 0.790. V10.5 BG2 → HG2_L 2.916, before FG3
3.794; C1's BG → HG2_H 7.242; HG2_H → GG2 4.235; GG2 → FG2 3.126; BG2 → fast loop 15.91; fast loop → FG3 16.077. V10.6 two connected
parts, each with a gait in place (one at the other sets). V10.7 does not apply: no slow branch is separate.

Expected values of the fourth set (10, 20, 2, 1), `10_20_2` (10.8), same tolerances: V10.2 A 4.418, B 4.494, C 6.035,
D 5.633, E 4.821, F 5.899, G 6.123. V10.3 apex height 1.117; BIP may pull, in one stretch at one end of the branch, and
the check of its standing end does not apply (largest hind-leg duty factor 0.757). V10.4 BIP → BG2 at E 1.0245,
T 2.3401; BG2 pulls only in one stretch from its first column, up to speed 1.362; no retraction only on BG2 below 0.103
and on FG2 below 1.25. V10.5 BG2 → HG2_L 2.226, before FG2 2.965; C1's BG → HG2_H 12.922; HG2_H → GG2 3.713; GG2 →
FG2 2.835; HG2_L and FG2 end on BG2 at 0.33 and 0.35 (within 0.02 of a column of BG2). V10.6 one connected part.
V10.7 does not apply.

Results (2026-12-02): V0.1a, V0.1b, V0.2, V0.4 pass; V0.3 see D4; V0.5 pass
(7 of 7). V1, V2, V3 pass. V5: the chain BG2 (extended) → pronking → delayed
PIP is certified with legs pulling, and the September BP1 and BP2 are
confirmed (§7); the physical route from PIP to BG2 is the one through the
spread point. V6: BG 12.94 → HG2_H, HG2_L and FG2 at their high-speed ends,
GG2 on FG2 and on HG2_H pass; the low-speed ends of HG2_L and FG2 at BG2
(dx 0.33, 0.35) stay candidates (the +1 at the start of HG2_L gives GG0, the
+1 at BG2 0.350 a new BG1 branch); FG3 → FN2 is one family, not a
bifurcation. V7: pass for the retraction and zero-speed boundaries; the push
boundary of BG2 is located to 3e-4 in dx only. V9: every edge has a status,
evidence and the rules broken.

Results of Phase 10 (2026-12-03 and 04): V10.1 to V10.7 pass; V10.2 to V10.7 at the two J 0.85 sets (again on 2026-12-04 with
the final code), V10.2 to V10.6 at the third set. Its expected values also come from the screening solver, before the build.
Two expected values were set too narrowly at first and were corrected, with the
reason in the log: BIP's column in V10.3, and BG2's retraction limit at ll 0.70
in V10.4 (it was the value of ll 0.65). The expected junctions come from the screening
solver (§1.7g), so they are independent of the continuation; the two on the fast
loop are the exception: 13.107 / 14.056 come from test runs with this code, and
13.220 / 14.186 from both. The values of 10.7 (6.027, 14.174, 4.436–7.603) come from scratch runs with this code
(§1.7l); on 2026-12-05 V10.2 to V10.7 passed again at all three sets, the other two unchanged.
On 2026-12-07 (10.8) V10.2 to V10.6 pass at `10_20_2`, and the other three sets print the same lines as on 2026-12-06
(`Audit/Parameter_Selection/checks_2026-12-07.txt`). The expected values of `10_20_2` come from the older J 2 edge table
(junctions A–G and the links of C2) and from the traces of §1.7m, not from the screening solver.

## 6. Execution

Long runs through a background job runner (`matlab -batch`, as before, in a
`_scratch_*` folder removed afterwards); Floquet results and rays go to the
`_Floquet` and `_Rays` subfolders of each data folder (`ResultFolder`). Each
phase ends with its validation rows and a line in §7.

## 7. Progress log

* 2026-12-01 — Status read (§1). `C0/C0_PKIP1_10_20_2.mat` created from
  `PIP_10_20_2.mat`: 228 columns, all already at their canonical apex (largest
  change 0), `Gait_Identification` labels it `PK1` (F3); the original stays
  where the September READMEs link to it. `Audit/Admissibility_Audit` written
  (leg force and swing-foot clearance of every column of C0, C1, C2 and the
  September files).
* 2026-12-01 — Revision 2: decisions U1–U3. Retraction audit added
  (`retraction_scan.csv`, `retraction_summary.csv`): FN2 columns 510–1273,
  FG2 23–147 and HG2_H 1–17 land without retraction; C0 and C1 retract
  wherever they move. September study downgraded to hypotheses; Phases 1b and
  5 re-derive C0 → C2.
* 2026-12-01 — Revision 3: D3 (grey in the tree), D5 as recommended, D4
  tested (§3); D1, D2 recommendations used. Phase 0 started.
* 2026-12-01 — **Phase 0 built** (stand-alone checks run in background MATLAB
  jobs; the GUI parts are written but not yet clicked through):
  * 0.1 `ContactAdmissibility` (push, forward, retract, mean speed, energy,
    touchdown rates) and `ContinuationAdmissibilitySettings` (defaults,
    preset `search`). `NumericalContinuation1D_Quadruped_v2`: settings
    `AllowTension`, `AllowNegativeSpeed`, `RequireRetraction`,
    `AdmissibilityPreset`; the run stops at the first column that breaks a
    forbidden rule; `info.admissibility` holds every column's verdicts;
    `PromptVelocityZeroCrossing` now off by default. `ParameterVarying2D`
    takes run options; 2D scans pass them through `ContinuationRunOptions`;
    `BranchSwitching` flags each ray. GUI: "Contact rules" (preset and three
    check boxes) in every Seed Solving panel of the Continuation tab, one
    setting for 1D, Para, 2D and the Floquet tab's rays; the Solve tab shows
    the verdicts of a solved orbit. V0.1a pass (counts equal the audit:
    BG2 1 pulling, FG2 125 and FN2 764 without retraction, HG2_H none below
    speed 0.05). V0.1b pass stand-alone: from `C2_BG2` columns 4 → 3 the
    physical run stops after 6 columns at the push boundary (last min leg
    force −6.1e-5); the search preset passes it (82 columns, 77 pulling, max
    iterations reached).
  * 0.2 `IP` in `Gait_Identification`, `BranchNameParts`,
    `RegulateBranchFolder` (C0 first). V0.2 pass: every C1 and C2 label count
    unchanged (`name_map.csv`); `C0_PKIP1` → PKIP1 (228); spread PIP →
    PKIPE1 315, PKIPG1 315, PKIP1 18.
  * 0.3 `MirrorOrbit`; `RegulateBranchFolder` stores a backward column as its
    forward mirror (`ForwardOnly`); `BranchSwitching` keeps one ray of each
    mirror pair at a critical orbit that is its own mirror. V0.3: see D4.
  * 0.4 Symmetry split in `BranchSwitching` (eigenspaces of the hind-pair and
    fore-pair swaps, and of the mirror where they agree). V0.4 pass: at PK
    4.434 13 rays, as on 2026-11-29; components sB+sF+, sB+sF−, sB−sF+.
  * 0.5 `2_Asymmetrical_Gaits/bifurcation_tree_edges.csv`, `_nodes.csv`
    (C1 edges from `bifurcation_links.csv`, C0 → C1 evident, §1.4 candidates,
    September hypotheses) and `BifurcationTreePlot` (not yet drawn).
  * `FloquetAnalysis_Quadruped_v2` uses the apex height as coordinate when
    dx stays 0.
* 2026-12-01 — **Phase 1a: Floquet along `C0_PKIP1`** (178 s; 209 of 228
  columns; columns 1–19 at y ≈ 1, zero flight, rejected). +1 crossings: the
  forward mode (mode 1) at y 1.0618, **1.1171** (PK1, V1 pass), 1.5552,
  1.6959, 2.5426, 2.7423; a triple (modes 5–7) at **1.2251** and back at
  1.2456 (the spread point), again at 1.8982 and back at 1.9865. −1
  crossings: triples at 1.0564/1.0591, 1.5047, 1.5550, 2.4052, 2.5414;
  single ones at 1.0623/1.0642, 1.5570/1.5658, 2.5476/2.5557.
* 2026-12-01 — **Every +1 crossing of C0 refined** (`C0/_Floquet/..._critical.mat`):
  forward mode at y 1.061685 (T 1.332971), 1.117114 (1.564526), 1.555165
  (2.651273, with two −1 at the same orbit), 1.695951 (2.898436), 2.542126
  (4.037531, with two −1), 2.742575 (4.257160); four unit multipliers (tangent
  + 3) at 1.223958 (1.908623), 1.246740 (1.971701), 1.897629 (3.213620),
  1.986960 (3.342094).
* 2026-12-01 — **Phase 2: C0 → C1 certified.** At y 1.117114 the critical
  space is one direction, the forward speed (mirror-antisymmetric); its two
  rays are mirror images, one kept. Continued 60 steps it lies on `C1_PK1`
  (distance 1.45e-5 at column 1). V2 pass.
* 2026-12-01 — **Phase 3: the spread point.** The September value is
  reproduced (y 1.223958, T 1.908623, 4 unit multipliers). Critical space of
  dimension 3, one direction in each symmetry component (sB+ sF+ M+: the
  spread pronking; sB+ sF−; sB− sF+). 10 rays after 16 mirror images were
  dropped, all in place to start with: the spread PIP (`C0/_Rays/PKIP1_*`, on
  `PIP_10_20_2_Spread` at 1.1e-6), asymmetrical pace and trot in place
  (`APCIPE1`, `APCIPG1`, `ATRIPG1`) and half-bounds with spread hind legs
  (`HN1`, `HG1`, `HE1`) that slowly leave zero speed. One HG ray lands on
  `C2_HG2_H` column 1 (6.9e-4): HG2_H, and with it C2, starts at the spread
  point of PIP. V3 pass. Followed 250 steps without the pairing-change stop,
  that HG ray stays on `C2_HG2_H` up to its column 97 (mean speed 0.756;
  median distance 3.8e-5 to the stored branch), and a second HG ray lies on
  HG2_H with the two hind legs relabelled (median 4.0e-5): **C0 → C2_HG2_H is
  certified.** The HN and HE rays stay near zero speed (|v| < 0.015 after
  250 steps) and are not on any stored branch.
* 2026-12-01 — **Phase 5: BG2 search** (`C2/_Continuation/C2_BG2_10_20_2_search_low.mat`,
  search preset). From `C2_BG2` columns 4 → 3, 376 columns: into the pulling
  region (leg force to −2.2), a turn at dx 0.92, back down; within 1e-5–1e-4 of
  the September `B2_10_20_2_G` (polyline distance) from its column 763 to
  about 466, so that part of the September B2 is reproduced. The run stops at
  mean speed 0.098 (dx 0.082): the fore legs land with dalpha +0.004 (no
  retraction), before zero speed is reached. Floquet along it (323 of 376
  columns): +1 at dx 0.9150 (y 1.1647, T 2.1727), 0.8793 (1.2097, 2.1921),
  **0.5934 (y 1.156230, T 2.297824: the September BP2 to within 6e-6)** and
  0.4687 (1.0415, 2.3771); −1 and a complex pair at speed 0.12, just before
  the stop. All of these orbits pull on the ground.
* 2026-12-01 — **Phase 6: Floquet along C2** (`C2/_Floquet`). `C2_BG2`: +1 at
  dx 0.3242, 0.3500, 2.2407, 2.9800, exactly where HG2_L (BG2 columns 6, 86)
  and FG2 (10, 105) leave and rejoin it; a complex pair at 7.43. `C2_FG2`: +1
  at dx 2.8500 (column 354, where GG2 crosses it), −1 at 1.45. `C2_HG2_L`: +1
  at its first columns (dx 0.337). `C2_GG2`: complex pairs only (4.71, 5.37,
  3.02). `C2_FG3`: +1 at dx 3.4619 and 3.6984 (near its lowest speed), −1 at
  7.57, several complex pairs. `C2_HG2_H`: +1 at its zero-speed start (dx
  −0.0002), at dx 0.1186 and 3.7246; −1 at 0.34, 2.88, 3.35, 8.92; complex
  pairs at 1.01, 1.24, 7.39 (its end at dx 12.935 lies on C1's unswitched BG
  orbit 12.936, detected on the C1 side). `C2_FN2`: +1 at dx 6.5975; −1 at
  1.74, 6.44; complex pairs at 16.75, 9.84, 2.63, 1.70, 2.28.
* 2026-12-01 — **Switching batch** (rays in `C1/_Rays`, `C2/_Rays`; checked by
  polyline distance, also with left and right relabelled):
  * C1 BG at dx 12.936091 → a ray on `C2_HG2_H` (its columns 770–741, median
    1.9e-5): **C1_BG2 → C2_HG2_H certified**; HG2_H links PIP's spread point
    to C1's bounding.
  * HG2_H at dx 3.724638 → a ray on `C2_GG2` with left and right relabelled
    (its columns 3–51, 5.2e-6): **HG2_H → GG2 certified** (GG2's start).
  * FG2 at dx 2.850029 → both rays on `C2_GG2` (columns 1092–1044 and
    1094–1112): **FG2 → GG2 certified**.
  * FG3 at dx 3.461929 and 3.698447: the two rays follow one new GG3 branch
    in opposite directions, a gallop bridge on FG3.
  * HG2_H at dx 0.118570: no critical direction (one unit multiplier left
    after the tangent: an energy turning point).
* **A physical route from PIP to BG2 exists:** PIP (spread point, y 1.223958)
  → HG2_H → (dx 3.7246) GG2 → (GG2 column ≈ 1093, dx 2.850) FG2 → (dx 2.980)
  BG2, every link certified and every orbit on the way pushing on the ground
  and landing retracting (FG2's non-retracting columns 23–147 are not on the
  route; HG2_H's near-zero-speed start is below the retraction speed). Up to
  the left/right relabelling of GG2.
* 2026-12-01 — **BG2 switching** (`C2/_Floquet/..._switching.mat`, rays in
  `C2/_Rays`): at dx 2.240705 a ray lies on `C2_HG2_L` (its columns 224–172,
  median 2.1e-5) and at dx 2.980030 on `C2_FG2` (488–440, 4.1e-6); the second
  ray of each is the same branch with left and right relabelled. **BG2 → HG2_L
  and BG2 → FG2 certified** at their high-speed ends. At dx 0.349950 both rays
  follow a new branch (FG0 at the junction, BG1 by dx 0.48) that is on no
  stored branch; at dx 0.324150 switching finds nothing but the parent
  (possibly a turning point of the energy, where a second +1 is expected in
  a conservative system). The low-speed ends of HG2_L and FG2 are not yet
  linked.
* 2026-12-01 — GUI contact rules checked headless (`SLIP_Quadruped_GUI('Visible',
  'off')`): three check boxes and a preset in each of the three subtabs, kept
  in sync; Physical / Bifurcation search / Custom give the expected settings.
* 2026-12-02 — **Phase 4: the other crossings of C0** (search preset; rays
  in `C0/_Rays`, listed in `C0/_Rays/rays_index.csv`; switching records
  appended to `C0/_Floquet/C0_PKIP1_10_20_2_switching.mat`).
  * **Forward-mode crossings** (one critical direction, the forward speed; the
    mirror ray dropped). Each starts a pronking family; they differ in how the
    legs swing in flight (sign sequence of dalpha from liftoff to touchdown):

    | y (T) | Legs in flight | Lands | Ray |
    |---|---|---|---|
    | 1.061685 (1.332971) | − + − + | swinging forward (dalpha ≈ +0.91 v) | stops at mean speed 0.05: rejected (U2) |
    | 1.117114 (1.564526) | − + − | retracting | `C1_PK1` (Phase 2) |
    | 1.555165 (2.651273) | − + − + − + | swinging forward (+0.74 v) | stops at 0.05: rejected |
    | 1.695951 (2.898436) | − + − + − | retracting | new pronking family, pushing, to v 0.37 in 80 steps |
    | 2.542126 (4.037531) | − + − + − + − + | swinging forward (+0.59 v) | stops at 0.05: rejected |
    | 2.742575 (4.257160) | − + − + − + − | retracting | new pronking family, pushing, to v 2.24 in 400 steps |

    The rejected ones land swinging forward from zero speed on (the rate
    grows with the speed), so U2 removes them whole; each coincides with a
    −1 multiplier at the same orbit. Only `C1_PK1` is the paper's pronking;
    the two other retracting pronking families lie on no stored branch
    (nearest: PIP itself) and their own trees are not computed (Phase 10).
  * **Spread crossings** (4 unit multipliers; critical space 3 with the same
    three symmetry components as at 1.223958): y 1.246740 (11 rays, 15 mirror
    rays dropped), 1.897629 (11, 15), 1.986960 (10, 16). Every ray pushes and
    retracts (or stays below speed 0.05).
    * Half-bound in place with spread hind legs (`HN`, sB− sF+): the HN rays
      from 1.2467 lie on the HN rays from 1.2240 (median 9e-6, after a
      relabelling), so one HN family joins the two spread crossings of the
      interval 1.224–1.247. From 1.898 and 1.987 the HN rays stay below speed
      0.016 in 80 steps.
    * Asymmetrical pace and trot in place (`APCIP`, `ATRIP`): one family per
      crossing, met in four relabellings (pace and trot differ by swapping the
      fore legs) with the suspension letter changing along it; the families
      from 1.224 and 1.247 are different (distance 0.11).
    * Spread pronking in place (`PKIP`, sB+ sF+ M+): one per crossing; the one
      from 1.247 is not the September spread family (0.09).
    * Travelling: from 1.8976 one half-bound family (HG and HE rays lie on each
      other): followed 400 steps the HE ray reaches mean speed 1.57 (pushing,
      retracting; on no stored branch), the HG ray turns back through zero
      speed and stops at −0.05 landing without retraction. From 1.9870 an
      FG/FE family leaves backwards (by D4 its mirror is a forward
      half-bound), turns at −0.03 and stops at +0.05 without retraction.
      1.2467 has no travelling ray. Of the four spread crossings only 1.2240
      leads to a stored C2 branch (`C2_HG2_H`).
  * The long-running job process kept an old `BranchFileName` (MATLAB does not
    reload a function edited outside it): 15 in-place rays were saved without
    `IP` and renamed afterwards. Jobs now start with `rehash` and `clear` of
    the edited functions.
* 2026-12-02 — **Phase 5 continued: the September chain re-derived from BG2.**
  At the extended BG2 crossing dx 0.593437 the refinement first failed at
  the bracket ends (columns 245–246); with the bracket widened by one column
  it gives dx 0.593453, y 1.156239, T 2.297814. Switching there (search
  preset) gives two pronking rays (sB+ sF+), both pulling. One lies on the
  September `PK_B2_Parent` (its columns 107–57, median 2.0e-5): **BG2 →
  pronking (September BP2) certified**, as a pulling (grey) edge. The other,
  followed 330 steps, runs down `PK_B2_Parent` and crosses zero mean speed at
  E 1.087456, T 2.440936 — the September BP1 orbit, within 2.2e-4 of column
  432 of the delayed PIP (`PIP_Delayed_Analytic_10_20_2`) — and continues
  backwards as its mirror. So the pulling chain delayed PIP → pronking →
  BG2 (extended) exists as September claimed; the physical route to BG2 is
  the one through the spread point (2026-12-01). At dx 0.879301 there is no
  critical direction (one unit multiplier left: an energy turning point); at
  0.914959 and 0.468729 the rays (FG1, HE1) pull and stop after 18 and 12
  columns, landing without retraction.
* 2026-12-02 — **Phase 1b (part): BP1 certified on the delayed PIP.** Floquet
  along columns 380–480 of `PIP_Delayed_Analytic_10_20_2` (101 of 101
  accepted, `C0/_Floquet/Delayed_PIP`): one real multiplier passes 1 between
  columns 430 and 433 (0.999707 → 1.000295). The detection missed it: columns
  431 and 432 hold the same orbit, where that multiplier is 1 to within 3e-7
  and is taken for the family tangent. Refined with the bracket 430–433:
  E 1.087455, T 2.440936, apex height 1.045695 (the September BP1). One ray
  (the forward speed; its mirror dropped), continued 60 steps, lies on the
  pronking ray traced down from BG2 (`C2/_Rays/PK1_10_20_2_dup3`, median
  3.5e-6). **The September chain delayed PIP → pronking (`PK_B2_Parent`) → B2
  (BG2 extended) is certified, every link and every orbit on it pulling:** it
  is a search result, drawn grey (D3). Delayed and ordinary PIP meet only in
  the zero-flight limit, which is not a bifurcation, so this chain does not
  start at PIP; the physical route from PIP to BG2 stays the one through the
  spread point.
* 2026-12-02 — **Phase 7: boundaries of the accepted tree.** New
  `RuleBoundaryRefinement_Quadruped_v2(results, columns, rule)` (in
  `3_Numerical_Search/2_Floquet_Algorithm`): corrects orbits between two
  columns on the branch (the corrector of `CriticalOrbitRefinement`) and
  solves the rule's test value for zero by the Illinois method: `push`, the
  smallest of the compression rate at touchdown, the extension rate at
  liftoff (the leg force is zero at both) and the force inside stance;
  `retract`, the largest sign(v)·dalpha at touchdown; `forward`, the mean
  speed. Every rule change on C0, C1, C2 and the BG2 search run
  (`Audit/Rule_Boundaries/rule_boundaries.csv`, `.mat`):

  | Branch | Rule | Columns | dx | Mean speed | E | T | Leg |
  |---|---|---|---|---|---|---|---|
  | `C2_FG2` | retract | 22–23 | 0.447763 | 0.444161 | 1.090896 | 1.922323 | FL |
  | `C2_FG2` | retract | 147–148 | 1.243454 | 1.241820 | 1.738552 | 1.502126 | FR |
  | `C2_FN2` | retract | 509–510 | 1.770040 | 1.753454 | 2.568298 | 1.368076 | FL |
  | `C2_HG2_H` | forward | 14–15 | 0 | 0 | 1.163542 | 1.804608 | — |
  | `C1_PK1` | forward | 1–2 | 0 | 0 | 1.117112 | 1.564520 | — (the PIP junction) |
  | BG2 search | retract | 375–376 | 0.085949 | 0.101532 | 1.024365 | 2.322016 | FR |
  | `C2_BG2` | push | 1–2 | 0.274530 / 0.274636 | 0.2812 | 1.04154 | 2.1506 | hind legs at touchdown |
  | BG2 search | push | 5–6 | 0.274339 | 0.2810 | 1.04152 | 2.1508 | BL at touchdown |

  Each retraction and zero-speed boundary is refined to |g| ≤ 1e-8 (V7). The
  push boundary of BG2 is not. Between `C2_BG2` columns 1 and 2 the test
  jumps from +1.6e-4 to −4e-4 between two corrected orbits 1e-4 apart in dx
  (status `jump`); between columns 5 and 6 of the search run it reaches
  −1e-6 at dx 0.274339 and the corrector then fails. The two brackets put
  the boundary at dx 0.27434–0.27464, T 2.1506–2.1508; the jump suggests a
  fold of the branch there, or two orbits within 1e-4 of each other. Below it the hind
  legs start stance pulling and the fore legs end stance pulling, the
  situation Phase 8 (a second touchdown per leg) would treat.
* 2026-12-02 — **Phase 8 scoped, not built.** Two touchdowns per leg per
  stride would be needed for (a) the daughters of PIP's −1 crossings
  (period doubling; recorded in `C0/_Floquet`, not switched) and (b) a
  physical continuation of BG2 below its push boundary, where the hind legs
  would lift off right after touchdown. Neither is needed for the tree: C0
  reaches C1 and C2 without them. It stays an option for a later study.
* 2026-12-02 — **Phase 6 finished.** C2 (search preset; rays in `C2/_Rays`):
  FN2 at dx 6.597528 → a new gallop with three flights (`GN3`, both rays the
  same branch relabelled, dx 6.60–6.90, pushing and retracting); the +1 at
  the start of HG2_L (dx 0.336721) → `GG0`, which lands without retraction
  after 28 columns; the extended-BG2 crossings as in the Phase 5 entry. C1
  (the ten high-speed critical orbits of `C1/_Floquet/Bifurcation_Audit`, rays
  in `C1/_Rays`): at PK 17.421099 (critical space 3, 6 rays: bound, pace and
  trot), BE 17.622588 (FE), BE 17.994027 (HE), BG 17.450323 (HG) and BG
  17.814226 (FG) the daughters exist but leave the model after one step
  (torso height below 0.3 leg lengths, apex height about 0.19); PK 19.739700
  → a gathered and an extended bound with one flight; BE 19.776227 → a
  second extended bound in both directions; BG 19.666871 → a second gathered
  bound in both directions, and the BG ray of BG 19.388179 (critical space 2,
  also an HG ray) lies on it (median 3.2e-6): one bound family joins the two.
  None of the high-speed rays lies on a stored branch; BG 12.936 → HG2_H was
  certified on 2026-12-01. Two job processes ran the C1 orbits from both ends
  and overlapped on seven of them; the 14 identical duplicate ray files were
  deleted.
* 2026-12-02 — **Phase 9: tree, figure, README.** `bifurcation_tree_edges.csv`
  now has 67 links (the C0 crossings, the C2 and C1 switching, the
  re-derived September chain), `bifurcation_tree_nodes.csv` 60 branches and
  rays with label, mean-speed range and rule counts; `rays_index.csv` in each
  `_Rays` folder says where every ray was switched and what it became.
  `BifurcationTreePlot` draws the tree left to right (rays named
  `C<k>:<label>`) and the branches in mean speed vs energy above the kinetic
  energy of the mean speed (energy alone grows like v²/2 and hid the
  branches); `_Tree/bifurcation_tree.png`, checked by eye. The folder README
  has a section Bifurcation tree with the routes from PIP to the common
  asymmetrical gaits. D3 applied: the September files stay where they are,
  in the tree, grey.
* 2026-12-03 — **Revision 5: parameter selection for C2.** The old scans were
  read (3,860 branches, 357 sets): F2_H (FG3) sits on BG2 for J ≤ 1.8 at
  (10, 20, ·), ks ≤ 15 at (10, ·, 2) and kl ≥ 11 at (·, 20, 2), and 594 sets
  were screened from their orbits for C1's order, HG1, FG3 and BG2's low end
  (§1.7; `Audit/Parameter_Selection`). 127 sets meet all four, all but four with
  legs shorter than the body (ll 0.6–0.825, J 0.8–1.04). P1 =
  (10, 20, 0.85, ll 0.65) is proposed, with its margins (J 0.725–0.95, ll
  0.5–0.75, kl 7–13, ks 12–28); its key orbits were checked with the
  repository's v2 code (§1.7f). Pronking in place is excluded as BG2's parent
  for J > lb² by the closed-form pitch multiplier; the parent in place is
  bounding in place. No code was changed. D6–D8 decided the same day: P1, BIP
  as the root of C2, retraction rule unchanged. Phase 10 starts with 10.1.
* 2026-12-03 — **Slice 10.1 built** (Codex; one fix round):
  `BranchDaughters_Quadruped_v2` and `CheckBranchDaughters`. V10.1 pass: at (10, 20, 2) the five
  daughters of C1's BG (HG1, FG1, HG2_H) and of BG2 (HG2_L, FG2) are certified,
  a second call reuses the stored spectra, rays and orbits, and the data files
  are unchanged (first calls 1322 s and 465 s, reused 102 s and 79 s). Added to
  the plan's interface: `RequireRetraction`, `Root`, `Reuse`. Test
  continuations at P1 for 10.2: PIP, BIP, PK1 and C1's bound run to the torso
  stop (mean speed 13.5) without a leg pulling or failing to retract; PK1 goes
  down to speed 0 at apex height 0.690; BIP's orbit with mean speed 0 that it
  shares with BG2 has E 0.66145, T 1.86463.
* 2026-12-03 — **Second leg length (D9).** References for the leg length of
  animals and robots collected (`leg_length_references.md`); the tree at ll 0.70
  traced with the screening solver and its seed orbits exported
  (`tree_10_20_0p85_ll0p7.txt`, `candidate_orbits_10_20_0p85_ll0p7.mat`; residual
  of the v2 model at most 4e-7, no leg pulls). Same links as at 0.65, but HG2
  goes down to mean speed 0.51 and lands without retraction at 0.51–0.87
  (§1.7g). Test runs at ll 0.65 with the repository's code now cover all of
  C1 and half of C2: every junction A–G within 0.01 of its prediction, the
  four half-bounds and the gallop followed from end to end, BG2 down to the
  bounding in place (E 0.6614, T 1.8646), HG2 (3.35–8.57) and FG3 (3.96–13.2)
  complete, GG2 leaving HG2 at 4.287; only 7 columns of BG2 near speed 0 break a
  rule.
* 2026-12-03 — **Slice 10.2 built** (Codex; three fix rounds): `Tree_Build/`
  with `TreeParameterSet`, `BuildC0C1` and `CheckC0C1`; C0 and C1 stored at ll 0.65
  and ll 0.70. V10.2 and V10.3 pass at both sets. Junctions found at ll 0.65 / 0.70:
  A 4.898 / 4.803, B 4.412 / 4.288, C 6.234 / 6.143, D 5.494 / 5.328, E 5.255 /
  5.183, F 5.747 / 5.614, G 6.139 / 6.056; PIP → PK1 at apex height 0.6904 / 0.7484. All
  six daughters of A are certified, HG1 and HE1 with the new option `SwapPlaneTrials`
  of `BranchSwitching_Quadruped_v2` (§1.7h). V10.1 passes again with that option in the
  code. V10.3 first failed because the check took BIP's column of lowest energy; the
  energy has a second, lower minimum where the body is very low, so the check now takes
  the column with the largest duty factor.
* 2026-12-03 — **Slice 10.3 built** (Codex; two fix rounds): `BuildC2`, `CheckC2`; C2 stored
  at ll 0.65 and ll 0.70. V10.4 and V10.5 pass at both sets. Found at ll 0.65 / 0.70: BIP → BG2
  at E 0.66144 / 0.71295; on BG2 HG2 at 3.352 / 3.399, then FG3 at 3.957 / 4.055; HG2 → C1's BG
  8.649 / 7.007; HG2 → GG2 4.287 / 4.387; GG2 → FG2 3.708 / 3.595; BG2 → the fast loop of bounds
  13.107 / 14.056 and from there FG3's far end 13.220 / 14.186. First round: the two closed
  loops are stored from column 11 of their run, because the junction they were started from
  lay on the seam. Second round: V10.4 failed at ll 0.70 because BG2's retraction limit was the
  one of ll 0.65 (0.11). Each set now has its own, 0.11 and 0.13, between the fastest seed
  orbit of the screening solver that does not retract (0.101, 0.122) and the next one
  above it (0.118, 0.139).
* 2026-12-03 — **Slice 10.4 built** (Codex; two fix rounds): `BuildTree`, `CheckTree`,
  `CompareTrees`, option `'Rays'` of `BifurcationTreePlot`, and the README section. V10.6 passes at both
  sets: 17 stored branches joined by 21 certified links; 26 / 27 further links lead to rays, 2 / 1
  are undecided. First round: the comparison figure got a close-up of C2 and an axis for C1
  that one pronking arm of (10, 20, 2) no longer stretches. Second round: a junction found from
  two branches is listed once. The link table of ll 0.65 was cleaned of 7 such rows (A,
  seen from HG1) without computing the links again. The data files of (10, 20, 2) are unchanged.
  Cost: the stage 'edges' computes the rays again that ended with a solver error, which took 2.5 h
  at ll 0.65 and 1.2 h at ll 0.70.
* 2026-12-03 — **Low speed, and slice 10.5** (Codex; no fix round). BG2's multipliers followed along
  the whole branch at both leg lengths: one +1 of the hind pair (HG2), one of the fore pair (FG3), and
  one with left and right together at speed 0.256 / 0.239 that opens a small loop of bounds (§1.7i).
  The slow half-bounds were found with the screening solver and then continued with the
  repository's code: `C2_FG2_S` at both sets, `C2_HG1_S` at ll 0.65. V10.7 passes. No daughters: the
  Floquet analysis finds only −1 and complex crossings on them. No gallop below GG2 in about 126,000
  searches per leg length. Leg lengths of nine cat species and a horse added to
  `leg_length_references.md`; they correct the statement that 0.65 lies below every animal average.
  Proposed: a third tree at (10, 20, 1.0, ll 0.80) (D10).
* 2026-12-04 — **Slice 10.6 built** (Codex; three fix rounds): the third set, (10, 20, 1.0, ll 0.80) (D10), with the
  same scripts. V10.2 to V10.6 pass: 18 stored branches, 21 certified links, 28 further links lead to rays, none
  undecided. Found: A 4.652, B 4.293, C 6.061, D 5.319, E 5.042, F 5.592, G 5.993; PIP → PK1 at apex height 0.8672; BIP → BG2 at E 0.81552;
  on BG2 HG2_L 2.916, then FG3 3.794, then the fast loop 15.909 and from there FG3's far end 16.077; C1's BG → HG2_H 7.242 → GG2 4.235 → FG2
  3.126. The tree has two parts with the contact rules; HG2_L and HG2_H turned out to be one branch with 57 pulling
  orbits between them (§1.7j). `CompareTrees` now shows four sets. The checks of the first two sets pass with the final code.
* 2026-12-04 — **Three questions of the user** (§1.7k), answered with the screening solver and checked at the ends with the repository's code:
  the slow gallop of (10, 20, 2, 1) is valid, hangs on `C2_HG2_L` (its start is the stored ray `GG0`) and
  does not survive to the new sets; (10, 10, 2, 1) has C2 as expected, but HG1 leaves C1's BG; BIP can be carried to
  (10, 20, 2, 1), where BG2 no longer branches from it. Evidence: `Audit/Parameter_Selection` (`low_speed_gallop_*`,
  `bounding_in_place_*`, `tree_10_10_2_1.txt`, `swing_stiffness_map.csv`).
* 2026-12-04 — **Reference set decided** (user, D9): (10, 20, 0.85), ll 0.70. Documents only; no script depends on the choice.
* 2026-12-05 — **Slice 10.7 built** (Codex; no fix round): the two gallops of the reference set that were not stored
  (§1.7l). `C2_GG2_H` leaves FG2 at 6.027, runs to 14.174 and ends where the body falls below 30% of the leg length
  (502 columns); its link is certified. `C2_GE2` is a closed loop at 4.436–7.603 (368 columns) without a +1 and is
  stored as separate. A ray can now end at that height stop as well as at a crossing or a push boundary. V10.2 to
  V10.7 pass at all three sets; the reference tree has 20 branches (2 separate) in one part, 22 certified links, 26 further
  links to rays, 1 undecided. `CompareTrees` shows the new link as mark 9.
* 2026-12-06 — **The fast loop at 0.80 builds from scratch** (Codex; no fix round): `RepairColumns` takes Newton steps
  with a central-difference Jacobian and a row that holds the column's place along the branch. `BG2_H` builds from an
  empty folder (923 columns); V10.2 to V10.6 pass at all three sets (§1.7m, `checks_2026-12-06.txt`).
* 2026-12-06 — **C2 at (10, 20, 2, 1) traced with the build's rules** (§1.7m): one part when BG2's pulling stretch is
  counted; HG2_L and FG2 leave BG2 and come back to it; FG3 stays separate. There is no extended half of C2 to build
  (the user's point: the Poincaré section is unique). The gallops of the old survey `S3_Galloping_Gaits_Para_Varing`
  were scanned (`s3_gallop_survey.csv`): seeds for Phase 11a, not event curves. Phase 11a designed, not started.
* 2026-12-07 — **Slice 10.8 built** (Codex, session `01a24a6b-f58d-7521-a249-cc39cf48d52e`; one fix round): (10, 20, 2, 1)
  in `10_20_2/` with the scripts of Phase 10, bounding in place included. `FG2_H` first stopped with
  `FollowRay:NoCrossing`, because it comes back to BG2 and its fore split returns to zero without changing sign. Fix
  round 1 ends a ray where a split that has left zero comes back to it (`MeasureCrossings`) and certifies the two
  returns from the ends of the branches (`CheckC2`); the three other sets print the same check lines as before.
  V10.2 to V10.6 pass at J 2: 16 branches in one part, 19 certified links, 27 links to rays, none undecided; every
  junction within 0.001 of the traces of §1.7m. `CompareTrees` now compares the four built sets and no longer reads the
  older J 2 files; links 10 and 11 are the two returns (`checks_2026-12-07.txt`).
* 2026-12-07/08 — **Slice 11a.1, event E1 in the (J, ll) plane** (Codex, session `01a253fc-264e-7aa0-b8fc-8db860e31de5`;
  two fix rounds). The push margin moved from `RuleBoundaryRefinement` into `ContactMargins_Quadruped_v2`, with exactly
  the same results. The Floquet tracker of the BIP → BG2 junction works up to J 1.01 (ll 0.70) and 1.04 (ll 0.80).
  Past those values the junction enters the columns the Floquet analysis rejects around BIP's push boundary. E1 is
  therefore evaluated on BG2 at speed 0.01, which agrees with the junction to 1e-4 where both exist. Events: J 1.0072
  (ll 0.65), 1.0166 (0.70), 1.0466 (0.80). At ll 1 the speed-0.01 orbit has a gap between J 1.2375 and 1.59: from
  above it is a shrinking bubble on BIP with every leg pulling, and from below it stops with g still positive. For J
  1.1–1.23 at ll 1, BG2 pushes from BIP up to speed 19.6. The two partial runs of the junction tracker are kept as
  `E1_junction_path_*`.
* 2026-12-08 — **Slice 11a.2, the E1 curve** (Codex, session `01a254ca-f677-73c2-b602-a3924e7c81f4`; three fix rounds).
  New `TraceEventCurve_Quadruped_v2` (sign-based corrector along the normal). Two findings changed the method.
  * E1 measured at BG2 speed 0.01 lies 0.03 in J below its speed-0 value; the shift follows v^0.6.
  * At speed 0.01, BG2 has several orbits near the event, and the first upward trace mixed them.

  The curve is traced at speed 0.000625 and extrapolated to 0: from (1.029, 0.60) to (1.157, 0.96) and about 1.19 at ll 1.
  It passes the independent path checks within 1.4e-4. Near ll 1 two BG2-type branches leave BIP, one pushing and one
  pulling; E1 per branch is next. Revision 12.
* 2026-12-08 — **Slice 11a.3, E1 on the tree's BG2** (Codex, session `01a255e6-3595-7cd3-8aef-4fe90ec093a9`; three fix
  rounds). The low-speed orbits of 11a.2 lie on side pieces of BG2, so E1 is now measured on the tree's own BG2: its
  orbit at speed 0.4, carried at fixed speed to new (J, ll) and continued down toward BIP
  (`DescendToRest_Quadruped_v2`). The tree's BG2 reaches BIP with every leg pushing for J below 0.943 (ll 0.60),
  0.969 (0.70), 1.021 (0.80), 1.119 (0.91) and 1.237 (1.0). Past it, up to ll 0.91 a leg pulls on the way down; from
  ll 0.94 the branch turns back before BIP. All four brackets of the screening solver (§1.7k) contain these values.
  The 11a.2 statement on the parameter choice is corrected. `CheckE1` passes all sixteen checks. Revision 13.
* 2026-12-11 — **Slice 11a.4, event E2** (Codex, sessions `01a25aa4-9f48-79c1-b623-206b22f3dfb4`,
  `01a25edd-04ce-7f62-b2ae-fc63211b532e` and `01a2627e-71b2-79c2-bb56-a262a108bdd2`; three fix rounds). New
  `FollowDaughter_Quadruped_v2`, and `GrowWithBracket` in `TraceEventCurve_Quadruped_v2`. E2, where BG2's fore
  daughter stops climbing to FG3, lies at J 1.907 (ll 1), 1.846 (0.98), 1.854 (0.9) and 2.397 (0.70), with a
  corner near (1.806, 0.96) where two mechanisms meet; traced up to (2.5, 1.174) and down to (1.926, 0.843). The
  built sets other than (2, 1) lie far on the FG3 side, so E2 does not narrow the parameter choice; E1 does. A false
  revisit stop of the continuation leaves ll 0.80 open (E2 lies above J 2.0 there). `CheckE2` passes all nine
  checks. Revision 14.
