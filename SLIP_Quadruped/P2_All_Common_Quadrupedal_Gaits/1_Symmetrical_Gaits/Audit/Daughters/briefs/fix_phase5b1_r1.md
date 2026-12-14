--resume --wait

Fix round 1 for slice 5b.1. Change only `P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Sym_Build/CheckRayGroups.m`. `SortSymRays.m` and `SpeedSignature.m` stay as they are.

Context: the code was run at all four sets. `SortSymRays` behaves as specified, and every check passes except rule (c), the pair rule. That rule came from my brief and is wrong.
- The two rays of a crossing are the same daughter only where the crossing breaks a symmetry (the rays are then images of each other).
- At other crossings they are two different daughters. Example: `S1/_Rays/GE1_<set>.mat` and `GG1_<set>.mat` of the APC1 crossing land on the asymmetrical `C1_GE1` and `C1_GG1`.
- Or they are the two halves of one daughter branch, leaving the junction in opposite directions. Example: `S1/_Rays/TL-A_<set>.mat` and `TL-A_<set>_dup2.mat` of a pace crossing, both certified on `S1/TL_<set>.mat`. These two do not lie on each other, so they are rightly in different groups.

FIXES:
1. `CheckRayGroups.m`, function `CheckPairs` (rule c): replace the rule with one that uses what Phase 5a itself decided.
   - In 5a (`MatchRay` in `3_Numerical_Search/2_Floquet_Algorithm/BranchDaughters_Quadruped_v2.m`), a ray with status 'new' has an empty `match`.
     - Its `median_distance` is the distance to the nearest stored branch (> MatchTolerance) when it starts a new group of its crossing.
     - It is the distance to an earlier ray of the same crossing (<= MatchTolerance) when 5a put it in that earlier ray's group.
   - New rule: for every 5a ray entry with status 'new', empty match and median_distance <= 1e-3 (5a grouped it with an earlier ray of the same crossing), FAIL unless both hold:
     - at least one earlier ray entry of the same record and crossing (lower ray index, a different file) is in the same 5b group;
     - or the 5b status of this row or of every such earlier row is 'undecided' or 'missing' (exempt: undecided rows stand alone by design).
   - Use the record's own MatchTolerance if it is stored in `options` (field MatchTolerance), else 1e-3.
   - Report (no FAIL) for every crossing of every record: the crossing columns and index, the number of ray entries, and the 5b groups they fall in, with each group's status and match, for example `PC 93-94 #2 | 2 rays | groups 21 (certified TL), 22 (certified TL)`. Put this list under a heading `Crossings` in the set's section.
2. Keep every other rule and output as it is.

CONSTRAINTS: only `CheckRayGroups.m` changes. No other file. Don't commit, push, stash or create branches. You cannot run MATLAB; read the code carefully.

REPORT BACK: what you changed (function names and the new rule as implemented) and anything you were unsure about.
