# Asymmetrical gaits

Every gait that is not symmetrical (see `../1_Symmetrical_Gaits/README.md`).
The branches are grouped in continua:

| Folder | Continuum | Earlier name |
|---|---|---|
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

The abbreviation has three parts:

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

2. **Suspension** at the stored apex: `G` gathered (the feet are closer
   together than the hips), `E` extended (farther apart), `N` neutral (the
   feet are about under the hips: the two spacings differ by less than 0.05
   leg lengths). Left out for `PK`, `APC` and `ATR`, where all four legs point
   the same way.
3. **Number of flight phases** in the stride.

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

The definitions are in the help of `Gait_Identification`, which implements
them, and in the repository's `README.md` (sections Gaits and Names).
