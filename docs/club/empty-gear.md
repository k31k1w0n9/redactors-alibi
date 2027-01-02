# Clothes and gear with nobody in them (2 January 2027)

Keiki: "And why the equipments in hales cabinet looks fake like cartoon".

**Why it looked fake:** the jacket in the locker was the body of a fencer without the fencer: round chest, waist, arms away from the body. The mask floated on the tip of its bib. Seams were drawn lines. The locker was pure black inside.

## Real things I looked at
- **American jacket of the 1990s, hanging**: Triplette, women's cotton duck, "Made in USA" (ebay.com item 880254833098, front and back). It hangs flat. The shoulders are sharp where it is held, the collar falls open to the front, the sleeves hang straight down and flat, small soft creases over the chest, the front goes down to a point, the seams are double rows of stitches in the colour of the cloth.
- **Canvas jacket of the 1930s** (ebay.com item 206799624522): yellow, darkest at the collar.
- **Twelve old masks** (ebay.com search "vintage fencing mask used white bib", for example items 377631460699 and 137602738290): a mask stands on its soft bib and pushes it together, the wire is dull, the black edge is grey where hands hold it, the bib is cream.
- **An empty jacket laid flat** (etsy.com 4434235735): an empty sleeve makes flat corners at the elbow.
- **Not found:** a photo of an open fencing locker of 2005.

## How it is made
- `tools/club/people/py/hang.py`: a club jacket, zip open at the neck, really falls over a wooden hanger in Blender's cloth. Nobody is inside.
- `tools/club/people/py/tidy.py`: the fall left torn-looking cuffs, a broken collar corner and a crumpled hem. Real open edges are sewn double: the cuffs end flat and even now, the collar is one clean line from the zip to its corner, the hem keeps only its big waves. Check these edges at 5 times the size.
- `tools/club/people/py/empty_mask.py`: the mask leans back 11 degrees, its chin is 4 cm above the shelf, and the bib bends on the shelf under it. The rubber strap hangs loose.
- `tools/club/people/py/empty.py`: thickness, seams, the yellow collar, grey cuffs, shadow in the folds.
- `tools/club/people/py/glove.py`, `slack()`: the two gloves on the bench looked like full hands. Now the upper side sinks in and has old folds.
- `scenes/club/people/still_cloth.gdshader`: a weave that you see only from near, seams that lie in the cloth.
- In the locker the cloth is old cream, with more small folds, and the light of the room comes in only from the front (`cloth_in_a_locker()` in `club_parts.gd`). Without that the jacket looked flat and blue in the real game.
- Light: one weak light from the side, only while the locker is open. It has soft shadows. It is one more light with a shadow, for these few seconds. I could not measure its cost on a real graphics card.
- Lesson: my first close pictures used a camera without the air of the club (`hall.air`), so they looked better than the real game. Always check the picture that the player really sees.
- Check in `tests/test_club_visit.gd`: `nobody is in your locker` (flat jacket, hanger, mask touches the shelf, light only when open).
- Not in the game yet, but repaired too: a mask on a hook (`empty_bib_hook`), the teacher's leather jacket (now on a hanger).
