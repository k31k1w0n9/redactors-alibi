# Light and shadow in the fencing club

Made on 28 December 2026, after Keiki said about the film of a whole bout: **"A bit no lighting and shadowing like original"**. "Original" is read as Keiki's picture 01 (`look/keiki-pictures-dec-26/01_fencing-club-hall.jpg`).

## 1. The plan in five lines

1. **What Keiki said:** the hall has too little light and shadow beside picture 01. In picture 01 you see (1) beams in the air from every window, (2) long slanted light patches on wall, floor and strip, (3) long soft shadows of the people and the table, (4) white clothes with a light side and a dark side, (5) wood panels with light edges and dark grooves, warm brown wood, (6) a metal strip that gives back the windows.
2. **What was looked at first:** part 2 and 3 of this page.
3. **What changes, what stays:** only light, shadow and the colours of wood and metal. Bodies, clothes, gear, badges, masks, Mr. Varga's head, light box, camera, moves, hits and signs stay.
4. **What else it touches:** the whole Wednesday evening in the club uses the same hall (talks, lockers, back door). Each of these places was looked at (30 pictures). City Hall is not touched.
5. **What Keiki would probably point out:** beams that look like foggy sheets, dirty spots in the white clothes, shadows that point another way than the beams. So everything comes from ONE moon, with one direction, and has no grain.

## 2. What is real: the moon on that evening

- The club visit is Wednesday, 12 October 2005. The moon was past its first quarter (10 October) and before the full moon (17 October), about 70 of 100 parts lit. Pages: [theskylive.com, 12 October 2005](https://theskylive.com/moon/2005-10-12), and a moon table for October 2005 on almanac.com.
- Worked out for New York: at 8 PM the moon stands 28 degrees high in the south southeast, at 9 PM 29 degrees in the south, at 10 PM 28 degrees in the south southwest. So a low, slanted light through tall windows for the whole visit is right. In the game it is 30 degrees high.
- The story says nothing about rain on Wednesday, so a clear sky is allowed.
- Can you see beams of moonlight? Yes, when the air holds dust or fine water, and best near the full moon: [atoptics.co.uk, lunar rays](https://atoptics.co.uk/blog/lunar-rays). In a real room they are much weaker than in our picture. Keiki's picture 01 is a drawn night, so ours is stronger than real too.
- Is moonlight blue? Not really: it is warm grey, close to an old lamp. The eye sees weak light as blue, and films made it a habit: [premiumbeat.com, why moonlight is blue in films](https://www.premiumbeat.com/blog/why-color-grade-moonlight-blue/). So blue is a choice of style, as in picture 01.
- Moonlight in a building makes deep, quiet shadows: [a night photo by moonlight from 2010](https://gdanmitchell.com/?p=6249).

## 3. What good pictures, films and games do

**Real hall with beams.** Grand Central in New York, about 1930 ([picture on Wikipedia](https://en.wikipedia.org/wiki/File:Grand_Central_rays_of_sunlight.jpg)). All beams run the same way. Each beam has thin dark lines from the bars of the window. It is strongest at the window and gets weaker below. It ends in a bright patch on the floor with a clear edge. People in front of it are dark.

**Films.**
- [redsharknews.com, light through windows](https://www.redsharknews.com/tutorials/item/5864-lighting-through-windows-is-an-essential-art-to-learn): a little haze in the air makes the beam. People in front of it stand out. The edge of the light moves over a person who walks.
- [A talk with the cameraman Stephen Murphy about night rooms](https://pro.sony/ue_US/insight/cinematography-tips/scene-deconstruction-stephen-murphy): keep the light weak, let the windows do the work.
- [theasc.com, lighting a set](https://theasc.com/articles/lighting-a-set): at night there is little light in the shadows, so they stay dark. As few lamps as possible.

**Games that look drawn.**
- Dishonored, rooms ([80.lv](https://80.lv/articles/dishonored-interiors-lighting-props)): the window is the main light, and only the window light makes shadows.
- [Creating a sense of magical realism (gamedeveloper.com)](https://gamedeveloper.com/art/creating-a-sense-of-magical-realism-through-in-game-lighting): blue nights, a few islands of light, strong contrast.
- [Elsinore, walking in a painting](https://gamedeveloper.com/programming/walking-in-a-painting-interior-daytime-lighting-in-elsinore): painted light shapes on wall and floor.
- [Disco Elysium, page about light](https://discoelysium.com/devblog/2016/02/02/shedding-light): one stronger direction, and shadows near the windows.
- [Team Fortress 2, paper from Valve](https://www.cs.princeton.edu/courses/archive/fall07/cos597B/papers/mitchell-team-fortress.pdf): "Shadows go to cool, not black." The step from light to dark is short and clear. The dark side keeps its form. Fine detail is left out.
- [Season](https://www.unrealengine.com/en-US/tech-blog/creating-the-illustrative-look-of-season-using-unreal-engine): each thing has one light colour and one shadow colour, like an illustrator does it. Strong main light, weak sky light, so the shadows get clear.
- Also read, not used: a gymnasium photo (lostcollective.com), only soft daylight. [Basic light for games, part 1](https://gamedeveloper.com/art/basic-illumination-for-games-part-1-applying-art-concepts-on-interactive-media).

**What we take from it:** one light from outside, few big shapes, a clear light side and dark side, cool shadows that are not black, no dots.

## 4. How it is made, and why this way

- **What Godot has:** a real fog with light in it. The Godot page itself says that moving things can leave "ghosting" trails, thin parts can flicker when the camera moves, and there can be stripes ("banding") ([page of Godot 4.3, the same text family as 4.8](https://docs.godotengine.org/de/4.3/_sources/tutorials/3d/volumetric_fog.rst.txt)). A fencer moves fast, so this is not used.
- **What others do:** [NVIDIA's talk of 2016](https://developer.download.nvidia.com/gameworks/events/GDC2016/Fast%20Flexible%20Physically-Based%20Volumetric%20Light%20Scattering%20-%20Notes.pdf) and [maximeheckel.com](https://blog.maximeheckel.com/posts/shaping-light-volumetric-lighting-with-post-processing-and-raymarching/) walk through the air in small steps. Too few steps make stripes, and grain hides them. Keiki wants no grain.
- **What we do:** our windows are simple shapes, so the length of the look through each beam can be worked out exactly. No steps, no stripes, no grain, nothing that flickers. File `scenes/club/club_beam.gdshader`.
- **Light patches:** the same windows, thrown on wall, floor, strip and people (`club_patch.gdshaderinc`). The further from the window, the softer the edge.
- **Long shadows:** 15 simple round pieces follow the bones of each person. Unreal does the same ([capsule shadows](https://dev.epicgames.com/documentation/en-us/unreal-engine/capsule-shadows-overview-in-unreal-engine): very cheap on its test machine), and so did [The Last of Us](https://history.siggraph.org/learning/lighting-technology-of-the-last-of-us-by-iwanicki) (only the short text was read). Also for the table, the light box and the bench (`club_shade.gdshaderinc`, `club_shade.gd`).
- **People:** light from the windows on one side, a cool dark side, soft darker folds, and brighter when they stand in a patch (`people/person_light.gdshaderinc`).
- **Wood:** every panel has a light upper edge and a dark groove, warm brown at the bench (`club_wall_light.gdshader`).
- **The wall with the windows is the darkest wall.** Real light comes through it and not onto it. So the beams stand out in front of it, as in picture 01 (`window_wall` in `club_wall_light.gdshader`).
- **Who is the brightest?** In black and white the two fencers must be brighter than the strip and the windows, as in picture 01. That's why the strip got darker and the clothes a little brighter at the end.
- **Strip:** dull metal that gives back the windows softly (`club_strip.gdshader`).
- **One direction for all of it:** `WAY` in `club_patch.gdshaderinc` and in `club_hall.gd`. A test (`_check_the_light` in `tests/test_club_bout.gd`) fails if the numbers are not the same, if the moon is not about 29 degrees high, or if a shadow does not start at the foot.

## 5. What it costs

Measured here, drawn without a graphics card, picture size 1344 x 756. Only the difference counts, not the time itself.

| Setting | All | Without beams | Without long shadows |
| --- | --- | --- | --- |
| High | 2619 ms | 2570 ms (beams = 2 of 100) | 2584 ms (shadows = 1 of 100) |
| Low | 1041 ms | 1017 ms (beams = 2 of 100) | not measured |

- Low gets a simpler beam (one size of each window, not three) and long shadows only for the two people nearest to the strip.
- **Not known:** FPS on Keiki's laptop. It was never measured in the club.

## 6. What was checked

- Picture 12 beside picture 01 in colour and in black and white, normal size and 5 times the size. No grain, no steps, no stripes in the beams, also with the contrast turned up three times.
- The film: 1,592 pictures of the bout and 193 from the side. The light of five places in the hall was measured from picture to picture: it moves only with the camera (on average 0.1 of 255 or less up and down), so nothing flickers. The shadows follow the feet, a fencer gets brighter in a patch, and both lamps stay clear.
- The whole evening in the club: 30 pictures, from the lockers to the back door. The new light fits in all of them.
- How busy: picture 01 = 7.0, picture 11 = 6.2, picture 12 = 6.7. The goal for quiet rooms is 4.8 or lower. That is not reached, and picture 01 itself doesn't reach it.
- Mean light (0 to 255): picture 01 = 68, picture 11 = 65, picture 12 = 72. Ours is a bit brighter, because the first window is bigger in our view.
- Times were measured before the last colour changes. These changes cost nothing extra.

## 7. What is still different from picture 01

- The lamp box, the masks, the shoes and the jackets follow the real rules of 2005, not the picture.
- Our strip has its real lines, and its last two metres are darker, as the rules ask.
- The bodies: folds are softer than in picture 01, and they still move a bit stiffly. That is its own task now.
- Hale's jacket is a bit warmer than Sterling's, because it is an old club jacket. That was planned.
- In picture 01 the light doesn't have one real direction everywhere. Ours has one, so some patches lie in other places.

## 8. Picture 13: three points after picture 12

1. **Floor.** The light on the wood was orange and too bright. The moon is cool, so the lit wood now takes the colour of the moon and only a little of the brown (`patch_cool`, `patch_colour` in `club_floor.gdshader`). It is darker (`patch` 1.9, was 4.0) and its ends are softer (`patch_soft`). The wood outside the light stays warm brown.

| Red, green, blue on the floor light | Place 1 | Place 2 |
| --- | --- | --- |
| Picture 01 | 107, 106, 111 | 116, 105, 100 |
| Picture 12 | 146, 127, 118 | not measured |
| Picture 13 | 117, 114, 118 | 113, 108, 111 |

2. **Hale's sword.** The moment is a real attack from the game now, with arm and blade forward. The blade was drawn thinner than a real one. The rules: at most 24 mm wide at its widest place (m.16), the end at least 4 mm (m.20), the point is a cylinder of 8 mm (m.19). No rule asks for tape or colour on the end of an épée, so there is none. Source: [British material rules 2005-06, the same rule numbers as the world rules](https://www.fencingarchive.com/bfarulebooks/BFA%202005-06%20Material.pdf). The steel is lighter and catches the moon on one side (`shine` in `thin_line.gdshader`).
3. **Bench.** Three boards, each in its own brown, with dark gaps, light edges and a dark underside (`plank` in `club_shapes.gd`).

Found while looking at the film from near: a dark spot at the inside of the sword elbow when the arm hangs down after "Halte!". The folds of the bent arm stayed dark on a nearly straight arm. The sleeve now changes halfway to the folds of a standing person.

Measured: how busy 6.4 (picture 01 = 7.0, picture 12 = 6.7, goal for quiet rooms 4.8, not reached). Mean light 72 (picture 01 = 68). The new parts cost nothing that you can measure: no new lamp, no new layer. The evening was drawn again, 30 pictures looked at. All 20 checks pass.
