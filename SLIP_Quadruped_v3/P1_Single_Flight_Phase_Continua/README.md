# Single-flight phase continua

Open `SLIP_Quadruped_GUI_v3`, click **Select Folder**, and select this folder. The dataset dropdown lists the direct MAT files automatically. Use **Plot** for the selected dataset or **Plot All** for the folder. Click a plotted point or branch line to select its stored solution; open Visualization to inspect the saved trajectory. A fresh replay/correction is required before treating an imported record as newly validated.

| Dataset | Stored records | Components | Scope |
|---|---:|---:|---|
| [C1_PK_10_20_2.mat](C1_PK_10_20_2.mat) | 177 | 39 | Accepted PK source groups and ordered continuation components. |
| [C1_USBL1_10_20_2.mat](C1_USBL1_10_20_2.mat) | 1 | 1 | One unclassified standing BL1 sample; no named gait claim. |
| [C1_PIP_10_20_2.mat](C1_PIP_10_20_2.mat) | 18 | 6 | One-flight PIP parent samples. |
| [C1_BG1_10_20_2.mat](C1_BG1_10_20_2.mat) | 105 | 5 | Partial native BG1 view, including two separate PAL components; 100 earned ordinary edges. |
| [C1_BE1_10_20_2.mat](C1_BE1_10_20_2.mat) | 80 | 3 | Partial native BE1 view, including a separate repaired-detector PAL component; 77 earned ordinary edges. |
| [C1_BM1_10_20_2.mat](C1_BM1_10_20_2.mat) | 35 | 5 | Partial native mixed-posture view, including six travelling samples; 30 earned ordinary edges. |
| [C1_B1graph_10_20_2.mat](C1_B1graph_10_20_2.mat) | 222 | 14 | Partial master graph; 208 ordinary edges and four nonordinary PK limit observations in its mandatory sidecar. |

Counts come from the [current catalog](Branch_Catalog_v3.json). They count stored records, including repeated seeds/source records, rather than distinct cycles or gait families. Ordered components and source groups remain separate inside each file; sharing a file or continuum prefix establishes no attachment.

The required naming is `C1_<gait>_<linear stiffness>_<torsional stiffness>_<pitching inertia>.mat`. Every dataset in this study uses C1. Validated low/high F2 branches additionally use `_L`/`_H` after the parameters.

The requested network is **PIP → PK → BG/BE → FG/FE/HG/HE → GG/GE**. **BG, BE, FG, FE, HG, HE, GG and GE are not currently published here as complete admitted native branches.** Complete network coverage remains a numerical research gap. The partial BG1/BE1/BM1 views are now directly visible here; their publication does not establish complete historical ranges. Failed corrections and unclassified motions are retained under their actual status and are not renamed as these targets. Earlier PK/bounding searches contributed diagnostic admissions and finite local continuation evidence; their full legacy BG/BE ranges remain unresolved. Retained results, scopes and source-availability rules are indexed in the [core scientific audits](../Research_v3/PKBounding/Core_Audits/README.md).

Final publication records, numerical matrices, figures and essential scientific facts remain under [Bifurcation_Audits](Bifurcation_Audits/) and the [core scientific audit index](../Research_v3/PKBounding/Core_Audits/README.md). The [current catalog](Branch_Catalog_v3.json) retains dataset hashes and source identities. Historical producer and recovery paths are provenance; retired runtime files are not required to load these native datasets.

The strict-contact search additionally retained [six lower-stiffness points](Bifurcation_Audits/Strict_Contact_Results/Validated_Intermediate_Points/README.md) and [seven generic principal diagnostic points](Bifurcation_Audits/Strict_Contact_Results/Validated_Generic_Principal_Points/README.md). Select those folders directly in the GUI. They remain unordered diagnostic points, without new branch/ancestry claims. The [final search audit](../Docs_v3/Strict_P1_30h_Search_Audit_20261010_v3.md) explains their parameter and validation scope.

Legacy seed recovery supplied initial guesses rather than strict-v3 admissions. Its retained compatibility conclusions and source custody are described in the [core audit index](../Research_v3/PKBounding/Core_Audits/README.md); temporary recovery scripts are not part of the published branch contract.


## Partial native bounding datasets (historical196-record epoch, 2026-11-08)

The directly loadable `C1_BG1_10_20_2.mat` (93 points), `C1_BE1_10_20_2.mat` (72 points), and `C1_BM1_10_20_2.mat` (29 points) are partial induced gait views of two separate native source graphs. `C1_B1graph_10_20_2.mat` retains all 196 occurrences, 190 earned ordinary edges and the source/component map. Four PK local-limit observations are nonordinary and retained in the current hash-bound qualification sidecar named by the catalog. No cross-source connection or complete historical branch is claimed.

These essential native MATs retain initial state, mode, all ten parameters, period, stride, native identity, recorded policy, scalar nine-gate decisions and event/cohort summaries. They omit dense trajectories and event-side states. Existing full source trajectories were used for representative display verification; future trajectory operations require fresh replay. Publication performs no new admission. Exact saved nine-gate decisions, quantitative fine residual/mode/energy/event/viability/profile/owner facts and graph provenance remain in the catalog-bound qualification sidecar. Sampled classifier arrays, dense trajectories, large diagnostic tapes and runtime captures are explicitly omitted there; whole-runtime equality is not claimed. Existing PK/PIP/USBL files are unchanged.

The four new partial datasets use catalog-relative proof locators. Their [qualification facts](Bifurcation_Audits/Native_Bounding_Partial_20261108/qualification_selected.mat), [publication audit](Bifurcation_Audits/Native_Bounding_Partial_20261108/publication_audit.mat), and [complete content census](Bifurcation_Audits/Native_Bounding_Partial_20261108/qualification_census_audit.mat) remain local to this folder; the source paths inside those historical facts describe their original locations.

The selected proof uses a separately approved 10 MiB storage allocation. Its inner 8 MiB limit and `candidate_only` flag record the earlier candidate stage; the current [storage contract](Bifurcation_Audits/Native_Bounding_Partial_20261108/selected_storage_contract.mat) and [seal](Bifurcation_Audits/Native_Bounding_Partial_20261108/selected_storage_audit.mat) apply to this byte-identical 9,723,738-byte file. This storage update preserves native dataset bytes and all admission thresholds.


## Standing partial arms (historical202-record epoch, 2026-11-09)

The historical202-record master appends two independently qualified three-point standing BG1/BE1 pilot components to its exact 196-record prefix. It has 202 records, 194 ordinary edges, eight ordinary components and the unchanged four typed PK local-limit observations. The BG1/BE1/BM1 views contain 96/75/29 records. Each standing arm consists of a fresh admitted base and two inward public-PAL increments. The original standalone standing admissions and PIP control remain separate proof-core facts; no PIP/source-to-base ordinary edge or coordinate alias is inserted. Standing points do not establish positive-speed target-range coverage.

The current catalog binds a new plain qualification sidecar with a 16 MiB budget. Its historical 196-record subrecord preserves that earlier proof and its original dataset hashes/caps/flags explicitly as historical facts; its current 202-record bindings are separate. All nine decisions, quantitative fine2 observations, actual physical event-side states/profiles/owners, source frames, posture uncertainty and four new earned edge receipts survive in selected plain facts. Dense trajectories and runtime tapes remain unavailable; fresh replay is required for trajectory operations.


## Travelling mixed-posture samples (historical208-record epoch, 2026-11-09)

The historical208-record master retains its exact202-record prefix and adds six independently qualified travelling BM1 occurrences. It contains208 records,197 ordinary edges,11 ordinary components and the unchanged four nonordinary PK observations. The BM1 view has35 records,30 edges and five components; the BG1 and BE1 dataset files remain byte-identical at96 and75 records. The new ordinary components are positive point1 alone, positive points2 to3, and negative points1 to3. Exactly three earned internal edges are added. The positive first LO-order connection remains held; finite localization does not certify reset/order derivative overlap or add an edge.

The new16MiB-budget proof retains the six exact qualification receipts and native storage rebasing. It binds the retained D scientific core, its independent complete-role coverage and their actual closed owners by SHA and complete D member locators. The previous202 proof remains an external retained authority at its current SHA. Neither large capsule is duplicated here. Fresh replay is required for trajectories. No source-to-base alias, PK attachment, historical-family identity, completed velocity range or modal family name is inferred from these samples.

## Qualified BG PAL samples (2026-11-10)

Partial213-record native graph: exact208-record prefix plus five qualified BG1 occurrences and four earned internal edges in one new component. The fresh base is an occurrence; no source-to-base alias/edge, PK attachment, historical family identity, complete target range or physical endpoint is established.

The new catalog-bound proof retains the five exact qualification receipts, four earned edge observations and storage rebasing. It binds the independently audited D scientific collection and actual export owner. Original source-time method epochs and their unbound historical Trace/private-runtime limitations remain literal. The preceding208 proof remains retained at its exact hash. BE1/BM1 native files retain their bytes. Fresh replay is required for trajectories.

## Repaired-detector BG/BE source components (2026-11-10)

The current222-record graph preserves its exact213-record prefix and adds four BG1 and five BE1 occurrences in two separate components, with three plus four earned internal edges. BE5 retains its original accepted PSS owner020a and separate successful fine-completion owner935; its original completion result has no accepted field. The independently audited collection preserves that literal schema and its source-time admission decision without inventing a new solve.

The catalog-bound proof references the full165-source scientific collection, separate-owner whole-source QA, actual native carrier and original parent/section/cohort/two-fine edge receipts. No cross-component or old-source-to-fresh-base edge, coordinate alias, historical family identity, complete target range or physical endpoint is added. The BM1 file remains byte-identical. Fresh replay remains required for trajectories.



## Closed reusable native continuation segments

Two exact closed public artifacts are available separately from the existing master graph. Their catalog-bound ledger retains original owner status, fine2/label flags, independent9 coordinates, nonedge initializers and explicit earned edges. Existing master/induced datasets are unchanged; complete scientific range and private-runtime restoration are not claimed.

- [C1_B_from_BG_PAL_10_20_2.mat](C1_B_from_BG_PAL_10_20_2.mat): 5 indexed occurrences, 3 explicit ordinary edges; source-time final-fine2 population flag 1.

- [C1_BE1_PAL_10_20_2.mat](C1_BE1_PAL_10_20_2.mat): 12 indexed occurrences, 10 explicit ordinary edges; source-time final-fine2 population flag 1.

