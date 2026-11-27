# Retained evidence locators

This index distinguishes exact archived containers from temporary external holds and an unresolved result. It changes no qualification, numerical value, source-time flag, model or coverage credit. A link to this page is a locator, not a claim that the historical file exists loose in a clone.

For exact d01 members use the [archive manifest](../Audits_v3/Store/d01/manifest.json) and [archive reader protocol](../Audits_v3/Store/d01/README.md). `ResolveRetainedTreeArtifact_v3(logicalPath, expectedSHA, manifestSource, freshExternalCache, freshContext)` accepts only an exact declared alias/SHA. Obtain the current manifest path/bytes/SHA for `manifestSource`; the declaration pinned in this candidate is below. Archive members are protocol fields, not fake filesystem links. Restoration is separate from scientific requalification. The pinned-Git form requires the ancestor objects in a full clone; a shallow/filtered/ZIP copy can refuse. No restoration was performed for this documentation repair.

External-only entries are **clone-custody HOLD**. Their real local link opens a small installed holding index; the temporary path and exact private move-plan selector remain literal provenance, not clone availability or a newly verified raw SHA. Missing evidence stays visibly unresolved. No external binary was decoded or copied.

Manifest declaration: `{"path":"/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Audits_v3/Store/d01/manifest.json","bytes":136140,"sha256":"be96067ee08aef6192d16eb3534df8d8aa37d19df5586ad77a3fa1f2e5aae3f9"}`.

<a id="f01"></a>

## f01: result.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_36h_20261108/Acquisition/First_Apex_Harmonic_PK_Acquisition_001/candidate/result.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/current-runtime-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[0].entries[2272]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/current-runtime-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/campaign-current/Acquisition/First_Apex_Harmonic_PK_Acquisition_001/candidate/result.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`610888` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f01",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_36h_20261108/Acquisition/First_Apex_Harmonic_PK_Acquisition_001/candidate/result.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/campaign-current/Acquisition/First_Apex_Harmonic_PK_Acquisition_001/candidate/result.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 610888,
  "locator_index": "Audits_v3/Store/current-runtime-hold.json",
  "exact_index_selector": "trees[0].entries[2272]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/current-runtime-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f02"></a>

## f02: reversing_hypothesis_v3.mat

Original v3-relative path: `Audits_v3/Bounding_Reversing_20261106/reversing_hypothesis_v3.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[5].files[8]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Bounding_Reversing_20261106/reversing_hypothesis_v3.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`452280` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f02",
  "old_v3_relative_path": "Audits_v3/Bounding_Reversing_20261106/reversing_hypothesis_v3.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Bounding_Reversing_20261106/reversing_hypothesis_v3.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 452280,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[5].files[8]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f03"></a>

## f03: retained_audit_texts.md

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Retained_Theory_Texts_20261109/retained_audit_texts.md`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Retained_Theory_Texts_20261109/retained_audit_texts.md`; manifest `files[519]` (one-based row `520`); bytes `137903`; SHA-256 `0ca6a78b3e1ba9cef059782603139fa95971dbdedef7bd8aa3b6586f14ae90db`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Retained_Theory_Texts_20261109/retained_audit_texts.md`. No basename/proximity substitution or new native verification is implied.

<a id="f04"></a>

## f04: README.md

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Document_Authority_Locators_20261109/README.md`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Document_Authority_Locators_20261109/README.md`; manifest `files[173]` (one-based row `174`); bytes `26357`; SHA-256 `50d3706f1b6829979c7f85b05237d107ffd284224dfb8a5b2732fe58946dfc8d`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Document_Authority_Locators_20261109/README.md`. No basename/proximity substitution or new native verification is implied.

<a id="f05"></a>

## f05: scientific_core.mat

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Mean_Apex_Qualified_Points_20261108/scientific_core.mat`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Mean_Apex_Qualified_Points_20261108/scientific_core.mat`; manifest `files[380]` (one-based row `381`); bytes `1637959`; SHA-256 `ea359a44a9df896d7b77eb7d590a68ac3fb8edba1e9a8e283b5dfa7a8ceb491f`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Mean_Apex_Qualified_Points_20261108/scientific_core.mat`. No basename/proximity substitution or new native verification is implied.

<a id="f06"></a>

## f06: README.md

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/PAL_Edges_Mean_Coverage_20261108/README.md`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `PAL_Edges_Mean_Coverage_20261108/README.md`; manifest `files[470]` (one-based row `471`); bytes `2316`; SHA-256 `2c616117a6044f1903e6d8be4ece8f0191903b2d58e8b8a8305408a15a71778f`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/PAL_Edges_Mean_Coverage_20261108/README.md`. No basename/proximity substitution or new native verification is implied.

<a id="f07"></a>

## f07: coincidence_point.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Second_LO_Coincidence_001/coincidence_point.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[5513]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Second_LO_Coincidence_001/coincidence_point.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`85140447` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f07",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Second_LO_Coincidence_001/coincidence_point.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Second_LO_Coincidence_001/coincidence_point.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 85140447,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[1].files[5513]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f08"></a>

## f08: coincidence_point.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_TD_Coincidence_001/coincidence_point.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[5539]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_TD_Coincidence_001/coincidence_point.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`87556461` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f08",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_TD_Coincidence_001/coincidence_point.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_TD_Coincidence_001/coincidence_point.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 87556461,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[1].files[5539]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f09"></a>

## f09: recovered_point.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_24h_20261107/Acquisition/Higher_P2_LO_Retained_Recovery_001/recovered_point.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[448]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/Acquisition/Higher_P2_LO_Retained_Recovery_001/recovered_point.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`82558635` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f09",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_24h_20261107/Acquisition/Higher_P2_LO_Retained_Recovery_001/recovered_point.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/Acquisition/Higher_P2_LO_Retained_Recovery_001/recovered_point.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 82558635,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[1].files[448]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f10"></a>

## f10: Conditional_Local_Terminal_Criterion_v3.md

Original v3-relative path: `Audits_v3/Unfired_BG_Guard_20261106/Conditional_Local_Terminal_Criterion_v3.md`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[8].files[0]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Unfired_BG_Guard_20261106/Conditional_Local_Terminal_Criterion_v3.md`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`8947` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f10",
  "old_v3_relative_path": "Audits_v3/Unfired_BG_Guard_20261106/Conditional_Local_Terminal_Criterion_v3.md",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Unfired_BG_Guard_20261106/Conditional_Local_Terminal_Criterion_v3.md"
  },
  "current_external_is_file": true,
  "current_external_bytes": 8947,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[8].files[0]",
  "current_inode_device_size_matches_move_index": true,
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Unfired_BG_Guard_20261106/Conditional_Local_Terminal_Criterion_v3.md",
    "bytes": 8947,
    "sha256": "2412d8fbe856a1a43ff615e1de0ffd3ec40e5f33f731928ca85b253aa4dd4725"
  },
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f11"></a>

## f11: Positive_Margin_Levels_v3.md

Original v3-relative path: `Audits_v3/Unfired_BG_Guard_20261106/Positive_Margin_Levels_v3.md`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[8].files[1]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Unfired_BG_Guard_20261106/Positive_Margin_Levels_v3.md`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`5198` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f11",
  "old_v3_relative_path": "Audits_v3/Unfired_BG_Guard_20261106/Positive_Margin_Levels_v3.md",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Unfired_BG_Guard_20261106/Positive_Margin_Levels_v3.md"
  },
  "current_external_is_file": true,
  "current_external_bytes": 5198,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[8].files[1]",
  "current_inode_device_size_matches_move_index": true,
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Unfired_BG_Guard_20261106/Positive_Margin_Levels_v3.md",
    "bytes": 5198,
    "sha256": "a5c4334794814e238458180613cf7ae96a1009282d7b69a326a0d458a44c4bea"
  },
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f12"></a>

## f12: neighbor_forward_summary_v2.mat

Original v3-relative path: `Audits_v3/Neighbor_BG_Forward_20261106/neighbor_forward_summary_v2.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[12]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Neighbor_BG_Forward_20261106/neighbor_forward_summary_v2.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`612256` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f12",
  "old_v3_relative_path": "Audits_v3/Neighbor_BG_Forward_20261106/neighbor_forward_summary_v2.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/Neighbor_BG_Forward_20261106/neighbor_forward_summary_v2.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 612256,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[1].files[12]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f13"></a>

## f13: BG_positive_margin_all_swing.mat

Original v3-relative path: `Audits_v3/BG_Positive_Margin_All_Swing_20261106/BG_positive_margin_all_swing.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[7].files[1]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/BG_Positive_Margin_All_Swing_20261106/BG_positive_margin_all_swing.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`2691200` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f13",
  "old_v3_relative_path": "Audits_v3/BG_Positive_Margin_All_Swing_20261106/BG_positive_margin_all_swing.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 2,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/BG_Positive_Margin_All_Swing_20261106/BG_positive_margin_all_swing.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 2691200,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[7].files[1]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f14"></a>

## f14: BE_all_swing_features.mat

Original v3-relative path: `Audits_v3/BE_All_Swing_20261106/BE_all_swing_features.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[6].files[1]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/BE_All_Swing_20261106/BE_all_swing_features.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`9875680` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f14",
  "old_v3_relative_path": "Audits_v3/BE_All_Swing_20261106/BE_all_swing_features.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/BE_All_Swing_20261106/BE_all_swing_features.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 9875680,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[6].files[1]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f15"></a>

## f15: scientific_core.mat

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Vertical_Pronk_Native_Conformance_20261108/scientific_core.mat`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Vertical_Pronk_Native_Conformance_20261108/scientific_core.mat`; manifest `files[616]` (one-based row `617`); bytes `385652`; SHA-256 `336db51a439374b6b4b669be9852ac4fe170a377aa014d15f66fcfb8f8d97bae`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Vertical_Pronk_Native_Conformance_20261108/scientific_core.mat`. No basename/proximity substitution or new native verification is implied.

<a id="f16"></a>

## f16: audit.mat

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/PIP_Unit_Direction_Catalog_Review_20261108/audit.mat`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `PIP_Unit_Direction_Catalog_Review_20261108/audit.mat`; manifest `files[478]` (one-based row `479`); bytes `143566`; SHA-256 `dca429165718178c26faa7d195a5683ed841c95d494ab20977a3aea27de55e39`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/PIP_Unit_Direction_Catalog_Review_20261108/audit.mat`. No basename/proximity substitution or new native verification is implied.

<a id="f17"></a>

## f17: audit.mat

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Vertical_Pronk_Derivation_20261108/audit.mat`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Vertical_Pronk_Derivation_20261108/audit.mat`; manifest `files[612]` (one-based row `613`); bytes `4734`; SHA-256 `c5df52e29176b89289f78b8b2fbc753c6ce8842e06f74cd3344fcd12338fac43`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Vertical_Pronk_Derivation_20261108/audit.mat`. No basename/proximity substitution or new native verification is implied.

<a id="f18"></a>

## f18: Standing_Bilateral_Qualified_Observation.md

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Standing_Bilateral_Core_20261109/Standing_Bilateral_Qualified_Observation.md`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Standing_Bilateral_Core_20261109/Standing_Bilateral_Qualified_Observation.md`; manifest `files[571]` (one-based row `572`); bytes `6378`; SHA-256 `053939935ce6b024f97df15e61ad19f559202c45e1c0681ac4adeb2a8b189081`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Standing_Bilateral_Core_20261109/Standing_Bilateral_Qualified_Observation.md`. No basename/proximity substitution or new native verification is implied.

<a id="f19"></a>

## f19: scientific_core.mat

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Standing_Bilateral_Core_20261109/scientific_core.mat`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Standing_Bilateral_Core_20261109/scientific_core.mat`; manifest `files[576]` (one-based row `577`); bytes `1468348`; SHA-256 `ed4e31c5e2451821981bcae69df8e233972a1f0c7243679ce4cdae30fa900f7b`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Standing_Bilateral_Core_20261109/scientific_core.mat`. No basename/proximity substitution or new native verification is implied.

<a id="f20"></a>

## f20: scientific_core.mat

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Standing_Bilateral_PAL_Core_20261109/scientific_core.mat`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Standing_Bilateral_PAL_Core_20261109/scientific_core.mat`; manifest `files[581]` (one-based row `582`); bytes `2837305`; SHA-256 `b95f638448e44db3de142c5629d8b3f76b3049212df1dcb0cebc0235369681e4`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Standing_Bilateral_PAL_Core_20261109/scientific_core.mat`. No basename/proximity substitution or new native verification is implied.

<a id="f21"></a>

## f21: README.md

Original v3-relative path: `Research_v3/PKBounding/Core_Audits/Classified_BG_Five_Scientific_Collection_20261110/README.md`.

**Exact archived container; not a loose original.** [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

Exact member: `Classified_BG_Five_Scientific_Collection_20261110/README.md`; manifest `files[44]` (one-based row `45`); bytes `1538`; SHA-256 `d87905bf7c6e23bbf4a18192bddc2841e09981b060c04df2f1feebe4fb17f117`.

Accepted original-alias input: `Research_v3/PKBounding/Core_Audits/Classified_BG_Five_Scientific_Collection_20261110/README.md`. No basename/proximity substitution or new native verification is implied.

<a id="f22"></a>

## f22: PKSaltationOrderAudit_v3.m

Original v3-relative path: `PKSaltationOrderAudit_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/final-source-hold.json).

Exact installed-index selector: `rows[258]` in `Audits_v3/Store/final-source-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/PKSaltationOrderAudit_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`1983` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f22",
  "old_v3_relative_path": "PKSaltationOrderAudit_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/PKSaltationOrderAudit_v3.m",
    "bytes": 1983,
    "sha256": "25b8472fc5f22cb941eff50467362ea13a0758d1a0cfbc2cbd4ecbb9ccec2f12",
    "device": 16777229,
    "inode": 32965525,
    "mtime_ns": 1793976450733405206
  },
  "current_external_is_file": true,
  "current_external_bytes": 1983,
  "locator_index": "Audits_v3/Store/final-source-hold.json",
  "exact_index_selector": "rows[258]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/PKSaltationOrderAudit_v3.m",
    "bytes": 1983,
    "sha256": "25b8472fc5f22cb941eff50467362ea13a0758d1a0cfbc2cbd4ecbb9ccec2f12"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/PKSaltationOrderAudit_v3.m",
    "bytes": 1983,
    "sha256": "25b8472fc5f22cb941eff50467362ea13a0758d1a0cfbc2cbd4ecbb9ccec2f12"
  }
}
```

<a id="f23"></a>

## f23: FloquetContextOwnershipRegression_v3.m

Original v3-relative path: `Tests_v3/FloquetContextOwnershipRegression_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/scenario-tests-hold.json).

Exact installed-index selector: `rows[19]` in `Audits_v3/Store/scenario-tests-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/scenario-test-sources/Tests_v3/FloquetContextOwnershipRegression_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`5241` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f23",
  "old_v3_relative_path": "Tests_v3/FloquetContextOwnershipRegression_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/scenario-test-sources/Tests_v3/FloquetContextOwnershipRegression_v3.m",
    "bytes": 5241,
    "sha256": "007f425ef2118320408324a5d10caf10523f1ae917bf08523c66cf5e0ab7407a",
    "device": 16777229,
    "inode": 32952098,
    "mtime_ns": 1793967215164716438
  },
  "current_external_is_file": true,
  "current_external_bytes": 5241,
  "locator_index": "Audits_v3/Store/scenario-tests-hold.json",
  "exact_index_selector": "rows[19]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Tests_v3/FloquetContextOwnershipRegression_v3.m",
    "bytes": 5241,
    "sha256": "007f425ef2118320408324a5d10caf10523f1ae917bf08523c66cf5e0ab7407a"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/scenario-test-sources/Tests_v3/FloquetContextOwnershipRegression_v3.m",
    "bytes": 5241,
    "sha256": "007f425ef2118320408324a5d10caf10523f1ae917bf08523c66cf5e0ab7407a"
  }
}
```

<a id="f24"></a>

## f24: FloquetContextOwnershipRegression_v3.mat

Original v3-relative path: `Tests_v3/Evidence/FloquetContextOwnershipRegression_v3.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/tests-evidence-hold.json).

Exact installed-index selector: `rows[40]` in `Audits_v3/Store/tests-evidence-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/tests-evidence/FloquetContextOwnershipRegression_v3.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`74856` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f24",
  "old_v3_relative_path": "Tests_v3/Evidence/FloquetContextOwnershipRegression_v3.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/tests-evidence/FloquetContextOwnershipRegression_v3.mat",
    "bytes": 74856,
    "sha256": "dea434fa3ff8de076406e111986e76de6f48eb910ff615f6eae775e512bcc4a7",
    "device": 16777229,
    "inode": 32952209,
    "mtime_ns": 1793967237392381832
  },
  "current_external_is_file": true,
  "current_external_bytes": 74856,
  "locator_index": "Audits_v3/Store/tests-evidence-hold.json",
  "exact_index_selector": "rows[40]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Tests_v3/Evidence/FloquetContextOwnershipRegression_v3.mat",
    "bytes": 74856,
    "sha256": "dea434fa3ff8de076406e111986e76de6f48eb910ff615f6eae775e512bcc4a7"
  }
}
```

<a id="f25"></a>

## f25: AuditBoundingPhysicalSpectrum_v3.m

Original v3-relative path: `AuditBoundingPhysicalSpectrum_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/final-source-hold.json).

Exact installed-index selector: `rows[40]` in `Audits_v3/Store/final-source-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditBoundingPhysicalSpectrum_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`19910` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f25",
  "old_v3_relative_path": "AuditBoundingPhysicalSpectrum_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditBoundingPhysicalSpectrum_v3.m",
    "bytes": 19910,
    "sha256": "6a2a19b3f2aa2d6b571aea1ed5eaa6ff1185b79a82032567b97b4e1b0735dad9",
    "device": 16777229,
    "inode": 32971739,
    "mtime_ns": 1793981434973604329
  },
  "current_external_is_file": true,
  "current_external_bytes": 19910,
  "locator_index": "Audits_v3/Store/final-source-hold.json",
  "exact_index_selector": "rows[40]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/AuditBoundingPhysicalSpectrum_v3.m",
    "bytes": 19910,
    "sha256": "6a2a19b3f2aa2d6b571aea1ed5eaa6ff1185b79a82032567b97b4e1b0735dad9"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditBoundingPhysicalSpectrum_v3.m",
    "bytes": 19910,
    "sha256": "6a2a19b3f2aa2d6b571aea1ed5eaa6ff1185b79a82032567b97b4e1b0735dad9"
  }
}
```

<a id="f26"></a>

## f26: AuditPKCriticalMultiplicity_v3.m

Original v3-relative path: `AuditPKCriticalMultiplicity_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/final-source-hold.json).

Exact installed-index selector: `rows[69]` in `Audits_v3/Store/final-source-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditPKCriticalMultiplicity_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`5294` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f26",
  "old_v3_relative_path": "AuditPKCriticalMultiplicity_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditPKCriticalMultiplicity_v3.m",
    "bytes": 5294,
    "sha256": "7bc1642e50f6bb840edd3e87926bc5f25323b572cdc1b3933c3ad7f21814f3c6",
    "device": 16777229,
    "inode": 32975802,
    "mtime_ns": 1793982846982965038
  },
  "current_external_is_file": true,
  "current_external_bytes": 5294,
  "locator_index": "Audits_v3/Store/final-source-hold.json",
  "exact_index_selector": "rows[69]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/AuditPKCriticalMultiplicity_v3.m",
    "bytes": 5294,
    "sha256": "7bc1642e50f6bb840edd3e87926bc5f25323b572cdc1b3933c3ad7f21814f3c6"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditPKCriticalMultiplicity_v3.m",
    "bytes": 5294,
    "sha256": "7bc1642e50f6bb840edd3e87926bc5f25323b572cdc1b3933c3ad7f21814f3c6"
  }
}
```

<a id="f27"></a>

## f27: README.md

Original v3-relative path: `Audits_v3/PK_Reset_Mechanism_20261106/README.md`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/closed-audits-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[0].files[1]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/PK_Reset_Mechanism_20261106/README.md`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`3324` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f27",
  "old_v3_relative_path": "Audits_v3/PK_Reset_Mechanism_20261106/README.md",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/PK_Reset_Mechanism_20261106/README.md"
  },
  "current_external_is_file": true,
  "current_external_bytes": 3324,
  "locator_index": "Audits_v3/Store/closed-audits-hold.json",
  "exact_index_selector": "trees[0].files[1]",
  "current_inode_device_size_matches_move_index": true,
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits/PK_Reset_Mechanism_20261106/README.md",
    "bytes": 3324,
    "sha256": "b332b0aafa13ac133e3f50feb5a976e4891d07c2d810af5c0eebffb2e491675a"
  },
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-audits-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f28"></a>

## f28: AuditBoundingReversingHypothesis_v3.m

Original v3-relative path: `AuditBoundingReversingHypothesis_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/final-source-hold.json).

Exact installed-index selector: `rows[41]` in `Audits_v3/Store/final-source-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditBoundingReversingHypothesis_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`8359` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f28",
  "old_v3_relative_path": "AuditBoundingReversingHypothesis_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditBoundingReversingHypothesis_v3.m",
    "bytes": 8359,
    "sha256": "8d181fc979e8ea6497dc9f63e3c107ebcb75f6839d62592fd43a0f0718d03406",
    "device": 16777229,
    "inode": 32984575,
    "mtime_ns": 1793990692807256952
  },
  "current_external_is_file": true,
  "current_external_bytes": 8359,
  "locator_index": "Audits_v3/Store/final-source-hold.json",
  "exact_index_selector": "rows[41]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/AuditBoundingReversingHypothesis_v3.m",
    "bytes": 8359,
    "sha256": "8d181fc979e8ea6497dc9f63e3c107ebcb75f6839d62592fd43a0f0718d03406"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/AuditBoundingReversingHypothesis_v3.m",
    "bytes": 8359,
    "sha256": "8d181fc979e8ea6497dc9f63e3c107ebcb75f6839d62592fd43a0f0718d03406"
  }
}
```

<a id="f29"></a>

## f29: pk_target_001_attempt_0001.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_20261106/Localized_PK_Signed_20261106/pk_target_001_attempt_0001.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[0].files[153]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_20261106/Localized_PK_Signed_20261106/pk_target_001_attempt_0001.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`47094577` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f29",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_20261106/Localized_PK_Signed_20261106/pk_target_001_attempt_0001.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_20261106/Localized_PK_Signed_20261106/pk_target_001_attempt_0001.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 47094577,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[0].files[153]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f30"></a>

## f30: retained_attempt_001.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_20261106/Localized_PK_Signed_Retained_Fast_20261106/retained_attempt_001.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[0].files[174]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_20261106/Localized_PK_Signed_Retained_Fast_20261106/retained_attempt_001.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`48776369` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f30",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_20261106/Localized_PK_Signed_Retained_Fast_20261106/retained_attempt_001.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_20261106/Localized_PK_Signed_Retained_Fast_20261106/retained_attempt_001.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 48776369,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[0].files[174]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f31"></a>

## f31: closed.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_20261106/B_PK_Handoff_Cached180_20261106/closed.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[0].files[0]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_20261106/B_PK_Handoff_Cached180_20261106/closed.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`1805584` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f31",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_20261106/B_PK_Handoff_Cached180_20261106/closed.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_20261106/B_PK_Handoff_Cached180_20261106/closed.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 1805584,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[0].files[0]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f32"></a>

## f32: SampleNativeApexCoverage_v3.m

Original v3-relative path: `SampleNativeApexCoverage_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/final-source-hold.json).

Exact installed-index selector: `rows[493]` in `Audits_v3/Store/final-source-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/SampleNativeApexCoverage_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`16030` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f32",
  "old_v3_relative_path": "SampleNativeApexCoverage_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/SampleNativeApexCoverage_v3.m",
    "bytes": 16030,
    "sha256": "c4ed12f6f6b28a88f30b08dafb7760ce917215e456ceca02c534de2b813f4e2b",
    "device": 16777229,
    "inode": 32982512,
    "mtime_ns": 1793988572678916292
  },
  "current_external_is_file": true,
  "current_external_bytes": 16030,
  "locator_index": "Audits_v3/Store/final-source-hold.json",
  "exact_index_selector": "rows[493]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/SampleNativeApexCoverage_v3.m",
    "bytes": 16030,
    "sha256": "c4ed12f6f6b28a88f30b08dafb7760ce917215e456ceca02c534de2b813f4e2b"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/SampleNativeApexCoverage_v3.m",
    "bytes": 16030,
    "sha256": "c4ed12f6f6b28a88f30b08dafb7760ce917215e456ceca02c534de2b813f4e2b"
  }
}
```

<a id="f33"></a>

## f33: ExampleSharedAdmissionRegression_v3.mat

Original v3-relative path: `Tests_v3/Evidence/ExampleSharedAdmissionRegression_v3.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/tests-evidence-hold.json).

Exact installed-index selector: `rows[4]` in `Audits_v3/Store/tests-evidence-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/tests-evidence/ExampleSharedAdmissionRegression_v3.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`38419956` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f33",
  "old_v3_relative_path": "Tests_v3/Evidence/ExampleSharedAdmissionRegression_v3.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/tests-evidence/ExampleSharedAdmissionRegression_v3.mat",
    "bytes": 38419956,
    "sha256": "7e1078c39e58cc68461c0086dffd0c65fa2d5460da5c1983c03f82258e32a754",
    "device": 16777229,
    "inode": 32982126
  },
  "current_external_is_file": true,
  "current_external_bytes": 38419956,
  "locator_index": "Audits_v3/Store/tests-evidence-hold.json",
  "exact_index_selector": "rows[4]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Tests_v3/Evidence/ExampleSharedAdmissionRegression_v3.mat",
    "bytes": 38419956,
    "sha256": "7e1078c39e58cc68461c0086dffd0c65fa2d5460da5c1983c03f82258e32a754"
  }
}
```

<a id="f34"></a>

## f34: PKAntisymmetricEndpointScreen24h_v3.m

Original v3-relative path: `Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PKAntisymmetricEndpointScreen24h_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[5314]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PKAntisymmetricEndpointScreen24h_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`9563` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f34",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PKAntisymmetricEndpointScreen24h_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PKAntisymmetricEndpointScreen24h_v3.m"
  },
  "current_external_is_file": true,
  "current_external_bytes": 9563,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[1].files[5314]",
  "current_inode_device_size_matches_move_index": true,
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PKAntisymmetricEndpointScreen24h_v3.m",
    "bytes": 9563,
    "sha256": "c2bb32ebca6b39a1cbd465b2b5f34fff9f4802789d85f5e159189881bdee029d"
  },
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f35"></a>

## f35: RunBG1BE1Search24h_v3.m

Original v3-relative path: `RunBG1BE1Search24h_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/final-source-hold.json).

Exact installed-index selector: `rows[465]` in `Audits_v3/Store/final-source-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/RunBG1BE1Search24h_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`14373` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f35",
  "old_v3_relative_path": "RunBG1BE1Search24h_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/RunBG1BE1Search24h_v3.m",
    "bytes": 14373,
    "sha256": "a9f13bd2cef1b715c53f6e31553d68a201107e40f7e34417dee3390640ed00da",
    "device": 16777229,
    "inode": 33024672,
    "mtime_ns": 1794019224176937343
  },
  "current_external_is_file": true,
  "current_external_bytes": 14373,
  "locator_index": "Audits_v3/Store/final-source-hold.json",
  "exact_index_selector": "rows[465]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/RunBG1BE1Search24h_v3.m",
    "bytes": 14373,
    "sha256": "a9f13bd2cef1b715c53f6e31553d68a201107e40f7e34417dee3390640ed00da"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/private-root-helpers/RunBG1BE1Search24h_v3.m",
    "bytes": 14373,
    "sha256": "a9f13bd2cef1b715c53f6e31553d68a201107e40f7e34417dee3390640ed00da"
  }
}
```

<a id="f36"></a>

## f36: PeriodTwo_Long_Four_Positive_Three_Phase_Packet_20261107.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Four_Positive_Three_Phase_Packet_20261107.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[5451]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Four_Positive_Three_Phase_Packet_20261107.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`87256` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f36",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Four_Positive_Three_Phase_Packet_20261107.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/PK_Regularity/PeriodTwo_Long_Four_Positive_Three_Phase_Packet_20261107.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 87256,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[1].files[5451]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f37"></a>

## f37: publication.mat

Original v3-relative path: `Research_v3/PKBounding/Campaign_24h_20261107/Viewing/B1_Strict_Fresh_163_Final_001/publication.mat`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/external-hold.json).

The installed holding index declares the private move-plan source. Exact selector `trees[1].files[6087]` applies to `/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json`, not to a loose raw file or the small summary index. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/Viewing/B1_Strict_Fresh_163_Final_001/publication.mat`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`109040` bytes), with no raw byte-hash or scientific revalidation claim.

The move-plan row does not declare an original SHA; a size/inode locator is not a raw-byte identity proof.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f37",
  "old_v3_relative_path": "Research_v3/PKBounding/Campaign_24h_20261107/Viewing/B1_Strict_Fresh_163_Final_001/publication.mat",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/research/Campaign_24h_20261107/Viewing/B1_Strict_Fresh_163_Final_001/publication.mat"
  },
  "current_external_is_file": true,
  "current_external_bytes": 109040,
  "locator_index": "Audits_v3/Store/external-hold.json",
  "exact_index_selector": "trees[1].files[6087]",
  "current_inode_device_size_matches_move_index": true,
  "exact_plan": "/private/tmp/SLIP_Intermediate_Hold_20261110/closed-research-move-plan.json",
  "original_SHA_not_in_tree_plan": true
}
```

<a id="f38"></a>

## f38: PublicPALLocalityForwardingRegression_v3.m

Original v3-relative path: `Tests_v3/PublicPALLocalityForwardingRegression_v3.m`.

**Historical external hold; clone-custody HOLD.** [Installed holding index](../Audits_v3/Store/scenario-tests-hold.json).

Exact installed-index selector: `rows[33]` in `Audits_v3/Store/scenario-tests-hold.json`. Temporary holding path: `/private/tmp/SLIP_Intermediate_Hold_20261110/scenario-test-sources/Tests_v3/PublicPALLocalityForwardingRegression_v3.m`. Prior intake checked inode/device/size against the move plan; this candidate rechecked only finite-file presence and size (`5639` bytes), with no raw byte-hash or scientific revalidation claim.

Exact original mapping metadata (historical, unchanged):

```json
{
  "id": "f38",
  "old_v3_relative_path": "Tests_v3/PublicPALLocalityForwardingRegression_v3.m",
  "status": "EXTERNAL_HOLD_ONLY_NOT_CLONE",
  "broken_link_occurrences": 1,
  "external": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/scenario-test-sources/Tests_v3/PublicPALLocalityForwardingRegression_v3.m",
    "bytes": 5639,
    "sha256": "967d814bd581746860448d2fc514c62f1e8b00b649a9da8fb9e4a22ba7fb111a",
    "device": 16777229,
    "inode": 33157732,
    "mtime_ns": 1794064185161878036
  },
  "current_external_is_file": true,
  "current_external_bytes": 5639,
  "locator_index": "Audits_v3/Store/scenario-tests-hold.json",
  "exact_index_selector": "rows[33]",
  "current_inode_device_size_matches_move_index": true,
  "original_index_identity": {
    "path": "/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Tests_v3/PublicPALLocalityForwardingRegression_v3.m",
    "bytes": 5639,
    "sha256": "967d814bd581746860448d2fc514c62f1e8b00b649a9da8fb9e4a22ba7fb111a"
  },
  "fresh_plain_file_identity": {
    "path": "/private/tmp/SLIP_Intermediate_Hold_20261110/scenario-test-sources/Tests_v3/PublicPALLocalityForwardingRegression_v3.m",
    "bytes": 5639,
    "sha256": "967d814bd581746860448d2fc514c62f1e8b00b649a9da8fb9e4a22ba7fb111a"
  }
}
```

<a id="f39"></a>

## f39: PublicPALLocalityForwarding_20261107.mat

Original v3-relative path: `Tests_v3/Evidence/PublicPALLocalityForwarding_20261107.mat`.

**Historical result unresolved — HOLD.** No exact retained result location was found in the examined installed indexes or move plans. The separately recorded test/PAL source snapshots are code evidence only and are not this result. A new regression would be a separate authority.

Literal distinction: `{"id":"f39","old_v3_relative_path":"Tests_v3/Evidence/PublicPALLocalityForwarding_20261107.mat","status":"HOLD_NO_EXACT_RETAINED_LOCATION_FOUND","broken_link_occurrences":1,"required_docs_qualifier":"Historical result citation unresolved; do not label an adjacent source snapshot or current test as this result.","separate_known_source_only":["Tests_v3/Evidence/PublicPALLocalityForwarding_20261107.mat.test_source.m.txt","Tests_v3/Evidence/PublicPALLocalityForwarding_20261107.mat.PAL_source.m.txt"],"no_equivalence_inferred":true}`.

<a id="authority-index"></a>

## Complete historical authority index

Exact d01 member `Document_Authority_Locators_20261109/index.json`; manifest `files[176]`; bytes `58956`; SHA-256 `007ffe7b42cbf65a3e320743af8eddec384b3f52a6fcc61da69b51bd96a7fffa`. Use the [manifest](../Audits_v3/Store/d01/manifest.json) and [reader protocol](../Audits_v3/Store/d01/README.md), with original alias `Research_v3/PKBounding/Core_Audits/Document_Authority_Locators_20261109/index.json`. The index contains all 41 complete authority rows and original scope flags; no selected-value digest is a raw-MAT container SHA.

<a id="authority-core-01"></a>

## Complete selected-authority core 1

Original alias `/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Research_v3/PKBounding/Core_Audits/Selected_Scientific_Authorities_20261109/scientific_core.mat`. Exact archived member `Selected_Scientific_Authorities_20261109/scientific_core.mat`; manifest `files[562]`; bytes `7008855`; SHA-256 `f8341b5a2f2c89eb910fb44789ac2b0f3c2fe718ad09d4495302599339c9c6e4`. [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

After exact container restoration, use the literal MATLAB member in the [authority view](Retained_Authorities_v3.md). Selected-value C1 and original raw-container SHA remain separate identities. No MAT was opened here.

<a id="authority-core-02"></a>

## Complete selected-authority core 2

Original alias `/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Research_v3/PKBounding/Core_Audits/Supplement_Scientific_Authorities_20261109/scientific_core.mat`. Exact archived member `Supplement_Scientific_Authorities_20261109/scientific_core.mat`; manifest `files[583]`; bytes `2467986`; SHA-256 `a98e681b39e6d46c7b1b5497e09d618af23b6ea401d25c95107566692f614045`. [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

After exact container restoration, use the literal MATLAB member in the [authority view](Retained_Authorities_v3.md). Selected-value C1 and original raw-container SHA remain separate identities. No MAT was opened here.

<a id="authority-core-03"></a>

## Complete selected-authority core 3

Original alias `/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped_v3/Research_v3/PKBounding/Core_Audits/Theory_Matrix_Authorities_20261108/scientific_core.mat`. Exact archived member `Theory_Matrix_Authorities_20261108/scientific_core.mat`; manifest `files[598]`; bytes `3202930`; SHA-256 `e491ee178c6b5f3eedd7ef79fd01636806f633de1f8e5952a8d5308c4e0cc41a`. [Manifest](../Audits_v3/Store/d01/manifest.json) / [reader protocol](../Audits_v3/Store/d01/README.md).

After exact container restoration, use the literal MATLAB member in the [authority view](Retained_Authorities_v3.md). Selected-value C1 and original raw-container SHA remain separate identities. No MAT was opened here.


<a id="figures-manifest"></a>

## Saved-figure source manifest

The TeX short identifier `Core_Audits/Current_P1_Figures_20261109/manifest.mat` denotes the exact historical alias `Research_v3/PKBounding/Core_Audits/Current_P1_Figures_20261109/manifest.mat`. Its declared d01 member is `Current_P1_Figures_20261109/manifest.mat`, manifest `files[170]` (one-based row `171`), bytes `26247`, SHA-256 `a7bfa417b0853214f093475ee8a162257f95c4df33d1b070ac289cd5cf332c9d`. [Manifest](../Audits_v3/Store/d01/manifest.json) / [archive reader protocol](../Audits_v3/Store/d01/README.md). This is exact byte custody, not a loose file, regenerated figure or new scientific audit. The three figure PNG links in the TeX remain at their actual current saved-image locations.
