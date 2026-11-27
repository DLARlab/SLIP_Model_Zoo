# Double-flight phase continua

Open `SLIP_Quadruped_GUI_v3`, click **Select Folder**, and select this folder. The dataset dropdown lists the direct MAT files automatically. Use **Plot** for the selected dataset or **Plot All** for the folder. Click a plotted point or branch line to select its stored solution; open Visualization to inspect the saved trajectory. A fresh replay/correction is required before treating an imported record as newly validated.

| Dataset | Stored records | Components | Scope |
|---|---:|---:|---|
| [C2_OSBL2_10_20_2.mat](C2_OSBL2_10_20_2.mat) | 29 | 8 | Opposed standing BL2 components and samples; no B2 claim. |
| [C2_UBL2_10_20_2.mat](C2_UBL2_10_20_2.mat) | 3 | 3 | Unclassified standing BL2 samples; no B2 claim. |
| [C2_PIP_10_20_2.mat](C2_PIP_10_20_2.mat) | 18 | 6 | Exact C1 PIP copy for the shared parent reference; it remains one-flight. |
| [C2_B2_10_20_2.mat](C2_B2_10_20_2.mat) | 73 | 9 | Partial native B2; 64 actual within-owner edges, all nine gates/M6/fine2. Execution-owner groups are not a physical-family count. |

Counts come from the [current catalog](Branch_Catalog_v3.json). They count stored records, including repeated seeds/source records, rather than distinct cycles or gait families. Ordered components and source groups remain separate inside each file; sharing a file or continuum prefix establishes no attachment.

The required naming is `C2_<gait>_<linear stiffness>_<torsional stiffness>_<pitching inertia>.mat`. Every dataset in this study uses C2. Validated low/high F2 branches additionally use `_L`/`_H` after the parameters.

The requested network is **PIP → B2 → F2_L/F2_H → G2 through F2**. A partial native B2 dataset is published below: 31 BG2 stored occurrences in four independently initialized ordered streams, with 27 earned within-owner edges, and two isolated qualified BE2 phase controls. Repeated source controls remain separate occurrences; no inter-owner seam or alias is inferred. **F2_L, F2_H and G2 are not currently published as admitted native branches; the requested network attachments and B2 range completion remain unresolved.** Failed corrections and unclassified motions are retained under their actual status and are not renamed as these targets. See the [four-tranche scientific status](../Audits_v3/Scientific_Evidence/README.md) and the current [GUI and branch follow-up](../Docs_v3/GUI_Defaults_and_Strict_P1_Recovery_v3.md).

Final publication records, numerical matrices, figures and indexed historical raw results remain under [Bifurcation_Audits](Bifurcation_Audits/). The [current catalog](Branch_Catalog_v3.json) retains the original dataset hashes and source identities. Disposable acquisition attempts, launchers, caches and repeated source snapshots have been removed. Selected final mathematical and admission evidence is indexed in [Scientific_Evidence](../Audits_v3/Scientific_Evidence/README.md).

The partial [native B2 file](C2_B2_10_20_2.mat) has a compact [qualification proof](../Audits_v3/V2Match_20261111/b2-pal.mat), [index](../Audits_v3/V2Match_20261111/b2-pal.json) and [original seven-edge receipt](../Audits_v3/V2Match_20261111/b2-pal-adj.json). Two finite qualified BG2/BE2 phase-correspondence observations remain sidecar evidence with an empty alias graph; original conservative false flags are preserved. No source-direction edge, cross-stream seam, PK/PIP attachment, extra-family count, v2 identity, physical endpoint or complete target coverage is inferred. The original actual known-E8 versus free-E9 solves and their numerical settings remain explicit. The long run's native public return succeeded before a separate final caller quota-seal failure. Dense trajectories were deliberately omitted; replay is required for new trajectory-dependent work.

The closed next01 successors add thirteen long-stream and nine higher-stream records. Their two known-E8 source controls remain nonedges even though exact native-content correspondence passed; twenty production correctors carry literal solved9/freeE and D9. The original eleven records and small receipt remain exact. New successor-edge and source-control receipts are stored once in the existing MAT proof, with relative current references and exact reconstruction of repeated owner-map snapshots. Both owners returned `interrupted_resumable` with all maps completed; these numerical execution stops establish no physical endpoint or B1 limit.

Closed-owner chunk staging adds18 occurrences/17 earned within-owner edges under b2-l02.mat. Original33/27 scientific payloads and base proof remain exact. No ordinary edge enters new initializer34. Owner groups are execution groups, not physical families. Fixture-only=0.

Closed-owner chunk staging adds7 occurrences/6 earned within-owner edges under b2-h02.mat. Original33/27 scientific payloads and base proof remain exact. No ordinary edge enters new initializer52. Owner groups are execution groups, not physical families. Fixture-only=0.

Closed-owner chunk staging adds15 occurrences/14 earned within-owner edges under b2-l03.mat. Original33/27 scientific payloads and base proof remain exact. No ordinary edge enters new initializer59. Owner groups are execution groups, not physical families. Fixture-only=0.
