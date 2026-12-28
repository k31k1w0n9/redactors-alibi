# Real faces for everybody: research, what is wrong, plan (28 December)

Keiki, 28 December, 1:17 AM: "3, but can u then refined all the characters models by researching on free assets characters facial designs and how they render characters as now the face looks too smooth and not really a realistic face shape, u can reference how ace attorney changes their 2d to 3d"

My reading: the SHAPE of the face gets real (bones, planes, another skull for every person). The DRAWING stays simple (soft tones, few lines, no pores, no single hairs).

## 1. How Ace Attorney went from 2D to 3D
We learn the method. We copy no face, no pose and no colour of theirs.

| What they did | Where I read it | What we take |
|---|---|---|
| The flat 2D pictures copied straight into 3D looked wrong. They made different models for court and for the detective scenes, and changed parts for one moment, like a bigger pointing hand | siliconera.com/going-3d-with-ace-attorney-dual-destinies-was-not-a-simple-process, game.watch.impress.co.jp/docs/interview/609322.html | Judge every face in the view the player really has: the talk scene, half from the side |
| The front of the face looked wrong in tests, so a view got its own model | inside-games.jp/article/2013/07/17/68594.html | Check front, half side and side every time |
| The goal was "3D that looks like 2D". Redone many times, more than a year on the hero | dengekionline.com/elem/000/000/699/699593/index-2.html, famitsu.com/news/201307/27037344.html, 4gamer.net/games/146/G014688/20130724074/index_2.html | Test two faces first, then the others |
| Great Ace Attorney (Nuri Kazuya): people are seen from the waist up, so the face counts more than the outline. Shadows as in a drawn film. "A simple first impression, with a lot of information." Folds and bony cheeks are really in the shape | gyakutensaibanlibrary.blogspot.com/2016/09/dai-gyakuten-saiban-adventure-of.html, screenshots at rpgfan.com and gematsu.com | Bones and big folds in the shape, one shadow that follows them, one dark line for a fold |

## 2. How other drawn 3D games do it
- Guilty Gear Xrd, talk by Junya Motomura (ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf): the direction of the skin is set by hand, so that the shadow has a clean shape. Every person has their own light.
- Dishonored 2 (80.lv/articles/crafting-the-characters-of-dishonored-2-a-detailed-guide-and-strategy): "stylized realism". Few colours per person, a bit of red on nose, lips and ears, yellow on the forehead, hair as a few simple locks.
- Team Fortress 2 (paper by Valve): the edge between light and shadow gets a warm tone. Few details, so the shape can be read from far.

## 3. Free people, only looked at
| Set | Maker, licence | What I saw | Used? |
|---|---|---|---|
| Human Base Meshes | Blender Studio, CC0 | heads built from flat planes: forehead, eye socket, cheekbone, jaw. Best lesson for the shape | only looked at |
| MakeHuman body data | MakeHuman team, CC0 | real skull under the skin, sliders for every bone and for age | yes, the project had it already |
| Rocketbox people | Microsoft, MIT | many different real skulls and noses, skin too much like a photo for us | only looked at |
| Lists at CGTrader and OpenGameArt | many makers and licences | mostly too smooth or too much like a photo | no |

**No new model was downloaded, and none is needed.**

## 4. What was wrong with our faces
Two causes, for all of them:
1. An old build step rubbed the head smooth ten times. That took away the brow, the eye sockets, the cheekbones and the jaw.
2. One dark half was painted by hand from the temple to the chin, the same on every head. It didn't follow the bones, so it looked like a mask.

| Person | What was wrong with the shape |
|---|---|
| Reyes | forehead like a ball, no brow bone, flat cheeks, short nose, weak jaw, neck as wide as the head, broken hair on one side |
| Victor | Reyes's skull, eyes and forehead again. The beard sits on the face like a lump |
| Novak | Reyes's skull again. The moustache sits on the face like a lump |
| Sterling | good angles, but no eye sockets (the eyes are cuts on a flat face), thick nose, pointed ears, a dent at the temple |
| Leah | round like a doll, no cheekbones, very small jaw |
| Mr. Varga, head 3 | good shape, but a box. The dark half hid it. He looked about 50 |

## 5. What Keiki said about the two test faces, and what changes (28 December)

- 2:28 AM: "Reyes became more dumb and ugly, he should be more smart and a bit cunning like Ur original feeling"
- 2:29 AM: "And their jawline all can't be seen"
- 2:30 AM: "The glasses u probably need to research in that too before u build it for Reyes and others as now it looks too rough and unrealistic"
- 2:39 AM: "Be strict on obeying rules and history backgrounds for everything in the future"
- 2:40 AM: "Also don't do shallow research, do deep research on every area that relates to the topic, prefer more but useless than less but under research"

**The mistake:** I built real bones and lost the person. The first try made Reyes soft and worried.
**The new rule for everybody: the feeling a person had before stays. Bones come second.** Every new face starts from the old one.

| Person | The feeling that must stay (my reading) |
|---|---|
| Reyes | smart, a bit cunning |
| Sterling | cold, sharp, in control |
| Victor | wise, tired, a bit sly |
| Leah | soft, open, watches closely |
| Novak | rough, stubborn, honest |
| Mr. Varga | proud, old school, kind under it |

## 6. Bones and planes: how artists make a head simple

| What the page says | Page, year | What we take |
|---|---|---|
| The head is a box of flat faces. Each face is in the light or in the shadow, nothing between. The jaw is three planes: two sides and the front | proko.com, "Painting the Head from Imagination", Marco Bucci | one clear edge between light and shadow, no foggy cheeks |
| Light from above: bridge of the nose and cheekbones are bright. Eye sockets, sides of the nose, under the chin and the neck are dark | oreilly.com, "Drawing Faces", chapter 4 (book, Walter Foster); same in Bucci | the neck under the jaw is always the darkest big shape |
| The neck is a tube, and the head throws a shadow on it. The lower lip throws one on the chin | proko.com, Bucci | one shadow under the jaw, one small one under the lip |
| Light from the front and a bit from the side leaves a small bright triangle on the dark cheek and looks good on most people. If the dark side is the one we see most, the face looks slimmer. Light only from the side says "inner conflict". Light only from above hides the eyes and looks like a threat | jamesgurney.substack.com, "Eight portrait lighting setups" | front and a bit from the side. The old half dark mask was light only from the side |
| A shadow of the nose is longer than the nose, and longer still when the light comes from the side | creativebloq.com, "3 top tips for mastering facial shadows" | short nose shadow for Reyes |

## 7. A face that looks smart, a bit cunning, not evil

| What the page says | Page, year | What we take |
|---|---|---|
| Study with photos of 80 students. People guess "smart" when the face is long, the nose is longer, the chin is narrow and pointed, the eyes are a bit further apart and the corners of the mouth go up a little. (The study also says this has nothing to do with real IQ, it is only what people believe) | PLOS ONE 2014, Kleisner and others, pmc.ncbi.nlm.nih.gov/articles/PMC3961208 | long narrow face, small chin, slim long nose, one mouth corner a tiny bit up |
| Triangles look sharp, dangerous or clever. Circles look friendly. Squares look strong and hard to move | waltdisney.org, shape language sheet (2020); blog.cg-wire.com, "Character shape language" (2026): "the sharpness also suggests an edge or cunning" | Reyes = triangle, Leah = circle, Novak and Mr. Varga = square |
| One brow up = "I don't believe you" everywhere in the world. With one mouth corner up it becomes a knowing look | design.tutsplus.com, "Mastering facial expressions" | one brow a bit higher, no more |
| A sharp almond eye with the brows going down to the nose and the lower lid pushed up = "eyes that cannot be deceived" | tips.clip-studio.com, "How to design expressive eyes" | narrow eyes, flat lower lid, outer corner a bit higher |
| Turning the head down by only 10 degrees makes the brows look like a V and the person stronger. It works only through eyes and brows | Psychological Science 2019, Witkower and Tracy (psychologicalscience.org) | brows and eyes carry the look. The glasses must never cover the brows |
| Glasses pull the eye of the viewer to the eyes and make people look smarter. Frames with a rim are remembered better than frames without | Swiss Journal of Psychology 2011, Leder and others (ucrisportal.univie.ac.at) | Reyes keeps his dark rim, it is part of him |
| Ace Attorney gave a prosecutor glasses to look more severe, and half closed eyes to another one to look calm like a god | famitsu.com/news/202112/31240397.html, Takuro Fuse, 2021 | the lids decide how calm or sly a person looks |

**Too much = villain:** both brows deep in a V, a big smirk, white glare over the whole lens. We use none of these.

## 8. Jaw and neck

| What the page says | Page, year | What we take |
|---|---|---|
| What makes a jaw look clear: "an uninterrupted shadow" from the chin to the corner of the jaw, a clear corner, 105 to 120 degrees between chin line and neck, a flat place under the chin | entokey.com, "Evaluation of the anatomy and aging changes of the neck" (book for surgeons) | one dark shape under the jaw, no break, on all people |
| The angle at the corner of the jaw is about 122 to 124 degrees. Men: longer and wider corner. Women: a more open angle | pmc.ncbi.nlm.nih.gov/articles/PMC4739368 (2016) | Reyes and Novak: clear corner. Leah and Sterling: softer corner, the line still visible |
| With age the angle opens and the bone gets lower and shorter. The width stays the same | pubmed 20048624 (2010, 120 people from 20 to over 65) | Mr. Varga and Victor: same width, softer corner, a bit of loose skin |
| Old faces: heavier lids, longer ears, longer nose, thinner mouth, thinner brows, soft skin at the chin and neck. The look gets "gentler" | dessindigo.com, "How to draw an old person" | Mr. Varga: heavier lids, long ears, thin mouth, a kind look |
| Every age makes the way from mouth to chin longer and the cheeks flatter | comicscommentaries.blogspot.com, "A few more tips for drawing ages" (2011) | Reyes long chin, Leah short chin |

## 9. Glasses

**Real frames I looked at**
- zennioptical.com, black plastic rectangle 125815 (front, half side, side): the top rim is about twice as thick as the lower one, nearly straight on top, round lower corners, slanted at the nose. The front is a little curved. The arm starts in the upper third, is 8 to 9 mm high at the hinge, gets thinner and bends down about 35 to 40 degrees behind the ear.
- commons.wikimedia.org, official portraits of the US Congress of 2005 (88 pictures, I looked at about 25): thin metal and frames without rims on nearly every man with glasses.
- Science Museum Group, round metal spectacles 1890 to 1910: only the text, the picture did not load.

| What the page says | Page, year | What we take |
|---|---|---|
| Parts: rim, bridge, end pieces, hinges with screws, pads (on small arms for metal, in the rim for plastic), arms, tips behind the ear | aao.org, "Nine essential parts"; warbyparker.com, "Parts of glasses" | all these parts are in both pairs |
| Three touch points: nose and both ears. Eyes in the middle of the lens, 14 to 24 mm away from it. The frame is a little wider than the face and doesn't touch the cheek | framesdirect.com, "How should glasses sit" | the arm lies on the ear, not over it |
| Draw the face first, glasses last. Keep reflections and shadows very weak, only a small dark accent where the frame touches. A dark frame makes the place around the eye a bit darker. Pads are not important | gurneyjourney.blogspot.com, "Ten tips for drawing glasses" (2011) | thin soft streak on the lens, a small soft shadow, that is all |
| Lens glare that hides the eyes looks like a threat | animeoutline.com, "How to draw glasses"; tvtropes.org, "Scary shiny glasses" | never on Reyes |
| Glasses in games: up to about 1,000 triangles, the lens is a see-through picture | docs.readyplayer.me | same way |

## 10. America, 2005: is it right for the time?

"Photos 2005" = official portraits of the 109th US Congress (January 2005 to January 2007) on commons.wikimedia.org. They are office people in a government building, so close to our City Hall.

| Person | Choice | Proof | Safe? |
|---|---|---|---|
| Reyes | black plastic rectangle | Eyecare Business, October 2004, "The Metro Man": rectangles are "a top choice in the men's market", plastic is popular, black is "still hot". fashion-era.com: thick black plastic "especially popular" in the 2000s. aoolia.com: lens up to 48 mm wide and 30 mm high in those years | yes. A bit more modern than most men in the photos 2005, who wear thin metal. Good for a young man |
| Reyes | side parting, short sides | photos 2005: many men (for example Goodlatte, Chabot). Christian Science Monitor, 27 January 2006: partings are "out" for fashion people, politicians keep them | yes, a careful office haircut |
| Reyes | suit, white or light shirt, point collar, tie with a pattern | photos 2005: nearly every man. Tie 8.9 to 9.5 cm wide in those years (Wikipedia, Necktie) | yes, but only 12 of 100 working men wore a suit on most days (Gallup, August 2007). **No proof found** that City Hall clerks had to |
| Victor | thin metal, nearly round | photos 2005: Rush Holt, about 57 then, thin metal, nearly round. 39dollarglasses.com: round frames came back in the 1990s. Eyecare Business, December 2003: silver metal goes well with white hair | yes |
| Novak | moustache | photos 2005: Cleaver, Serrano | yes |
| Leah | brown hair to the shoulder, parted | photos 2005: McCollum | yes |
| Sterling | hair up | spotlighthair.com: hair put up at the side at the Oscars 2005 | for the office **no proof found**, only for a party. I look again before her turn |
| Mr. Varga | grey hair brushed up | photos 2005: King. Wikipedia, "Brush cut" | yes |

## 11. How drawn 3D games paint faces (more than in part 1 and 2)

| What they did | Where I read it | What we take |
|---|---|---|
| Ace Attorney and Guilty Gear artists on one stage: 3D faces "don't read as manga", so the face is changed by hand for every camera. "3D models are full of lies from the start." The jaw is made sharper and the mouth is moved | cgworld.jp/feature/201910-cedec-caparc.html and gamer.ne.jp/news/201909060042 (both 2019) | we sharpen the jaw more than in real life |
| Only the upper body is seen, so all important things sit high, and hair must stay calm because fluffy hair breaks in 3D | gamer.ne.jp (2019), Kazuya Nuri | few big locks |
| When an old person got a new model, Nuri listed what people know about that person and kept it, also his own old drawing habits | famitsu.com/news/202112/31240379.html (2021) | that is why Reyes starts from his old face |
| Square glasses stayed on one man because round ones "would weaken" who he is | ndw.jp/post-2970 (2015) | who wears which glasses never changes |
| Lines on the face get thin in close views, lids have no outline, some lines are taken away at the nose | docswell.com, ASW Academy, "Toon line control" | thick line only on the upper lid, no line around the face |
| Arcane: "artists painted highlights and shadows directly onto textures", no light from the computer decides the look | redsharknews.com | we paint the light into the skin too |
| Dishonored: first flat angular planes, then soften some, then make both sides a bit different | 80.lv, "How to create a real-time character inspired by Dishonored" | both sides of a face are not the same |
| Dishonored 2: redder nose, lips and ears, yellow forehead and cheekbones | 80.lv, "Crafting the characters of Dishonored 2" | small warm places, very weak |
| MakeHuman is CC0 and has a face editor: 18 groups of sliders, left and right side apart | digitalproduction.com (2021) | we use the MakeHuman data that the project had already. Nothing new was downloaded |

## 12. Useful for the next faces

- **Sterling:** triangle too, but still and even: both brows the same height, lids calm and half closed, thin mouth, clear cheekbones, long neck. Reyes is uneven, she is not.
- **Victor:** long face, softer jaw corner, deep eye sockets, one kind fold at the eye. His thin round pair sits a bit low on the nose.
- **Novak:** square jaw, wide neck but still behind the jaw, low heavy brows, moustache with a clear lower edge.
- **Leah:** round and short, open eyes, soft jaw corner with a visible line, small shadow under the chin.
- **Mr. Varga:** same width as before, loose skin only at the jaw corner and under the chin, heavier lids, long ears, thin mouth with corners not down.

## 13. How this round came out (28 December, morning)

**Reyes**, sheet `faces_reyes_old-A-B_talk-scene-jaw-and-glasses.jpg`
- A: light bones. One long straight edge between light and shade, from the temple to the chin.
- B: stronger bones. Brow, cheekbone and chin come out more, the eye lies deeper, the cheek under the bone is hollow, the chin is wider. He looks more grown up.
- Both: smart and a bit cunning comes from five small things: eyes that look to the side, a flat upper lid, one brow higher, a firm mouth with one corner up, tidy hair with a parting.
- The light side has a front and a side now: the edge runs over the cheekbone and down to the chin, behind it lies one flat half tone. That is part 6 (planes) on the light side too, so the cheek is no longer one smooth area.
- The ear has two simple shapes: the hollow under the rim and the bowl.
- What was wrong on the way, so that it doesn't come back: a gap of 0.8 mm between the lips made the mouth line ragged (closed now). Full light lips made him look soft. The hair lay over the arm of the glasses. The hair in front of the ear hung down like a spike.
- He looks a little younger than the old face, A more than B.
- Triangles: head about 37,400, hair 24,000, glasses about 4,700 (old head 51,600 in all).

**Mr. Varga**, sheet `faces_mr-varga_before-and-now_2.jpg`
- Clean even smile, darker lid, eyes easier to see, calm hair with strands, no bare skin above the ear, two calm lines on the forehead, thinner neck, clear jaw. The jaw corners are 8 % wider than before, so the square feeling of head 3 is back. About 65 to 70 years old and kind.
- Triangles: head about 36,200, hair 24,000 (before about 139,000 in all).

**Without paint:** `faces_grey-clay_reyes-A-B_mr-varga.jpg` shows the bones alone.

**Glasses:** both pairs have a rim with a real thickness, bridge, nose pads, hinges and arms that lie on the ear and bend down behind it. Victor's pair waits for his face.

**Not tested:** speed on a laptop, the .exe on Windows.

## 14. Plan now
1. Keiki picks A or B for Reyes and looks at Mr. Varga.
2. After the yes: Sterling, Victor (with his pair), Novak, Leah, each with the checks of `KEIKIS-CHECKLIST.md`.
3. Then Mr. Varga in the club, the photos on the board, everybody side by side.

**No new model was downloaded, and none is needed.**
