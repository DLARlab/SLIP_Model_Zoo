# J 2 traces (2026-12-06)

Scratch scripts that traced C2 at (10, 20, 2, 1) with the build's continuation rules, before J 2 was rebuilt in
the build's format (plan §1.7m, Phase 10.8). They were run from the repository root with the four code folders and
`Tree_Build` on the path. Outputs (`.mat`) were written to a temporary folder and are not kept; `logs/` has the text
output of each run.

| Script | What it does | Log |
|---|---|---|
| `j2bg2.m` | continues the stored J 2 BG2 below its push boundary with pulling allowed, down to zero speed | `j2bg2.txt` |
| `j2bip2.m` | continues BIP at J 2 past the end of its pushing arc and through the orbit where BG2 reaches zero speed | `j2bip2.txt` |
| `j2trace.m` | follows an old J 2 C2 branch both ways (pulling allowed, no negative speed) and reports crossings and where each end lies | `tr_*.txt` |
| `j2z.m` | locates the zero-speed ends of the traces against BG2, BIP and PIP | `j2z.txt` |
| `j2prof.m` | profiles the HG2_L and FG2 traces against BG2 after their last split crossing | `j2prof.txt` |
| `j2fg3.m` | where FG3's fore split vanishes, and how FN2 and the old FG3 relate to the traced loop | `j2fg3.txt` |
| `j2data.m` | seed formats of the reference set and retraction data of the J 2 traces | `j2data.txt` |
| `j2seeds.m` | writes `candidate_orbits_10_20_2.mat` | `j2seeds.txt` |
| `apexcut.m`, `regimes.m` | apexes per orbit and the section regime per branch (the G/E question of §1.7m) | — |
