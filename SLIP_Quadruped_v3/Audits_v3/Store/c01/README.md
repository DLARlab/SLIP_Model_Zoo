# Historical C1 byte bank

The eight archive parts (376,302,424 bytes) are stored persistently outside this repository at `/Users/nanyoujiayu/Documents/SLIP_Model_Zoo_External/20261110/c01`. All sixteen original files kept their exact bytes, SHA-256, device/inode and modification times during the move. `external-location.json` records the current location and full chain to the earlier temporary holding receipt. No scientific container was reserialized.

The repository retains the original manifest, successful MATLAB byte-audit, actual closure and adoption records. Use the unchanged `ResolveRetainedTreeArtifact_v3` reader with the external bank's `manifest.json` and all eight adjacent parts, restoring into a fresh short external cache. The repository alone does not contain these parts. Keep or back up the persistent external folder as required by the chosen retention policy.

`git-blob-locations.json` also records 136 exact byte matches in pinned Git commit `d1fb20250dda84d4a8d2042cecfe24d7e698d12f`, plus one explicit empty untracked lock. No Git history was changed and no automatic Git restore backend was added. A shallow clone missing that commit must not assume those blobs are available.

Current compact C1 results, P1/P2, v2 and the D01/D02 banks remain inside the repository.
