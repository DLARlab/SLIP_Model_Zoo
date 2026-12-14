# Branch files at another Poincaré section (review copies, 2026-12-10)

This folder holds every branch file of `2_Asymmetrical_Gaits` written at a section other than the
canonical apex, so you can check them. One subfolder per section label, with `/` written as `_`:

```
Sections/
├── touchdown_BL/            all 91 branch files at BL touchdown, same relative paths
│   ├── manifest.csv         one line per file (columns below)
│   ├── 10_20_2/C0/...  10_20_2/C1/...  10_20_2/C2/...
│   ├── 10_20_0p85_ll0p65/...  10_20_0p85_ll0p7/...  10_20_1_ll0p8/...
│   └── C0/...  C1/...  C2/...   (legacy set at the top of 2_Asymmetrical_Gaits)
└── evidence/                tables, test logs and the scripts that wrote them
```

The original files are not changed. The GUI, `Gait_Identification` and the Floquet files still
assume the canonical apex, so use these copies for checks only, not as project data. For
example, the suspension letter read from a copy is taken at BL touchdown.

## What a copy holds

| variable | content |
|---|---|
| `results` | 29×N, same columns and parameters as the source; rows 1–13 the state, 14–22 the event times and T |
| `section` | the section definition, `PoincareSection('touchdown/BL')` |
| `section_info` | 1×N struct from `PoincareSectionShift`: `status`, time shift, regularity, `residual_before`, `residual_after`, `polish_drift`, … |
| `section_check` | the table from `PoincareSectionCheck` (one row per column) |
| `source_file`, `source_columns` | where each column came from (path relative to `2_Asymmetrical_Gaits`) |
| `source_section_info` | the source's own `section_info` (canonical apex) |

**Convention at an event section.**

- E(BL_TD) = 0 exactly.
- Rows 1–13 hold the state just **before** the resets at t = 0 (left limit).
- Any other event within 1e-8 T of the anchor counts as tied and is also set to 0.
- `PoincareSectionShift` then polishes each column (chord Newton, with the tied times kept at 0).

**Status** of a column (`section_info(j).status`):

| status | meaning |
|---|---|
| `shifted` | re-anchored and polished; residual ≤ max(1e-9, 10 × source residual) |
| `canonical` | already at the section |
| `polish-failed` | the polish missed that limit; the column holds the better of polished / unpolished, still at E_BL = 0 |
| `integration-failed` | no candidate; rows 1–22 are NaN, parameters kept |

## Checking a copy

Run from the repository root with the code folders on the path:

```matlab
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
C = load(fullfile(A, 'Audit/Branch_Breaks/Sections/touchdown_BL/C2/C2_GG2_10_20_2.mat'));
T = C.section_check;                       % or [T, s] = PoincareSectionCheck(C.results, C.section)
find(T.break_live)                         % real breaks (dead leg rates skipped)
find(T.break_state)                        % breaks in the raw 13-D state
B = PoincareSectionShift(C.results, 'apex');                       % back to the canonical apex
S = load(fullfile(A, C.source_file));
max(abs(B([1:13 22], :) - S.results([1:13 22], C.source_columns)), [], 'all')   % ~1e-9 to 1e-6
```

The round trip lands on the canonical apex of the same orbit. The difference left is the polish
drift along the family (about 1e-6 on some branches).

## `touchdown_BL/manifest.csv`

| column | meaning |
|---|---|
| `N`, `shifted`, `canonical`, `polish_failed`, `integration_failed` | columns, and how many have each status |
| `max_residual_before`, `max_residual_after`, `n_residual_above_1e-9` | largest orbit residual of the source columns (at their apex) and of the copies; copies above 1e-9 |
| `apex_breaks` | `BranchBreaks` on the source (canonical apex) |
| `breaks_state`, `breaks_body` | `BranchBreaks` criteria on the full 13-D state / on the body state (dx y dy φ dφ, T) at BL TD |
| `breaks_live` | the same criteria on the live step: body state, leg angles, T, the 8 event phases on the circle, and a leg rate only where that leg swings and its touchdown is untied in both columns |
| `reset_crossings` | columns where another leg's touchdown passes through the anchor |
| `R1_failures` | columns where \|v_BL\| < 1e-2 (nearly tangential touchdown) |
| `tied_columns` | columns where BL is tied with another event |
| `no_flight_columns` | columns with no flight phase |
| `min_abs_rate` | smallest \|v_BL\| on the branch |
| `seconds` | time to shift and check the file |
| `live_break_columns`, `polish_failed_columns`, `state_break_columns` | the column numbers |

## `evidence/`

| file | content |
|---|---|
| `td_summary.csv` | first survey (unpolished re-anchoring), per file: apex vs BL-TD breaks, residual, smallest \|v\|, tie gaps, reset crossings, no-flight and multi-apex columns |
| `section_quality.csv` | per file: sign changes of v at touchdown per leg, no-flight columns, columns whose suspension letter differs between apexes, smallest gap to BL TD, smallest \|v\| and \|ÿ\| |
| `td_breaks.csv` | the 12 breaks in the raw state at BL TD: column, largest state change, the event that crosses t = 0, its phase before and after |
| `shift_test.txt` | `tsecA` / `tsecC`: shift, check and round trip on `C2_GG2`, `C2_BG2`, `C1_BE2`, `C2_FN2` |
| `section_floquet_test.txt` | `tsecB`: `SectionFloquet_Quadruped_v2` at BL TD, FR LO and FL TD vs the stored apex Floquet |
| `pencil_test.txt` | `tpencil`: the section-free monodromy pencil vs the stored apex Floquet on 52 columns |
| `scripts/` | the scratch scripts, as run. Each writes to a scratch folder set in `S` on its first lines; change it before running again. `mksections(part, nparts, label)` writes the copies; `mkmanifest(label)` writes `manifest.csv`. |

Findings and recommendations: `../README.md`, section *Backup plan*.
