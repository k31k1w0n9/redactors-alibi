# The score sheet of a fencing round (2 January 2027)

Keiki: "Fencing points remark should be like a grid table and using V for who wins who and numbers for the lost person". About the day: "And it won't write tonight when the other page wrote the day of the week (Tuesday)".

## What a real sheet looks like, and where I read it
- **Keiki's two photos** (club sheets, no year on them). Sheet 1: Club, Fencer, No., 1 to 10, V, HS, HR, I, PL. Sheet 2: Club, Name, #, 1 to 8, V, TS, TR, Ind, Pl. The own box is black. The winner has a V, the loser has the touches.
- **American club guide, 2000 to 2001**: Sam Signorelli, SwordPlay Fencing Studio, Burbank, "A guide to beginner competition in the USFA" (oocities.org/fencinghq/tutorials-firsttournament.html, page ©2001). Everybody fences everybody in the pool once, to 5 touches. It says "indicators ((Ind) the difference between touches scored (TS) and received (TR))". More fights won = better place, then the higher indicator, then more touches scored. The picture of the sheet on that page is gone.
- **Rules from 1997 on**: the fencing FAQ of rec.sport.fencing, version 5.46, November 2002 (groups.google.com/g/rec.sport.fencing/c/s2vR-_xk6zY): "Following pools, fencers are sorted by V/M, HS-HR, HS. (1997)". HS and HR are the same things as TS and TR.
- **How the referee writes it**: Refereeing Handbook 0.91 (fencingarchive.com, no date): "For a defeat, simply record the number of touches scored." TS is added along the row, TR down the column. All Ind together must be zero. This handbook writes V5, and its own list of things to fix says "use V instead of V5".
- **Scoresheet Basics** (fencer.com): V, TS, TR, Ind, Pl, and the same sums.
- **Wright State University, Fencing Intermediate Guide** (no date): "normally if a fencer won with five points a "V" (for victory) is written down instead of a 5."

## What I could not prove
- I found no picture of an American sheet that is surely from 2003 to 2005. The columns fit 2001 and today, so 2005 is safe.
- I could not open the text of the American rule books of 2003 and 2005 myself (only the catalog pages). The story page read t.30 and t.33 of September 2005.

## What the game does
- `scenes/club/club_book.gd`: left Tuesday, October 11 (Rowe, Sterling, Renn, Varga, numbers from `story/tuesday-score-sheet.md`), right Wednesday, October 12 (Sterling and Hale, with the player's real result).
- The program adds up V, TS, TR, Ind and Pl itself, so they always fit. `tests/test_club_visit.gd` has a check for it (`the score sheet`).
- One small help in his hand: "V = won".
- If the time is over before 5 touches, the winner gets V with the number beside it, like V3. Only a win with 5 is a bare V. The Wright State guide and the handbook above both point to this, but neither shows a picture of it.
- The note under the grid names the fight, "9:00 PM, Varga and Sterling". "Her attacks: 0" is the biggest thing on the page, with two lines under it.
- Two pairs are empty (Rowe and Sterling, Renn and Varga). Clean paper, nothing points at them, every row has exactly one.
- No logo, no name of a maker, no printed form: he draws the grid into his own book with a ruler.
- Other written things with "tonight": only Victor's note to Hale, "I will call you tonight." There is no day beside it, so it stays. Spoken lines stay too.
