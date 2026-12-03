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

In the GUI a branch is drawn dashed when most of these 10 solutions have
more than one apex per stride (`C1_BE2`, `C1_BG2`, `C2_BG2`, `C2_FG2`,
`C2_FG3`, `C2_HG2_L`), dotted when its label is extended, solid otherwise.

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

The definitions are in the help of `Gait_Identification`, which implements
them, and in the repository's `README.md` (sections Gaits and Names).
