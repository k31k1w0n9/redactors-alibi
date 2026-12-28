# Masks in the club: what a real one looks like, and what we built

Keiki, Dec 27: "Mask still looks weird, doesn't looks like Leon Paul's, even the others like hale doesn't looked like fencing masks", and about the special back with plate and straps: "Use it just move the year to the 2000s should be fine right". The story's year is 2005. The game never shows a year, a brand or a logo.

## What I saw on photos of real masks (front, side and back, two of them from Leon Paul)
- The front is one tall egg of steel wire. It bulges far forward. It is wider at the top than at the chin
- The wire is a net with small square holes. From near you see each wire. From far away it is a calm grey that you can look through. Behind it you see only a soft shape
- A thick black edge runs around the net in one upright plane
- Behind the edge a band of the same wire goes back over the head and down to the ears
- The bib is soft and thick, sewn in rows. It starts at the ears and lies on the jacket
- At the back of a normal mask: one tongue of bent metal in white cloth, and a wide strap
- At the back of the special Leon Paul one (in the shops since 2004): a plate with straps. It holds the head without the tongue

No photo is in the game or in the repo. The list of the pages was not kept, so look again before anybody quotes this.

## What we built (tools/club/people/py/masks.py, our own shapes)
| | Club mask (Hale, the other member, the wall, the lockers) | Sterling's own mask |
|---|---|---|
| Wire | Grey steel | Dark blue, a little darker than the club's |
| Edge | Black | Dark blue |
| Bib | White, a smooth piece at the side, old | Clean white with soft rows |
| Back | Tongue and wide strap | Plate and straps |

- The net is drawn by scenes/club/people/mask_wire.gdshaderinc. It fades to a calm grey when it is far away, so it never flickers
- Behind the wire there is only a dark, soft shape. Nobody can say who it is. Keep it that way: Hale's face is never shown, and on Tuesday somebody else wore Sterling's mask

## Beside picture 01 (the picture is 1344 points wide)
| | Mean miss of our line | Biggest miss |
|---|---|---|
| Hale's mask from behind | 1.5 points | 5.6, at the strap in the neck |
| Sterling's mask from the front | 1.6 points | 3.9, at the bottom of the bib |

In our picture Sterling stands a little further away. So her line was made 5 % bigger before it was laid on the picture. Hale's line has the same size.

## Second round, 27 December (after "Better but still can be refined after u do some research")

Pages looked at (more lines follow when I look at them):

- https://fencing.net/guides/use-of-the-french-grip-in-epee/ : text only. The thumb almost touches the inside of the guard. So the fist sits in the bowl, not behind it.
- FIE Swordplay: the App Store pages for Singapore and Ireland say "The page you're looking for can't be found". No picture seen there.

- https://allstar.de/en/inox-fie-epee-mask/amid-l : four big photos of a normal épée mask (no brand goes into our game). From the front it is an egg with a point at the chin, 0.73 as wide as it is high, widest a little above the middle. One soft fold runs down the middle of the net. You see each wire: dull black, about 2.7 mm from wire to wire, with small broken points of light and no big shine. Behind the net a dark cushion frames the face, and in the middle there is a lighter window. There is no thick round edge: a flat band of black cloth, about 3 cm wide, lies behind the net, and then the net goes on to the back. Small round metal buttons at the ear.
  The bib is one flat, thick white cloth. It is wider than the mask, hangs about 8 cm below the chin and ends in a soft point. It has only a few thin sewn lines: one down the middle, two that run around, and a thin hem. No rolls.
- https://www.leonpaul.com/the-ultimate-club-mask.html : text only. The net of their club mask is plain steel on the outside (more light) and sprayed on the inside. So a club mask may look light grey.
- https://commons.wikimedia.org/wiki/File:France_v_Pologne_EMS-EQ_2013_Fencing_WCH_t175522.jpg : two épée fencers in one attack, from behind and from the side. From far away the net is one dull dark grey, the bib is only a small white corner, the names are straight in one row high on the back, and the blade is a thin dark line that you hardly see.
- FIE Swordplay, once more: the App Store page for Australia can't be found either, and two searches show only App Store pages. So I have not seen the game, and nothing here comes from it.

### What we changed after it (tools/club/people/py/masks.py, scenes/club/people/mask_wire.gdshaderinc)
- **Wire:** dull now. Every wire goes over the next one and then under it, so the light breaks into small points. No big shine any more. The club mask has plain light steel in front, Sterling's is dark blue.
- **Shape:** a small point at the chin, and one soft fold down the middle.
- **Edge:** the thick round edge is gone. Behind the net lies one flat band of black cloth, 3 cm wide (Sterling: dark blue). The line around the net is thin.
- **Inside:** a dark cushion frames a softer, lighter window with the shape of a face. It is the same shape for everybody, so nobody can say who it is.
- **Bib:** one flat, thick cloth, wider than the mask, with a soft point. Sewn lines: one down the middle, two around, one hem. No rolls.
- **Back of the club mask:** the tongue is thinner, and its end lies under the strap.
- **On the jackets:** the collar has one clean, even edge. The name is sewn on in one flat row, so the letters don't bend with the cloth.

Different from picture 01 on purpose: the net shows single wires from near (picture 01 is only a soft grey there), and our wire is bluer on Sterling.

