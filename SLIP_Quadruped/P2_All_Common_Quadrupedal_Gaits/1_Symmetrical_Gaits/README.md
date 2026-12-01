# Symmetrical gaits

A gait is symmetrical (Hildebrand) when, in the hind pair and in the fore pair,
the right leg's touchdown and liftoff follow the left leg's by exactly half a
stride. `Gait_Identification` tests this on the event timings, on the circle,
within 1e-8 of a stride.

Abbreviations are unchanged from the earlier code:

| Abbreviation | Gait |
|---|---|
| `PC` | pace: ipsilateral legs (left pair, right pair) move together |
| `TR` | trot: diagonal legs move together |
| `TL` | tölt and other lateral-sequence gaits |
| `-W`, `-A` | walking (`PC`, `TR`: not exactly two flight phases; `TL`: more than two legs on the ground at a time), ambling (`TL`: two) |

No stored solution of project 2 is symmetrical yet: the closest one has a leg
pair 1.7e-4 of a stride away from half a stride. The folder is empty for now.
Branches are saved as `<abbr>_<kl>_<ks>_<J_pitch>.mat` (`BranchFileName`), as all
newly computed branches; symmetrical gaits have no continuum prefix.
