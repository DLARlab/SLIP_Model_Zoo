# Asymmetrical gaits

Every gait that is not symmetrical (see `../1_Symmetrical_Gaits/README.md`).
The branches are grouped in continua:

| Folder | Continuum | Earlier name |
|---|---|---|
| `C0/` | gaits in place (mean speed zero), where the continua start: `C0_PKIP1_10_20_2` is the ordinary pronking in place (all legs vertical, apex height 1–3), copied with its 228 columns from `../PIP_10_20_2.mat` (already at its canonical apex; `source_file`, `source_columns` point there) | `PIP_*` |
| `C1/` | the first continuum: pronking and the gaits branching from it (hind and fore mid-stances less than 0.3 of a stride apart) | `BD1_*` |
| `C2/` | the second continuum, with an additional flight phase between the hind and fore stances (mid-stances 0.3–0.5 of a stride apart) along `C2_BG2`, `C2_FG2`, `C2_HG2_L`; along `C2_FN2` (95 %) and `C2_HG2_H` (63 %) most orbits, and in `C2_GG2` (25 %) and `C2_FG3` (2 %) some, have the mid-stances closer than that | `BD2_*` |

A branch keeps the continuum it was found in. The continuum is assigned when
a branch is sorted into its folder, not when it is computed.

## File names

`C<k>_<abbr>_<kl>_<ks>_<J_pitch>.mat`, for example `C1_BE2_10_20_2.mat`:

* `<kl>_<ks>_<J_pitch>` are always the branch's own parameters. When ll, osa,
  lb or krl differ from their defaults (1, 0, 0.5, 1), `_<key><value>` follows,
  e.g. `HG2_10_20_2_lb0p6.mat`. Names hold no decimal point or minus sign:
  `p` for the point, `n` for a minus (`2.5` → `2p5`, `-0.5` → `n0p5`,
  `1e-5` → `1en05`; `FileValueToken`, read back by `FileTokenValue`).
* When two branches of one continuum get the same abbreviation, `_L` (low
  speed) or `_H` (high speed) follows it: `C2_HG2_L_10_20_2.mat`,
  `C2_HG2_H_10_20_2.mat`.
* A 2D scan or a parameter-varying run keeps the name of the branch it
  started from, with its continuum prefix when that is known:
  `C2_HG2_H_10_20_2.mat` scanned to J = 2.5 gives `C2_HG2_H_10_20_2p5.mat`, so
  one family keeps one name across parameters. The label of the new branch
  itself is stored in the file (`scanInfo.gait_label`).
* `ParameterVarying2D_Quadruped_v2` (without the GUI) names its branches the
  same way. Other new branches (1D continuation, rays) are named after
  their own label, without a continuum prefix
  (`<abbr>_<kl>_<ks>_<J_pitch>.mat`, `BranchFileName`); `C<k>_` is added when
  they are sorted.
* A name that is already taken gets `_dup2`, `_dup3`, …

The abbreviation has four parts:

1. **Footfall pattern**, from the leg pairs whose touchdown and liftoff coincide
   (within 1e-8 of a stride):

   | Letter | Gait | Legs together |
   |---|---|---|
   | `PK` | pronking | all four |
   | `B` | bounding | hind pair, fore pair |
   | `APC` | asymmetrical pace | left pair, right pair |
   | `ATR` | asymmetrical trot | diagonal pairs |
   | `F` | half-bound, fore legs spread | hind pair only |
   | `H` | half-bound, hind legs spread | fore pair only |
   | `G` | gallop | none |

2. **In place**: `IP` when the mean speed over the stride is zero
   (`C0_PKIP1` = pronking in place, 1 flight phase).
3. **Suspension** at the stored apex: `G` gathered (the feet are closer
   together than the hips), `E` extended (farther apart), `N` neutral (the
   feet are about under the hips: the two spacings differ by less than 0.05
   leg lengths). For `PK`, `APC` and `ATR` only `G` or `E` (legs spread, e.g.
   the spread pronking in place `PKIPG1`), never `N`.
4. **Number of flight phases** in the stride.

The suspension is judged at the apex the solution is stored at, which is
fixed by `PoincareSectionRegulation`: the highest apex of the stride, or the
apex with the largest pitch rate for orbits whose hind and fore mid-stances
are 0.3–0.5 of a stride apart. The letter therefore describes the orbit at
that apex. Where this rule switches along a branch the stored apex moves to
another flight, and the letter can change with it (the first 13 columns of
`C2_FG3` are `FE2` for this reason).

A branch is named after the most common label of 10 solutions spread evenly
along it (ties go to the label that is most common over all solutions). The
label can change along a branch, mostly in the flight count; `name_map.csv`
lists the labels of every branch.

In the GUI every branch is drawn solid in the colour of its gait. Right-click
its name under Plotted Datasets to change the line style, colour or width. The
line breaks where two neighbouring solutions are far apart (`BranchBreaks`). On
BG2 and GG2 every such gap is the stored apex moving to another apex of the same
orbit, not a missing stretch (`Audit/Branch_Breaks/`).

## Files

Each branch file holds `results` (29×N: state 1–13, event timings 14–22,
parameters 23–29 = kl, ks, J, ll, osa, lb, krl), every column written at its
canonical apex, with `section_info` (1×N) from `PoincareSectionRegulation`.

Provenance:
* C1 files and `C2_BG2_10_20_2`, `C2_FN2_10_20_2` are the earlier v2 canonical
  files, renamed only (`C2_FN2` was first named `C2_FE2`, before the neutral
  letter was introduced). Their `source_file` (char) and `source_columns` (1×N)
  point to the branch in `../0_Road_Map` each column was taken from.
* The other C2 files join pieces of one branch that the earlier regulation had
  saved separately. `source_file` is then a cell array, `source_piece` (1×N)
  says which entry each column comes from, `source_columns` the column there,
  and `joined_from` lists the joined v2 files, whether each was reversed, and
  its columns in the joined file.

`name_map.csv` maps every earlier file (`0_Road_Map_v2_Canonical`,
`0_Road_Map_v2_Canonical_Floquet`) to its new name.

## Other folders

Results computed in the GUI go to subfolders of the current data folder
(`ResultFolder`); each is a data folder of its own:

| Subfolder | Contents |
|---|---|
| `_Floquet/` | Floquet spectra, critical orbits, switching rays of the folder's branches |
| `_Continuation/` | 1D-continuation and parameter-varying branches (and their temporary file) |
| `_Rays/` | branches continued from Floquet rays |
| `_Scans/<run>/` | 2D-scan runs (`<source>_scan_<key>_<values>`) |
| `_Solved/` | single solved solutions (Solve tab) |
| `_Media/` | GIF, Video and Keyframes exports |


* `C1/_Floquet/` — Floquet spectra of the C1 branches (`<branch>_floquet.mat`
  and `.log`). Every data folder keeps the Floquet work on its branches in
  its own `_Floquet` subfolder (`BranchFloquetFiles`), where the GUI's Floquet
  tab finds it. `C1/_Floquet/Bifurcation_Audit/` keeps the bifurcation study
  of these branches; its files still use the earlier names
  (`BD1_10_20_2_BE`, …, see `name_map.csv`).
* `Audit/Regulation_Audit/` — reports of the canonical-apex regulation that
  produced these files from `../0_Road_Map` (earlier names).
* `bifurcation_tree_edges.csv`, `bifurcation_tree_nodes.csv` — the links
  between the branches (certified, evident, candidate, or hypotheses of the
  earlier study) and, per branch, how many columns break a contact rule;
  `BifurcationTreePlot('.')` draws them. See
  `BUILD_PLAN_Asymmetrical_Bifurcation_Tree.md` at the top of the repository.
* `C0/_Floquet/` — Floquet spectrum, refined critical orbits and switching
  rays of the pronking in place.
* `Audit/Admissibility_Audit/` — whether the stance legs of every stored
  column push on the ground (no tension) and where swinging feet pass below
  it (see its README).
* `Audit/Branch_Breaks/` — the 11 breaks in the BG2 and GG2 lines: why the
  stored apex moves, the checks that no orbit is missing, and the math audits of
  Claude, ChatGPT and Antigravity compared (2026-12-10).
* `Audit/Rule_Boundaries/` — the orbits where a contact rule changes verdict
  along a branch (`RuleBoundaryRefinement_Quadruped_v2`): retraction on
  `C2_FG2` (dx 0.448, 1.243) and `C2_FN2` (1.770), zero speed on `C2_HG2_H`
  and `C1_PK1`, the push boundary of `C2_BG2` (dx 0.2743–0.2746).
* `C0/_Rays/`, `C1/_Rays/`, `C2/_Rays/` — branches continued from switching
  rays; `rays_index.csv` in each says where every ray was switched (parent,
  apex height or dx, ray number, symmetry component) and how far it went.
* `C0/_Floquet/Delayed_PIP/` — Floquet along columns 380–480 of
  `../PIP_Delayed_Analytic_10_20_2.mat` and its refined +1 crossing (the
  September BP1).
* `C2/_Continuation/C2_BG2_10_20_2_search_low.mat` — `C2_BG2` continued past
  its push boundary with legs allowed to pull (search preset), down to mean
  speed 0.10; its Floquet results in `C2/_Continuation/_Floquet`.
* `_Tree/` — `bifurcation_tree.png` (drawn by `BifurcationTreePlot`) and the
  cache of branch metrics it uses.

## Bifurcation tree

`bifurcation_tree_edges.csv` has one row per link: parent and its bracket
columns, daughter, dx (apex height for C0, given as energy), period,
multipliers, nullity of M − I, symmetry of the critical direction, the
contact rules broken on the way, status and evidence.
`bifurcation_tree_nodes.csv` has one row per branch in it: continuum, kind
(branch, ray, search run), label, mean-speed range and how many columns pull,
move backwards or land without retraction (`ContactAdmissibility`, physical
settings). `BifurcationTreePlot('.')` draws both. Status: *certified* — a
multiplier of the parent crosses +1 at a refined critical orbit and a ray
from it lies on the stored daughter; *certified (ray)* — the same, where the
daughter is the ray itself (a branch not stored before); *certified
(search)* — certified with legs allowed to pull; *candidate*, *same family*,
*no daughter found*. Links and branches that break a contact rule are drawn
grey and stay in the tree.

How the common asymmetrical gaits are reached from the pronking in place
(`C0_PKIP1`, apex height y):

| Gait | Branch | Reached by | Contact rules |
|---|---|---|---|
| pronking | `C1_PK1` | PIP y 1.117114 | kept |
| bounding, gathered / extended | `C1_BG2`, `C1_BE2` | PK dx 4.434 | kept |
| half-bound, spread hind or fore legs | `C1_HG1`, `C1_HE1`, `C1_FG1`, `C1_FE1` | PK 4.434; BG, BE 4.51–6.05 | kept |
| gallop, gathered / extended | `C1_GG1`, `C1_GE1` | FG 5.91, HE 6.14 | kept |
| half-bound, two flights | `C2_HG2_H` | PIP spread point y 1.223958; also C1 BG 12.94 | its first 14 columns move backwards |
| gallop, two flights | `C2_GG2` | HG2_H 3.7246 | kept |
| half-bound (fore legs spread), two flights | `C2_FG2` | GG2, at FG2's dx 2.850 | no retraction at dx 0.448–1.243 |
| bounding, two flights | `C2_BG2` | FG2 2.980 | ends at its push boundary, dx 0.2745 |
| half-bound, two flights, low speed | `C2_HG2_L` | BG2 2.241 | kept |
| gallop, three flights / neutral | `C2_FG3`, `C2_FN2` | parent not found (FN2 continues FG3 at 16.74) | FN2: no retraction at dx ≤ 1.770 |

On the way (`C0/_Rays`): at the four spread crossings of PIP (y 1.224,
1.247, 1.898, 1.987) spread pronking, asymmetrical pace and trot and
half-bounds in place, and travelling half-bounds from 1.898 and 1.987;
further pronking families from y 1.696 and 2.743 (the legs swing forward two
and three times in flight and land retracting); the pronking families from
1.062, 1.555 and 2.542 land with the legs swinging forward and are not
accepted. With legs allowed to pull, the September chain delayed PIP →
pronking (`../PK_B2_Parent.mat`, E 1.087455) → BG2 extended (dx 0.593453) is
certified; it is drawn grey. The ten high-speed critical orbits of C1 are
switched: at PK 17.42 (critical space 3; bound, pace and trot rays), BE
17.62, 17.99 and BG 17.45, 17.81 the daughters leave the model at once
(torso height below 0.3 leg lengths); PK 19.74, BE 19.78 and BG 19.67 give
new bounding branches with one or two flights, and one of them joins BG
19.39 and 19.67; BG 12.94 gives `C2_HG2_H`.

Still open: a parent of `C2_FG3` / `C2_FN2`; the end of `C2_GG2` at dx 2.93;
the high-speed ends of BG2 (19.49), FN2 (25.0) and FG3 (19.76); the trees of
the new families (pronking from 1.696 and 2.743, the half-bound from 1.898,
`GN3`, `GG3`, `BG1`); the daughters of PIP's −1 crossings (two touchdowns per
leg, not modelled). See `BUILD_PLAN_Asymmetrical_Bifurcation_Tree.md`.

At (10, 20, 2) BG2 stops at a push boundary and its fore-leg daughter is FG2, not
FG3. §1.7 of the same plan says why. The trees of the next section repair both.
`10_20_2/` holds (10, 20, 2) built again with their scripts, bounding in place included.

## Trees at shorter legs: leg length 0.65, 0.70 and 0.80

With kl 10, ks 20, a smaller pitch inertia J and a leg shorter than the torso, C1 keeps its
structure and C2 gets the expected one: BG2 starts from a gait in place, and HG2
and FG3 both branch from BG2. The sets were chosen with the parameter scans
(`Audit/Parameter_Selection`, plan §1.7). Three are stored side by side, together with (10, 20, 2) built
again the same way:

| Folder | Parameters [kl ks J ll osa lb krl] |
|---|---|
| `10_20_2/` | [10 20 2 1 0 0.5 1], the set of the files above, built again (plan, Phase 10.8) |
| `10_20_0p85_ll0p65/` | [10 20 0.85 0.65 0 0.5 1] |
| `10_20_0p85_ll0p7/` | [10 20 0.85 0.70 0 0.5 1], **the reference set** |
| `10_20_1_ll0p8/` | [10 20 1.0 0.80 0 0.5 1], a dog's leg length |

Each has the layout of this folder: `C0/`, `C1/`, `C2/` with their `_Floquet/` and
`_Rays/`, the two `bifurcation_tree_*.csv` and `_Tree/`, with
`bifurcation_tree.png` (stored branches) and `bifurcation_tree_with_rays.png`
(all links found).

Names that are new there:

| Name | Branch |
|---|---|
| `C0_BIPE0`, `C0_BIPE2` | bounding in place (BIP), the root of C2: `C0_BIPE0` at 0.65 and at J 2, `C0_BIPE2` at 0.70 and 0.80 (511, 804, 511 and 518 columns). The label after `BIP` is the gait label (E: extended, 0 or 2 flights) |
| `C2_FG2_H` | FG3: the half-bound with spread fore legs that branches from BG2. At J 2 the branch of that name is FG2, which leaves BG2, meets GG2 and comes back to BG2 |
| `C2_FG2_L` | FG2: joined to GG2. A closed loop at 0.65 and 0.70; an open branch at 0.80, which contains the slow half-bound with spread fore legs |
| `C2_HG0_L`, `C2_HG2_H` | at 0.80 only: the two parts of HG2, from BG2 down to a push boundary and from C1's BG down to a push boundary. `HG0` is the most common label of the first part |
| `C2_BG2_H` | a closed loop of bounds at the highest speeds, body very low |
| `C2_FG2_S` | at 0.65 and 0.70: slow half-bound with spread fore legs, joined to no other branch |
| `C2_HG1_S` | slow half-bound with spread hind legs, at 0.65 only: a closed loop, joined to no other branch (at 0.70 and 0.80 these gaits are part of HG2). Its most common label is `HG1`; the flight count changes between 0 and 2 along it |
| `C2_GG2_H` | at 0.70 only: a fast gathered gallop that leaves FG2 at 6.027 and ends at speed 14.16, where the body gets too low for the continuation (below 30% of the leg length). Its first orbits are neutral (`GN2`) |
| `C2_GE2` | at 0.70 only: a closed loop of extended gallops at speed 4.44–7.60, joined to no other branch |

FG2 and FG3 get the same label (`FG2`), so the two are told apart by `_L` and `_H`;
`_S` (slow) marks the branches below both that are not part of the tree.

The links, with the mean speed of each junction (certified; "ray": the link exists, but only the
first orbits of the daughter are stored; `—`: the set has no such link):

| Mark | Link | J 2, ll 1 | J 0.85, ll 0.65 | J 0.85, ll 0.70 | J 1.0, ll 0.80 |
|---|---|---|---|---|---|
| | pronking in place → PK (apex height) | 1.117 | 0.690 | 0.748 | 0.867 |
| A | PK → BG, BE, FG, FE, HG, HE | 4.418 | 4.898 | 4.803 | 4.652 |
| B | BG → HG | 4.494 | 4.412 | 4.288 | 4.293 |
| C | BE → HE | 6.035 | 6.234 | 6.143 | 6.061 |
| D | BG → FG | 5.633 | 5.494 | 5.328 | 5.319 |
| E | BE → FE | 4.821 | 5.255 | 5.183 | 5.042 |
| F | FG → GG | 5.899 | 5.747 | 5.614 | 5.592 |
| G | HE → GE | 6.123 | 6.139 | 6.056 | 5.993 |
| 1 | bounding in place → BG2 (energy) | 1.0245 (legs pull) | 0.6614 | 0.7130 | 0.8155 |
| 2 | BG2 → HG2 | 2.226 | 3.352 | 3.399 | 2.916 |
| 3 | BG2 → half-bound, fore legs spread | 2.965 (FG2) | 3.957 (FG3) | 4.055 (FG3) | 3.794 (FG3) |
| 4 | HG2 → C1's BG | 12.922 | 8.649 | 7.007 | 7.242 |
| 5 | HG2 → GG2 | 3.713 | 4.287 | 4.387 | 4.235 |
| 6 | GG2 → FG2 | 2.835 | 3.708 | 3.595 | 3.126 |
| 7 | BG2 → fast loop of bounds | — | 13.107 | 14.056 | 15.909 |
| 8 | fast loop → FG3 | — | 13.220 | 14.186 | 16.077 |
| 9 | FG2 → fast gallop `GG2_H` | not checked | 6.245 (ray) | 6.027 | 5.944 (ray) |
| 10 | HG2 back to BG2 | 0.330 | — | — | — |
| 11 | FG2 back to BG2 | 0.340 | — | — | — |

Link 9 is stored as a branch at ll 0.70 only. At J 2 a ray of the same symmetry (`GN3`) leaves `C2_FN2`, the fast part of
FG3, instead of FG2; whether it is the same gallop is not checked.

Link 2 at J 2 starts `C2_HG2_L`; links 4 and 5 belong to `C2_HG2_H`, a branch of its
own there. At J 0.85 they are one branch, `C2_HG2`, from BG2 to C1's BG.

**At J 2** (`10_20_2/`) the tree is one part, but only because legs may pull. BG2 leaves bounding in place on its
pulling arc (link 1). Legs pull in BG2 from there up to speed 1.362 and back down to its push boundary at 0.28; from
there on it pushes up to 19.9. `C2_HG2_L` and `C2_FG2_H` (FG2) leave BG2 at 2.226 and 2.965 and come back to it at 0.330
and 0.340 (links 10 and 11), each a closed bubble on BG2. These two returns lie just past BG2's push boundary, where the
Floquet analysis is unreliable, so they are certified from the ends of the two branches (within 0.007 of BG2).
`C2_HG2_H` runs from C1's BG down to zero speed. FG3 does not branch from BG2 and is not built. 80 orbits of FG2 (speed
0.45–1.23) and 4 of BG2 (0.05–0.09) land without retraction. The other branches keep every contact rule.

At J 1.0 and ll 0.80 HG2 is one branch too, but legs pull in the middle of it (57 orbits at speed
0.58–0.79, by up to 0.23 of the body weight; `Audit/Parameter_Selection/hg2_pulling_stretch_10_20_1_ll0p8.mat`).
The stored parts are `C2_HG0_L` (link 2) and `C2_HG2_H` (links 4 and 5). So with the contact rules
**this tree has two parts**: pronking in place with PK1, all of C1, `C2_HG2_H`, GG2 and FG2; and bounding in place with
BG2, `C2_HG0_L`, FG3 and the fast loop.

`Tree_Build/Comparison/tree_links.csv` holds the same table with energies (links to stored branches only), and
`Tree_Build/Comparison/tree_branches.png` shows the four sets next to each other (J 2 from `10_20_2/`):

![The branches of the four sets](Tree_Build/Comparison/tree_branches.png)

Rows: C1; C2 with C1's BG as a thin grey line; C2 near its junctions, as the
difference from BG2 at the same speed, where BG2 is the line at 0; the same at low
speed, with the slow half-bounds. Marks as in the table; all lines solid, coloured by gait as in the GUI; thick grey where a contact
rule is broken.

Where the three sets with shorter legs differ. No leg pulls in any stored column of them.

| | ll 0.65 | ll 0.70 | J 1.0, ll 0.80 |
|---|---|---|---|
| parts of the tree | one | one | two (above) |
| BG2 lands without retraction | 7 of 595 columns, speed 0.05–0.10 | 9 of 583, 0.05–0.13 | 9 of 423, 0.05–0.14 |
| HG2 lands without retraction | never (473 columns) | 386 of 1621, 0.51–0.87 | 197 of 415 (`C2_HG0_L`), 0.41–0.95; 24 of 715 (`C2_HG2_H`), 0.79–0.87 |
| FG2 lands without retraction | never (856 columns) | never (839) | 614 of 1904, at both ends (0.99–4.5) |
| lowest speed of HG2 | 3.22 | 0.51 | 0.41 |
| slow half-bound, fore legs spread | separate | separate | part of FG2 |
| fast gallop from FG2 | ray (`GN2`) | `C2_GG2_H` | ray (`GN3`) |
| loop of gallops at 4.4–8 | found, not stored | `C2_GE2`, separate | not known |
| every other C1 and C2 branch of the tree | keeps all rules | keeps all rules | keeps all rules |
| room in J before a link changes | 0.725–0.95 | 0.80–0.95 keep the main links (lower J not screened, GG2's links traced at 0.85 only); 0.994 changes one | 0.95 and 1.03 already change one |

**The reference is J 0.85, ll 0.70** (`10_20_0p85_ll0p7/`; plan, D9): the whole tree is in one part, no leg pulls, and the
slow half-bound with spread hind legs is on it. The others stay for comparison; the slow gallop is shown at (10, 20, 2, 1).

**Leg lengths of animals** in this measure (leg over shoulder-to-hip distance,
`Audit/Parameter_Selection/leg_length_references.md`): cats about 0.65–0.75, from the
domestic cat to the tiger; dogs 0.8–0.95; a Thoroughbred horse 1.4; running robots
0.65–0.80. 0.65 and 0.70 are values of a cat or a robot, 0.80 is the shortest of a dog.

### Low speed: what leaves BG2, and what exists

Below HG2's junction (speed 3.352 / 3.399) no half-bound and no gallop leaves BG2 at
ll 0.65 and 0.70: the multiplier of each leg pair rises from about −0.9 at speed 0 to
1 exactly once, at HG2 for the hind legs and at FG3 for the fore legs
(`Audit/Parameter_Selection/bg2_multipliers_low_speed.csv`). The only other +1, at
speed 0.256 / 0.239, keeps left and right legs together and opens a small loop of
bounds. The gaits themselves:

| Gait at low speed | ll 0.65 | ll 0.70 | J 1.0, ll 0.80 |
|---|---|---|---|
| half-bound, hind legs spread | `C2_HG1_S`, separate loop, speed 0.52–3.24, retracts at 0.815–3.244 | part of `C2_HG2`, from BG2 at 3.399 down to 0.51, retracts above 0.87 | `C2_HG0_L`, from BG2 at 2.916 down to 0.41, retracts above 0.95 |
| half-bound, fore legs spread | `C2_FG2_S`, separate, retracts at 1.268–2.002 | `C2_FG2_S`, separate, 1.335–2.196 | part of `C2_FG2_L`, retracts from 1.41 up |
| gallop slower than GG2 | none | none | none that pushes |

**The slow gallop.** At (10, 20, 2, 1) a gallop exists at mean speed 0.31–0.45 without flight; every leg pushes and
retracts at 0.336–0.418. It leaves `C2_HG2_L` at 0.336; its first 28 columns are the ray
`C2/_Rays/GG0_10_20_2.mat`, the whole arc is `gallop_J2_ll1` in
`Audit/Parameter_Selection/low_speed_gallop_orbits.mat`. It is not stored as a branch. Carried towards the sets of this
section in small steps, it shrinks. The last orbits that retract are at J 1.26–1.30, the last that push at J 1.11–1.18.
Towards the two J 0.85 sets it closes to a point at J 0.94–0.95. BG2, in turn, starts in place only up to J 1.02 on the straight
path, so no tested set has both (plan, §1.7k):

![Speed of the slow gallop and the low end of BG2 along two paths](Audit/Parameter_Selection/low_speed_gallop_and_BG2.png)

**(10, 10, 2, 1)** has BG2 from bounding in place and FG3 on BG2, but HG1 runs from A to pronking in place instead of joining BG
(plan, §1.7k).

Still open at ll 0.65 / 0.70: at ll 0.65 the closed loop of gallops (speed 4.40–8.04, found with
the screening solver) and the gallop that leaves FG2 at 6.245 (a short ray, `GN2`) are not stored as
branches (at ll 0.70 they are `C2_GE2` and `C2_GG2_H`); a second bound leaves bounding in
place right beside BG2 (energy 0.6599 / 0.7110) and is a ray as well, because most of
it lands without retraction; the other crossings of pronking and bounding in place
have rays as daughters too, and two of these rays at 0.65 and one at 0.70 are
undecided (they stay too close to the parent to tell them from it).

**Where the features switch** (`Event_Maps/`, plan Phase 11a). Between the sets, the event E1 has been traced as a
curve in the (J, ll) plane (kl 10, ks 20): the point where the tree's BG2 stops coming down to bounding in place with
every leg pushing (`Event_Maps/J_ll/E1_map.png`). It lies at J 0.943, 0.969, 1.021, 1.119 and 1.237 for leg lengths
0.60, 0.70, 0.80, 0.91 and 1.0. Just past it, up to ll 0.91, a leg starts to pull on the way down; from ll 0.94 the
branch turns back before it reaches bounding in place. The two J 0.85 sets lie 0.10 and 0.12 in J inside the curve,
(1.0, 0.80) only 0.021, and (2, 1) far outside. The earlier curve, measured on low-speed BG2 orbits, followed side
pieces of BG2 and is kept only for comparison.

The event E2 has been mapped in the same plane: the point where BG2's fore daughter (the edge BG2 → FG2_H) stops
climbing to the fast gallop FG3 and returns to a bound instead. It lies at J 1.907, 1.846, 1.854 and 2.397 for leg
lengths 1.0, 0.98, 0.90 and 0.70, above J 2.0 at 0.80 and past J 2.5 at 0.60. Its lowest point is a corner near
(1.806, 0.96), where two ways of returning meet; toward longer legs it rises to J 2.5 at ll 1.17. The three new sets
lie far on the FG3 side, and (2, 1) 0.093 in J past E2, which is why BG2's fore daughter returns to a bound there.
Every set left of E1 is also far left of E2, so E2 does not narrow the choice of parameters; E1 does. Both events
are drawn in `Event_Maps/J_ll/Event_map.png`; `Event_Maps/README.md` has the methods, the tables and the files.

Scripts, in `Tree_Build/` (`setName` is the name of a folder above; run them with the
quadruped folders on the path):

| Script | Does |
|---|---|
| `BuildC0C1(setName)`, `BuildC2(setName)` | all branches, spectra, rays and the link table; several hours each, every stage can be run alone and stored results are reused |
| `BuildTree(setName)` | the node table and the two tree figures |
| `CheckC0C1(setName)`, `CheckC2(setName)`, `CheckTree(setName)` | the checks V10.2 to V10.7 of the plan (V10.7 at the two J 0.85 sets) |
| `CompareTrees()` | the comparison of the four sets, `10_20_2` included (table and figure above) |
| `TreeParameterSet(setName)` | parameters and expected junctions of a set |

The definitions are in the help of `Gait_Identification`, which implements
them, and in the repository's `README.md` (sections Gaits and Names).
