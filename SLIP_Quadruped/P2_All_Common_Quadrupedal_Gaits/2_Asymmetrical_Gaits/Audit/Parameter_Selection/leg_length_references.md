# Leg length of animals and legged robots

The model's fourth parameter `ll` is the resting leg length divided by the
torso length, hip to shoulder (`Quadrupedal_ZeroFun_v2`: "l/L"). This note
collects the same ratio for animals and robots (2026-12-03), to judge
`ll` = 0.65 (P1) against 0.70. Numbers with their definitions:
`leg_length_references.csv`.

| Subject | Leg / body length | Measured as | Source |
|---|---|---|---|
| Dogs, 4 breeds | 0.79–0.97 (fore legs 0.72–0.92, hind legs 0.86–1.01; mean 0.86) | limb length standing / shoulder to hip | [1] Table 2 |
| Cats, 9 species from domestic cat to tiger | 0.55–0.68, mean 0.63 (fore legs 0.45–0.61, hind legs 0.63–0.80); legs fully extended 0.79–0.96, mean 0.87 | height of the shoulder and hip joint at footfall, walking / shoulder to hip | [11] Tables 1 and 6 |
| Thoroughbred horse | 1.39 | joint to toe, mean of fore and hind / shoulder to hip | [12], values of a model, taken there from another paper |
| Greyhounds, 6 | 0.74 (0.70–0.79) | hip to ground / base of neck to base of tail | [2] Table 1 |
| Cheetahs, 9 | 0.76 (0.67–0.83) | the same | [2] Table 1 |
| MIT Mini Cheetah, Cheetah 3 | 0.76, 0.75 | running body height / hip to hip | [3] |
| ANYmal C | 0.69 | body height target / hip to hip | [4], [5] |
| Unitree A1, Go2 | 0.69, 0.65 (0.80, 0.79 in the default pose) | body height target / hip to hip | [5], [6], [7] |
| Robots with the leg fully extended | 0.88–1.15 | thigh + shank / hip to hip | [3], [4], [6] |
| Earlier models | 1 | by definition | [8] (torso = resting leg length), [9] (limb = inter-limb spacing) |

The body length of [2] runs from neck to tail and is longer than shoulder to
hip, so those two ratios are low estimates of the model's `ll`. A robot's body
height is its leg length while it walks or runs with bent knees; this is the
counterpart of the model's resting length, not the fully extended leg.

The cats' ratios are computed here from the two tables. A height at footfall is
a low estimate of the model's `ll`, because the leg is inclined when it lands
(at 25–30 degrees the leg is 10–15 % longer than the height), and the sum of the
limb segments is a high one, because the limb never extends fully. A cat's `ll` is
therefore about 0.65–0.75. The ratio does not depend on the size of the cat: limb
length is proportional to the shoulder-hip distance (slopes 1.06 and 1.00 in [11]).

What it says:

* The families differ: **cats 0.65–0.75, dogs 0.8–0.95, horses above 1, running
  robots 0.65–0.80.**
* **0.65 and 0.70 are both values of a cat or of a robot** (domestic cat, cougar,
  lion and tiger 0.65–0.66, cheetah 0.68, ANYmal and Unitree 0.65–0.69).
* Neither is a dog's. A dog needs 0.80 or more. At J 0.85 the tree keeps its
  structure only up to 0.75 (`margins_10_20_0p85_ll0p65.csv`); 0.80 passes for
  J 0.95–1.04 (`screening.csv`).
* Below 0.65 only the fore legs and the smaller-legged cats (ocelot, leopard) are
  found, above 1 only the horse.
* The pitch inertia is a separate matter: dogs and horses have a Murphy number
  near 0.8 [9], i.e. I/(m L^2) with L half the shoulder-hip distance, which is
  J = 0.2 in this model. J = 0.85 is about four times that (J = 2: ten times).
  J cannot be lowered that far without losing C1 (its order is broken for
  J <= 0.5, build plan 1.7). Measured in leg lengths, the inertia of P1 is
  0.85/0.65^2 = 2.0 m l^2, the value used in [8]; at `ll` 0.70 it is 1.73.

Not found or not readable: the species table S1 of [9], the trunk lengths of
Herr, Huang & McMahon (2002, six mammals from chipmunk to horse), and the
shoulder-to-hip distances and limb segments of the tetrapod data set of the
Nature Communications paper [10] (in its data files, not downloaded).

Sources

1. Polet & Bertram 2019, PLoS Comput. Biol. 15(11): e1007444, doi 10.1371/journal.pcbi.1007444.
2. Hudson, Corr & Wilson 2012, J. Exp. Biol. 215: 2425, doi 10.1242/jeb.066720.
3. MIT Cheetah-Software: `common/include/Dynamics/MiniCheetah.h`, `Cheetah3.h`, `user/MIT_Controller/Controllers/convexMPC/ConvexMPCLocomotion.cpp` (github.com/mit-biomimetics/Cheetah-Software).
4. ANYbotics `anymal_c_simple_description/urdf/anymal.urdf` (github.com/ANYbotics/anymal_c_simple_description).
5. legged_gym, `envs/anymal_c`, `envs/a1` (github.com/leggedrobotics/legged_gym).
6. Unitree `unitree_ros`, `robots/a1_description`, `go2_description`, `xacro/const.xacro` (github.com/unitreerobotics/unitree_ros).
7. `unitree_rl_gym`, `legged_gym/envs/go2/go2_config.py` (github.com/unitreerobotics/unitree_rl_gym).
8. Ding & Gan 2024, IEEE RA-L 9(5): 4782, arXiv 2303.04857.
9. Polet 2021, J. Exp. Biol. 224: jeb228296 (preprint bioRxiv 2020.04.24.060509).
10. "Body size, shape and ecology in tetrapods", Nature Communications 2022, doi 10.1038/s41467-022-32028-2; data doi 10.17638/datacat.liverpool.ac.uk/1733.
11. Day & Jayne 2007, J. Exp. Biol. 210: 642, doi 10.1242/jeb.02703.
12. Yamada et al. 2022, Front. Bioeng. Biotechnol. 10: 825157, doi 10.3389/fbioe.2022.825157 (body dimensions from Grossi & Canals 2010, not read).
