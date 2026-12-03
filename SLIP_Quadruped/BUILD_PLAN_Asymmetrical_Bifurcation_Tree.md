# Build Plan — Bifurcation tree of the asymmetrical gaits (C0 → C1, C2)

Status 2026-12-02 (revision 4): Phases 0–7 and 9 done, Phase 1b in part (the
September BP1 on the delayed PIP), Phase 8 scoped and not needed, Phase 10
later. C0 → C1 and C0 → C2 are certified; every stored C2 branch except
FG3/FN2 hangs on the tree; the September chain delayed PIP → pronking → BG2
is certified as a pulling (search) chain. §1 is the starting point of
2026-12-01; what was found since is in §7, in
`2_Asymmetrical_Gaits/bifurcation_tree_edges.csv` and in that folder's README
(section Bifurcation tree). Scope: asymmetrical gaits at Para = [kl ks J ll
osa lb krl] = [10 20 2 1 0 0.5 1]. Symmetrical gaits and other parameters
come later (Phase 10).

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

**Phase 10 — later**: the tree at other parameters (lb 0.4, 0.6 as in the
paper; J, kl) by continuing the critical orbits in a second parameter;
symmetrical gaits.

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
