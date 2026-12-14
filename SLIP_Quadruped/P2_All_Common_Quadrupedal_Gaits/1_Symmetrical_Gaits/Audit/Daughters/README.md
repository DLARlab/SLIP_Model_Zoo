# Phase 5a notes: daughters of the symmetrical branches (2026-12-08 to 2026-12-09)

Outputs, per set (`../../<set>/`):
- Floquet records in `S0/_Floquet/`, `S1/_Floquet/`; rays in `S0/_Rays/`, `S1/_Rays/`;
- one record per parent in `_logs/daughters/<S0|S1>_<stem>_daughters.mat`, and the build log `_logs/daughters_<set>.log`;
- the edge table `symmetrical_daughter_edges.csv`: 23, 22, 21 and 57 rows at sets 1 to 4.

The VS5 report for all four sets is `CheckSymDaughters_phase5a.txt` (log `logs/p5a_check_all.txt`). Hand-check
scripts are in `code/`, their output in `logs/`. Sets: 1 = (10, 20, 0.85, 0.65), 2 = (10, 20, 0.85, 0.70),
3 = (10, 20, 1, 0.80), 4 = (10, 20, 2, 1). "Speed" is the mean speed unless dx (apex speed) is named.

## How it was run

1. `BuildSymDaughters(<set>)` (Codex, brief in `briefs/`) on every computed `S0/`, `S1/` branch, with the options of
   the plan (Radius 0.02, 60 ray steps, `search` rules, MatchTolerance 1e-3, SwapPlaneTrials 24). Two sets at a time,
   single-threaded (`logs/p5a_set1.txt` … `p5a_set4.txt`).
2. Run times, much longer than the plan's estimate of about an hour per set:
   - sets 1, 2, 3: about 2.1 h, 1.6 h and 4.0 h;
   - set 4 without the pace in place: about 4.8 h. Its pace in place took a further 12.8 h (step 3).
3. **Set 4 pace in place.** Its apex height runs from 1.000 to 5.213 (T up to 13.1). At sets 1 to 3 the pace in place
   only reaches about 2.27 ll.
   - First run: the spectrum of column 720 of 725 hung for about 1 h 50 min while the MATLAB footprint grew to
     about 82 GB on a 48 GB machine. Killed. Columns 716 to 719 were already rejected ("Timing equations not
     solved"), so columns 720 to 725 lie past the solvable end of the branch.
   - Second run (Indices 1:719): the spectra finished, 709 of 719 accepted, with 40 distinct +1 column pairs. The
     first crossing (apex height 5.1) was still switching after 12 min, which projects to about 10 h. Killed.
   - Third run (`logs/p5a_set4_pcip2.txt`): Indices 183:719, apex height ≤ 2.3 = 2.3 ll, the range the other sets
     cover. That is 537 columns and 26 crossing records at 23 column pairs; it took 12.8 h, at about 0.9 GB when sampled.
   - **Not searched:** columns 1 to 182 (apex height 2.3 to 5.2, the pace in place with long flights), which hold
     18 +1 column pairs at apex height 2.25 to 5.14 (`logs/p5a_pcip_range.txt`).
4. **A wider radius was tried and dropped.** Set 1's pace in place was rerun at Radius 0.05, because its two moving
   rays stay undecided (step "Hand checks").
   - The rays went 2.4 times further in speed (dx 0.149 instead of 0.062). The signature would still travel only
     about 0.002 to 0.004, against the 0.01 that certification needs.
   - The run was killed by the watchdog at 14 GB while continuing the ray from crossing 97–98 (`logs/p5a_wide.txt`).
   - The set 1 pace in place was then rerun at 0.02 (200 s, `logs/p5a_restore1.txt`). Its ray files and record
     agree again, and its part of the report is identical to the first pass.
5. **Memory runaways.** Two map or continuation evaluations grew without bound (82 GB and 14 GB). The cause is not
   found; it is probably an event or ODE loop in the shared map code, which this study does not change. Since then
   every job runs under `code/watchdog.sh`, which kills a MATLAB batch job above 12 GB (`logs/watchdog.txt`).
6. `CheckSymDaughters` on the four sets took 16 min. Its sets 1–3 sections are identical to the first pass
   (`logs/CheckSymDaughters_sets123_first_pass.txt`).

## VS5 verdict

VS5 does not pass: 6 items fail across the four sets. All 6 are diagnosed below; none is a bug of the check code, so no
Codex fix round was used for them. Everything else passes:
- every parent's spectra are current and complete;
- every other crossing is refined or bracketed and switched;
- every certified ray is re-matched within 1e-9 of its record;
- every edge table holds every parent's rows.

**The expected set 4 pace crossings are found and certified on the tölt:**
- columns 107–108, speed 0.7506 (target 0.752 ± 0.02), refined (g 6.6e-9), two rays on TL;
- columns 152–155, speed 2.1813 (target 2.172 ± 0.02), bracket (g 1.2e-6), two rays on TL.

| Set | Failing item | Diagnosis |
|---|---|---|
| 1 | TL crossing [173 176], evaluation failed | The clean record [174 175] (0.99966 → 1.00048, dx 0.987) is the tölt side of the pace/tölt point, certified from the pace side at dx 0.988. |
| 2 | TL crossing [175 178], evaluation failed | The same, [176 177] (0.99900 → 1.00052, dx 0.955); pace side certified at 0.958. |
| 3 | PC crossing [35 36], no critical direction (σ 0.676, 0.034, 6e-10) | A real pair collides and turns complex (1.56 ± 0.27i at column 37). Mode tracking reads a +1 crossing; refinement correctly finds no +1 kernel. Not a branch point. |
| 3 | PC crossing [150 153], evaluation failed | The high-speed pace/tölt point (clean record [151 152], 0.99872 → 1.00079, dx 2.19). Supported, not certified: the stored tölt passes the pace columns at swap-invariant feature distance 0.022–0.033 (TL columns 440/441, dx 2.19), as at sets 1 and 2, where the edge is certified (0.007–0.037; `code/p5a_pctl.m`). |
| 4 | PCIP crossing 13 [354 355], bracket with g −3.8e-4 | A triple crossing: a single multiplier (1.00401 → 0.98715) and a double one (0.99614 → 1.00919) cross in the same columns. Crossing 14 at the same columns is refined, with a critical space of dimension 4 and 8 rays, so it covers this one. |
| 4 | PCIP ray `APCIPE2` of crossing 2 is stale | Its file was overwritten by crossing 3's ray (next section). |

## Shared-code flaw: rays of two crossings in one column pair overwrite each other

`BranchDaughters_Quadruped_v2` identifies a ray file by (parent, columns, ray number) (`ExistingRayFile`). When two
+1 records fall in the same column pair, the second record's ray k finds the first record's ray k file. Its seeds
differ, so it is recomputed and saved over it. The first record, and the edge rows written from it, then point at the
second record's rays.
- This happened only at set 4 pace in place:
  - [195 196], crossings 2 and 3, 5 rays each: all five files now hold crossing 3's rays;
  - [601 602], crossings 24 and 25: `PCIP-W` and `PCIP-W_dup2` hold crossing 25's rays; `_dup3` and `_dup4`
    are crossing 24's.
- At sets 1 to 3 no column pair holds two records with rays.
- Little is lost here:
  - Each pair refines to points 2e-5 apart in energy, with the same 3-dimensional critical space, so the rays are
    near copies.
  - Their statuses differ only because these in-place rays stay 6e-4 to 2.4e-3 from the pace in place, either side
    of the 1e-3 tolerance.
- Fix, in shared code (not changed here): add the crossing index or mode to the ray identity, or merge the records of
  one column pair before switching.

## Hand checks

**Rejected runs** (`logs/p5a_hand4.txt`; sets 1–3 in `logs/p5a_hand.txt`). None hides an evident +1 crossing.
- Most are the rest ends of the in-place branches (apex height → ll), where the duty goes to 1 and the derivatives
  disagree. These are APCIPE1 and ATRIPG1 columns 43–50 and APCIPG1 and ATRIPE1 columns 55–61 at set 4, and the
  like at sets 1 to 3.
- Set 4 PC columns 72–78 (dx 0.38–0.43, PC-W): timing equations not solved, then derivatives disagree, which looks
  like a grazing touchdown. The real multiplier nearest 1 goes 0.92 → 0.44 across the gap.
- Set 4 TL columns 76–102 (27 columns, dx 0.51–0.72, TL-W): "start apex not transverse" (the top of the hop falls
  in stance, ddy ≈ 0), then derivatives disagree. This is a problem of the section, not of the dynamics. The
  multiplier nearest 1 goes 0.64 → 0.84.
- Set 4 PCIP columns 711–719: the walking end at apex height 1.62–1.64, next to the columns where the first run hung.

**Crossings with no ray** (unresolved):
- set 4 TL [1 2], the tölt's low-speed end (dx 0.32): a multiplier comes down from 1.33 through 1, then meets
  another and turns complex at column 3;
- pace in place: set 1 [127 128] (1.053 → 0.967), set 2 [124 125] (1.008 → 0.996), set 4 [592 593] (0.98877 →
  1.00046, apex 0.0004 above rest). These are clean single crossings, but no branch was found;
- set 3 TL [34 35] (dx 0.11), in a region of complex pairs.

**Pace in place → moving pace** (`code/p5a_pipc.m`, `code/p5a_pip3m.m`). At every set the pace multiplier of the
pace in place crosses 1 twice, close together. One crossing is the junction with the stored moving pace PC; the other
starts a second moving pace that is not stored.
- Sets 1 and 2: the multiplier dips to 0.9915 / 0.9948 between the two crossings, at columns 67–68 and 72–73 (set 1)
  and 71–72 and 76–77 (set 2).
  - The rays at 72–73 and 76–77 lie on the stored PC (TR image): the check gives a median of 4e-8 and 2.5e-8, and
    the distance to the PC curve in swap-invariant features is 1.5e-5 and 1.9e-5. They stay undecided only because
    they travel 0.0009–0.0016 (certification needs 0.01). **Certified by hand.**
  - The rays at 67–68 and 71–72 also move (dx up to 0.062 / 0.073), but at a lower apex height. They are 0.043 from
    the PC curve: a second moving pace.
- Set 3: the two crossings almost merge (the multiplier dips only to 0.99988, columns 89–91).
  - The junction with PC (PCIP column 89/90, apex 0.952, T 2.288, which is PC's zero-speed end) is not recorded as
    a crossing (1.00000 → 0.99999).
  - The recorded crossing [91 92] gives the second moving pace (apex 0.962 → 0.937 as speed rises to 0.10; 0.0088 from
    the PC curve).
  - The builder marked that ray and the one from [104 105] (apex 1.17–1.19, speed up to 0.13) as returning to the
    parent, although they move: within 1e-3, the signature does not tell a slow moving orbit from the orbit in place.
  - So the PCIP → PC edge at set 3 rests on Phase 4 (VS4: PC's zero-speed end on the pace in place within 1.6e-5).
- Set 4: certified by the builder. The ray at [672 673] (apex 1.10) lies on TR (fore swap) at 4.4e-8 while the
  speed rises to 0.31, and 5.6e-6 from the PC curve.
- Set 4 also sends moving paces from the pace in place at other heights. None lies on the stored PC (feature
  distance 2.8–8.9); all are undecided except one, which is new:
  - crossings [224 225] and [230 231] (apex 1.97 / 1.93, speed up to 0.57);
  - [294 295] and [308 309] (1.57 / 1.51, up to 0.22);
  - [407 408] (1.21, up to 0.42, new);
  - [514 515] and [534 535] (1.05 / 1.03, up to 0.19).

**Multiple crossings.** Set 4 pace in place has 9 column pairs whose critical space has dimension 2 to 4. Its
multipliers come in equal pairs (for example 0.95588 / 0.95587 at column 194), which its extra symmetry produces, so
a double multiplier crosses 1 with a single one. One crossing then sends several branches of different symmetry. Of
its 44 undecided rays, 38 stay in place, and 36 of these travel less than 0.005.

## Edges

Certified (dx at the refined crossing; mean speed in brackets where it differs):

| Edge | Set 1 | Set 2 | Set 3 | Set 4 |
|---|---|---|---|---|
| PC → TL, low speed | 0.988 (TL_hind) | 0.958 | 0.904 (TL, TL_hind) | 0.777 (0.751) |
| PC → TL, high speed | 2.170 | 2.190 | 2.19, supported by geometry | 2.202 (2.181) |
| APC1 → C1_GG1, C1_GE1 (asymmetrical) | 5.32 | 5.23 | 5.09 | 4.94 |
| PCIP → PC (as TR) | by hand | by hand | Phase 4 only | certified, apex 1.10 |

New daughters (no stored branch within 1e-3):
- **Moving:**
  - PC → APC0 at dx 0.639 / 0.708 (sets 1, 2; nearest TR at 0.06–0.07);
  - PC → APC2 at dx 1.807 (set 4; nearest PC at 0.026);
  - TL → GG0 at 0.213 (set 3, a closed loop);
  - TL → GE0 at 0.821 and TL → GG0 at 0.842 (set 4; nearest TL_hind at 0.07);
  - PCIP → PC at apex 1.21 (set 4);
  - the second moving pace above (undecided or marked as the parent).
- **In place:**
  - from the couplet families (APCIP*/ATRIP*): GE1 and GG1 daughters and new same-label branches at every set
    (15, 15, 16 and 9 edge rows at sets 1 to 4). Some coincide, for example set 1 APCIPG1_dup2 and ATRIPE1_dup2
    columns 7–8, which give the same daughter;
  - from the pace in place: PCIP-W (set 1 at energy 1.52, set 4 just above rest); APCIP0, APCIPG0, APCIPE2,
    APCIPG2, GIPN2, GIPG2 and GIPE2 at set 4.

## Open for Phase 5b

1. Continue the moving daughters to full branches: APC0, APC2, GE0, GG0, the second moving pace (all sets) and the
   set 4 moving paces at other heights. Do they join the stored pace or tölt, or the asymmetrical tree?
2. The in-place daughters: group them by symmetry before continuing any, since many are images or copies.
3. Set 4 pace in place above apex height 2.3 (columns 1–182), if the long-flight paces matter.
4. Shared code (for the asymmetrical session, not changed here): the ray identity flaw; the parent test that keeps
   slow moving rays; the memory runaways.

## Phase 5b.1: the rays sorted (2026-12-09)

Code (Codex): `Sym_Build/SpeedSignature.m` (the `OrbitSignature` rows plus the mean speed, per image),
`Sym_Build/SortSymRays.m` (one call per set) and the check `Sym_Build/CheckRayGroups.m` (VS5b.1). Brief
`briefs/brief_phase5b1.md`, one fix round `briefs/fix_phase5b1_r1.md`.

Outputs, per set: `symmetrical_ray_groups.csv` (one row per ray: group, status, action, seed, label, class, speed,
travel, nearest branch and image); `_logs/ray_groups_<set>.mat`; signature cache `_logs/signatures/`.

- Run times: 562, 472, 498 and 1,080 s at sets 1 to 4 (logs `logs/p5b1_set*_first.txt`).
- VS5b.1 passes at all four sets: `CheckRayGroups_phase5b1.txt` (33 s, from the cache).
- Fix round 1: the brief asked that the two rays of each crossing fall in one group. That holds only where the
  crossing breaks a symmetry. It failed, correctly, at the APC1 crossing (GE1, GG1: two daughters) and at the tölt
  crossings of the pace (two halves of TL, certified on TL both). The rule now uses 5a's own grouping. The report
  also lists every crossing with the groups of its rays.
- Groups to continue: 17 moving, 31 in place (plan §4, Phase 5b, has the table). Seeds per set:
  `../../<set>/symmetrical_ray_groups.csv`, rows with `seed` = 1 and action `continue` or `extend`.
- Set 4's pace in place crosses +1 at 26 column pairs (39 critical entries). Most come in pairs a few columns apart
  (195/202, 266/273, 354/360, 467/471, 600/601), where a complex pair meets +1 and leaves
  (`code/p5b_pcip4.m`, `logs/p5b_pcip4.txt`). They are real, not noise; the short in-place rays there are expected
  to bridge the two columns of a pair.

### For the asymmetrical session

48 groups are listed only. They are asymmetrical daughters (GE1, GG1, GIP…, GN2) of the in-place couplets and of set
4's pace in place that stay in place or creep (|speed| ≤ 0.023). None lies within 0.018 of an asymmetrical ray. They
are the rows with action `list` in each set's `symmetrical_ray_groups.csv`.

## Phase 5b.2: the daughters continued (2026-12-09 to 2026-12-12)

Code (Codex): `Sym_Build/BuildDaughterBranch.m` (one call per set) and the check `Sym_Build/CheckDaughterBranches.m`
(VS5b.2). Brief `briefs/brief_phase5b2.md`; three fix rounds `briefs/fix_phase5b2_r1.md` to `_r3.md` (all used).
Build version `5b2-r3`.

How it was run: `BuildDaughterBranch(<set>, "all")`, then `CheckDaughterBranches(<set>)`, one single-threaded MATLAB
job per set. The round 1 and round 2 outputs were moved out of the set folders first, so every set was rebuilt clean
with the round 3 code. Logs: `logs/p5b2_set{1,2,3,4}_r3.txt`.

Outputs, per set: the new branches in `S0/` and `S1/` (with their images), `symmetrical_daughter_branches.csv` (one
row per group: status, columns, end, landing, label runs, speed and energy range, polish rejections, class exits,
junction, unconfirmed closures), `_logs/daughter_branches_<set>.mat`, and the raw and piece files in
`_logs/daughters_5b/` (`_raw`, `_exit<k>`, `_junction<k>`).

- VS5b.2 passes at all four sets.
- The 86 stored branches (md5) are unchanged. The shared code is unchanged by this session.
- No 5b.2 branch at any set lands on or crosses C0, C1 or C2.

### Sets 1 to 3

| Set | Group | Branch | Columns | End | Notes |
|---|---|---|---|---|---|
| 1 | g15 | PCIP-W | 150 | full stance | |
| 1 | g13 | PC-W | 1031 | height | 275 columns of PC-W, then 756 of PC; speed up to 18.0 |
| 1 | g1 | ATRIP1 | 585 | numerical | |
| 1 | g2 | ATRIPE1_dup4 | 396 | numerical | |
| 1 | g16 | APC0 | 486 | lands on PC-W, column 486 (2.8e-5) | class exit at column 313 into GN0/GE0; one unconfirmed closure (0.050) |
| 2 | g13 | PC-W | 1013 | height | speed up to 19.6 |
| 2 | g1 | APCIPE1_dup4 | 579 | numerical | |
| 2 | g2 | APCIPE1_dup6 | 376 | numerical | 143 columns of APCIPE1, then 233 of APCIP1 |
| 2 | g15 | APC0 | 399 | lands on PC-W, column 399 (6.4e-5) | |
| 3 | g16 | PC-W | 1120 | height | speed up to 22.9; one-column APC2 label at 900; chart break after 214 |
| 3 | g17 | PC-W_dup2 | 362 | time limit (3 h) | polish rejections from column 159 |
| 3 | g1 | ATRIPG1_dup3 | 572 | numerical | |
| 3 | g2 | ATRIPE1 | 446 | numerical | |
| 3 | g19 | GG0 | 42 | junction at column 43 into TL-W | seed of the second tölt family in `g19_..._junction1.mat` |

### Set 4

34 groups: 33 built, 1 contained in another branch (g37, within 8.3e-4 of PCIP_dup10). Total build time 45 h (161,285 s).

| Groups | Branches | Columns | Ends | Notes |
|---|---|---|---|---|
| g27 | PCIP-W | 360 | numerical | |
| g28 to g40 | PCIP_dup2 to _dup13 (12 families) | 1115 to 2415 | 4 height, 5 numerical, 4 time limit | in place; distinct families (apex height and period differ); g36 has a one-column GIPG2 label (speed 5.8e-7) |
| g41 to g47 | PC_dup2 to _dup8 (7 families) | 280 to 1247 | 3 height, 3 numerical, 1 landing | moving paces born on the pace in place; speeds up to 10.2; g41 leaves into APC2 at column 175; g42 lands on PC_dup2 |
| g1 to g11 | APCIP0, APCIPG2 (3), APCIPE2 (5), ATRIP1 | 348 to 1026 | numerical | in-place couplets; the APCIP2 seeds turn into APCIPE2 or APCIPG2 within 7 to 60 columns |
| g48 | APC2 | 2500 | column limit | a closed loop of about 690 columns, run 3.6 times (below) |
| g49 | GE0 | 188 | lands on ATR2_hind (the APC2 loop), column 188 (7.2e-4) | seeded on the tölt, column 136 |
| g51 | GG0 | 236 | lands on GE0_hind, column 236 (2.6e-5) | seeded on the tölt, column 155 |

The APC2 loop: seeded on the pace (PC, column 145), it passes through APC2, APC1 and APC0 and comes back. Column 690
lies within 2e-4 (signature) of column 5 (`code/p5b2_loop.m`, `logs/p5b2_set4_apc2_loop.txt`). The builder tests a
closure only when the solver reports a closed component. The solver did not report one here, so the loop ran to the
column limit. VS5b.2 does not test for missed closures, so it passes. This is a gap in the plan, not in the code. The
daughter search on APC2 uses columns 1 to 690 only.

### Daughter searches on the new branches (Phase 5a code), sets 1 to 3

| Set | Parent | Crossings | Rays | Certified | New | Failures |
|---|---|---|---|---|---|---|
| 1 | PC-W | 3 | 4 | 2 | 2 | |
| 1 | APC0 | 1 | 2 | 0 | 2 | |
| 1 | PCIP-W | 3 | 6 | 0 | 6 | |
| 1 | ATRIP1 | 5 | 8 | 0 | 8 | |
| 1 | ATRIPE1_dup4 | 4 | 8 | 0 | 8 | |
| 2 | PC-W | 3 | 4 | 2 | 2 | |
| 2 | APC0 | 2 | 4 | 0 | 4 | |
| 2 | APCIPE1_dup4 | 5 | 4 | 0 | 4 | 1 |
| 2 | APCIPE1_dup6 | 4 | 4 | 0 | 4 | |
| 3 | PC-W | 3 | 4 | 0 | 4 | 1 |
| 3 | PC-W_dup2 | 3 | 4 | 0 | 4 | |
| 3 | ATRIPG1_dup3 | 5 | 10 | 0 | 10 | |
| 3 | ATRIPE1 | 4 | 8 | 0 | 8 | |
| 3 | GG0 | (record only, for VS5) | | | | |

- The PC-W rays at its first crossing are certified on APC0: APC0 links PC and PC-W.
- PC-W's third crossing (speed about 8) gives new GN2, GE2 and GG2 rays.
- APC0 gives a new GN0 ray. The in-place couplets give many in-place GG1, GE1 and GN1 rays.
- Old 5a records listed rays as "new" that now lie on 5b.2 branches built from them (24 VS5 failures). The 16
  parents concerned were searched again with `Reuse` (spectra and rays kept, only the matching redone, about 140 s
  each). None is stale now.

VS5 at sets 1 to 3 now fails only on six crossings that could not be switched:

| Set | Parent | Columns | Diagnosis |
|---|---|---|---|
| 1 | TL | 173 to 176 | known from 5a |
| 2 | TL | 175 to 178 | known from 5a |
| 3 | PC | 35 to 36 | known from 5a: a complex pair, no critical direction |
| 3 | PC | 150 to 153 | known from 5a: the fast pace-to-tölt point |
| 2 | APCIPE1_dup4 | 528 to 529 | real: one multiplier goes 0.99862 to 1.00122 (mode 5); neighbouring columns fail the timing equations; the branch ends numerically soon after |
| 3 | PC-W | 146 to 147 | real: a real multiplier falls smoothly 1.86 (column 138) to 0.90 (column 151); columns 140, 148 and 149 fail "start apex not transverse" (ddy from -1.4e-3 to -8.9e-3), so it is not switched |

Hand checks: `code/p5b2_hand.m`. Reports: `logs/CheckSymDaughters_sets123_first_pass.txt` (before the refresh) and
`CheckSymDaughters_phase5b2_sets123.txt` (after).

### Daughter searches on the new branches, set 4

Run on GE0, GG0, APC2 (columns 1 to 690), the 7 moving pace families and the 10 in-place couplets in one job
(`code/p5b2_set4_search.m`, `logs/p5a_set4_new.txt`; 26.3 h). Reports: `CheckDaughterBranches_phase5b2.txt` (VS5b.2,
all four sets pass) and `CheckSymDaughters_phase5b2.txt` (VS5, all four sets; verdict below).

| Parents | Crossings | Rays | New | Undecided | Failures |
|---|---|---|---|---|---|
| GE0 | 1 | 0 | 0 | 0 | 1 (columns 131/132) |
| GG0 | 0 | 0 | 0 | 0 | 0 |
| APC2 (one lap) | 2 | 0 | 0 | 0 | 2 (334/335, 485/486) |
| PC_dup2 to _dup8 | 17 | 24 | 22 | 2 | 3 (PC_dup3 253/254, PC_dup5 381/382, PC_dup6 one of 359/360, 494/495) |
| ATRIP1, APCIP0, APCIPG2 (3), APCIPE2 (5) | 52 | 54 | 37 | 17 | 0 |

- Edges (one per daughter, in `../../10_20_2/symmetrical_daughter_edges.csv`): the moving pace families give tölt
  daughters (TL-A, 8), couplets (APC2, 5) and asymmetrical daughters (GE2, GG2, GN2, one each), at speeds 2 to 6. The pace-to-tölt crossing found on the stored pace in 5a recurs on each new family.
- The in-place couplets give only in-place daughters: GE2 (12), GG2 (7), GN1 (5), GN2 (1), couplets in place
  (APCIPE2, APCIPG2; 23) and one pace in place.
- The six failures are folds in energy, not branch points. At each one the energy has its extremum at the flagged
  column pair, and one real multiplier passes through +1 there. For the five switching items, refinement finds a
  kernel of M − I of dimension 1 (the second singular value is 0.005 to 0.16), as expected at a fold; at APC2 334/335
  the multiplier touches 1 and turns back, so the refinement sees no sign change. Speed also turns within a few
  columns (`code/p5b2_hand4.m`, `code/p5b2_fold4.m`; logs of the same names):

| Parent | Columns | Energy at the fold | Multiplier | VS5 item |
|---|---|---|---|---|
| GE0 | 131/132 | minimum 1.07540 | 1.0124 → 0.9073 (falls 1.41 → 0.49 over 126–137) | switching |
| APC2 | 334/335 | minimum 1.41351 (column 335) | 1.1053 → 0.9953 → 1.0115 (touches 1 and turns back) | refinement [333 336] |
| APC2 | 485/486 | minimum 1.37330 | 1.0211 → 0.9556 (falls 1.34 → 0.73 over 481–490) | switching |
| PC_dup3 | 253/254 | maximum 11.11287 | 1.0438 → 0.9496 (it comes back above 1 at 256/257, a branch point with two APC2 rays) | switching |
| PC_dup5 | 381/382 | maximum 14.22295 | 1.3396 → 0.7129 (only column 381 has a multiplier above 1) | switching |
| PC_dup6 | 359/360 | maximum 22.01657 | 1.0856 → 0.8921 | switching |

  The two new failures at sets 2 and 3 are not folds: energy is monotone through them (`code/p5b2_fold23.m`).

### VS5 verdict (5b.2)

The first VS5 run after the set 4 searches also listed 19 stale rays on five old set 4 parents. Each one was recorded
as new or undecided but now lies on a 5b.2 branch. Their records were refreshed with `Reuse` and the parents' 5a
options (`logs/p5b2_refresh4.txt`, 2026-12-13):

| Parent | Seconds | Certified before → after | Stale before → after |
|---|---|---|---|
| APCIPG1 | 1,444 | 0 → 1 | 1 → 0 |
| ATRIPE1 | 1,719 | 0 → 2 | 2 → 0 |
| PC | 928 | 4 → 6 | 2 → 0 |
| TL | 919 | 0 → 4 | 4 → 0 |
| PCIP (columns 183–719) | 2,911 | 1 → 10 | 10 → 1 |

- The PCIP refresh must keep the record's `Indices` 183:719. Two first tries left the option out, so the spectrum of
  column 720 ran again. It hangs and its memory grows without bound (first try killed by the system, second by the
  12 GB watchdog at 13.6 GB). The log keeps both.
- PCIP now has 44 daughter rows (41 in 5a) and the same one failure, crossing 13 [354 355].

VS5 (`CheckSymDaughters_phase5b2.txt`, 2,654 s) does not pass, with 28 failing items. All are diagnosed. Everything
else passes, at all four sets.

| Sets | Items | Diagnosis |
|---|---|---|
| 1 to 3 | 6 | The four 5a items (VS5 verdict above) and the two non-fold items of 5b.2 (set 2 APCIPE1_dup4 columns 528–529 and set 3 PC-W columns 146–147, which VS5 brackets as [527 530] and [145 148]; diagnosis table above). |
| 4 | 13 missing | PCIP-W and PCIP_dup2 to _dup13 have no search record (open below). |
| 4 | 6 | The energy folds of the table above (5 switching, 1 refinement). |
| 4 | 1 | PCIP crossing 13 [354 355], the triple crossing of 5a. |
| 4 | 2 | The ray-file flaw (section above), at both column pairs that hold two crossings. PCIP ray 4 of crossing 2 [195 196] (certified to ATRIPG2_hind at 9e-10) re-matches at 7.8e-4. Ray 55 of crossing 24 [601 602] (new) is now at distance 0 from PCIP_dup2. In both, the file holds the later crossing's ray, and that ray (9 of crossing 3; 59 of crossing 25, certified to PCIP_dup2) re-matches as recorded. |

### New gait structure (5b.2)

- A second tölt family, TL-W, at set 3. GG0 (seeded on the tölt) reaches it at a junction after 42 columns.
- Walking paces PC-W at sets 1 to 3, born on the pace in place. They reach speeds of 18 to 23 before the height limit.
- APC0 joins the pace and PC-W at sets 1 and 2 (both ends on known branches).
- At set 1, APC0 leaves its class at column 313 into GN0/GE0, an asymmetrical branch (piece
  `g16_APC0_10_20_0p85_ll0p65_exit1.mat`).
- At set 4, the pace in place has 12 more in-place families and 7 moving pace families. The tölt's GE0 and GG0 both
  end on the closed APC2 loop or its images.

### Open after 5b.2

- Set 4's 13 in-place pace families (PCIP-W and PCIP_dup2 to _dup13, about 22,000 columns) are not searched. VS5
  lists them as parents without a record. Whether to search them waits on the user.
- The closure test should not depend on the solver's own stop. A direct test (the last segment within 1e-3 of the
  branch's own polyline, run every column after 30) would have stopped APC2 at column 690.
- Time limits: set 3 PC-W_dup2 and four set 4 in-place pace families stopped at 3 h.
- The ray-file flaw in `BranchDaughters_Quadruped_v2` (shared code) now shows in two VS5 rows at set 4. A fix
  needs the parent session's agreement.
- Any rerun of a search must reuse the record's options, `Indices` above all.
