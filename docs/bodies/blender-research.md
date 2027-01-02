# Blender research: better people, clothes as their own layer, faces

29 December. For the bodies, club and faces work. Keiki asked for it: "read blender guide and watch blenders tutorial on how to render better characters and with layers like separate clothes with body and how to improve face/facial expressions and other important and related tutorials before start working and refining". And about the fencers: "now they are too think and chubby".

**How I read:** I can't watch videos. I read the written lesson pages, the comments with the teacher's answers, slides and two transcripts. Where I only read a lesson page and not its video, it says "page only". Some pages of the Blender manual refuse my reader (Shrinkwrap, Solidify, Mask, Cloth examples). For those I read the help text that is built into Blender 5.3.1 itself, marked "Blender help".

## The 10 rules in short
1. **Body first, then every piece of clothing on its own mesh, inside to outside:** skin, shirt, tie, jacket.
2. **A thin gap.** 1 to 2 mm for a shirt, 2 to 4 mm for a jacket or a knit over the shirt. Volume comes from the cut and the folds, never from blowing the body up.
3. **Thickness only at the edges you can see:** cuff, hem, collar, lapel (1.5 to 3 mm). The rest stays one thin sheet.
4. **No body under the clothes** where nobody can see it. That is what stops skin from coming through.
5. **Same weights as the body** for tight things, softer weights for loose things. Buttons and pins copy the weight of the cloth beside them.
6. **Folds have a reason:** they start at a point that pulls (elbow, armpit, button) or where cloth is pushed together. Few and big. No random ones.
7. **Big shape, then middle, then small.** A detail that doesn't change the outline is painted, not built.
8. **The face is the place with the most contrast.** Clothes are calmer than the face.
9. **An expression uses the whole face** (brows, lids, cheeks, mouth), is not the same left and right, and is small.
10. **Look from more than one side.** A person who only works from one camera breaks as soon as something moves.

## 1. Clothes as their own layer

| What | How | Where I read it |
|---|---|---|
| Start | Copy the faces of the body under the shirt, make them their own object, push them out along their normals, smooth 1 or 2 times | [S. Lague, clothes in Blender, transcript](https://rosetta.to/u/sebastianlague/rpg-graphics-e06-clothes-blender), [CoderNunk, from Blender to Godot](https://codernunk.com/tutorials/complete-3d-character-guide/) |
| Keep it outside the body | Shrinkwrap, "Nearest Surface Point", snap mode "Outside Surface", offset 2 mm for things on the skin, 5 mm for a shirt, 10 mm for trousers | [Kawauni, shrinkwrap and weight transfer](https://note.com/kawauni/n/nf16b56bcfcf1?hl=en), Blender help: "Outside Surface: constrained to the surface of the target object, with distance offset always to the outside" |
| Cloth has no thickness | "Clothing meshes usually have no thickness". Model it thin, add Solidify later. Blender help: offset -1 grows to the inside, so the outline doesn't get fatter. "Even thickness" keeps corners right, "rim" closes the edge | [Blender Studio, clothing base meshes](https://studio.blender.org/training/stylized-character-workflow/5d7f7fc5db37a94301d88ff9/), Blender help |
| Volume | Sculpt a wide garment as a solid first, take the surface out when the shape works | [Blender Studio, more base meshes](https://studio.blender.org/training/stylized-character-workflow/5d7f808f9bc439fdf7f65b38) |
| Shoulders are cut in another way than the body | Shirt and jeans are mostly copies of the body, "with different edge flow where the geometry differs, such as at the shoulders" | [Blender Studio gallery, retopology](https://studio.blender.org/training/stylized-character-workflow/5d52987f1afa2dafe69820c9/) |
| Clothes stop at fixed lines | Wrist, under the shoulder, above the knee, below the ankle. The end of a sleeve is modelled on the inside too | [SS3D art guide, body clipping](https://ss3d.gitbook.io/art-guide/3d/rigging/rig-formatting/body-clipping) |

**Skin comes through the cloth:** the three real fixes, best first.
1. Take away the body faces that can't be seen ([Polycount](https://polycount.com/discussion/231774/can-a-model-have-multiple-clothing-without-clipping), [Godot forum](https://forum.godotengine.org/t/how-can-i-hide-poly-behind-clothes/30980)). In Blender: Mask modifier with a vertex group, "Weights over this threshold remain".
2. Same weights on body and cloth ([Unreal forum](https://forums.unrealengine.com/t/do-video-games-hide-the-player-model-underneath-the-clothing/33335), Kawauni).
3. A shape key that makes the body slimmer under the cloth (S. Lague). Only when the same person changes clothes.

**Weights:** Data Transfer, vertex groups, "Nearest Face Interpolated", by name ([manual](https://docs.blender.org/manual/en/latest/modeling/modifiers/modify/data_transfer.html), Kawauni). For loose things (coat, skirt) mix from several near points, then smooth a little ([weight transfer guide](https://superhivemarket.com/products/weight-transfer-addon/docs)). Then Limit Total to 4 and Normalize All ([manual](https://docs.blender.org/manual/en/latest/sculpt_paint/weight_paint/editing.html)). The glTF export writes 4 joints per point (Blender help).

**Why clothes get thick and chubby** (for the club): add these up before you build.
- Cloth simulation: the smallest distance to the body is **15 mm** if nobody changes it (`distance_min`, Blender help). `thickness_outer` of the body is added on top. Our club file uses 3 mm each, so 6 mm before any padding.
- Smoothing a copy of the body fills the waist, the elbow and the knee.
- Solidify with offset +1 grows outwards.
- Bending stiffness too high: the cloth stands away like felt and makes tubes. The Blender start value is 0.5, our club file uses 12 to 24.
- Folds drawn on top of a body that is already too wide. Real cloth is close to the body on one side of a fold: let it touch at the shoulder, the outside of the elbow, the chest and the front of the knee, and hang free between.

## 2. Folds
- Know what pulls and what is pushed together, or the cloth looks "random and unnatural" ([Blender Studio, stretching vs compression](https://studio.blender.org/training/stylized-character-workflow/5d7f80ebdb37a94301d89000), page only).
- Seven kinds: pipe, diaper, half lock, spiral, compression, flag, inert. They come from "tension points, gravity, and movement" ([Proko](https://www.proko.com/lesson/a-review-of-the-7-folds), page only).
- For a bent arm (my own reading of both): half locks on the inside of the elbow, tight and smooth on the outside, spirals round the forearm, a few pulls from the armpit.
- Make them a bit bigger and fewer than real ([80.lv, between stylized and realistic](https://80.lv/articles/character-art-balancing-between-stylization-and-realism/), [80.lv, Dishonored-like person](https://80.lv/articles/how-to-create-a-real-time-character-inspired-by-dishonored)). Build an even low mesh that bends well, then cut the folds into it.
- Two schools: Sprite Fright skips simulation and keeps clothes close to the body ([Blender Studio, simplicity](https://studio.blender.org/blog/sprite-fright-the-illusion-of-simplicity/)). Blender Studio's teacher says a simulation is "hard to steer". Best for us: a short simulation gives the first folds, then we keep only the good ones.
- Shading errors on thin cloth in voxel remesh: the cloth must be thicker than one voxel, or it gets holes ([lesson page](https://studio.blender.org/training/stylized-character-workflow/5d7f9598e7de39444aa9171f/)). **Our Leah was made that way** (see part 8).

## 3. How a real suit jacket sits (Reyes, Sterling)
- The shoulder seam ends at the shoulder bone or about 1 cm past it. The top of the shoulder is smooth, no dent and no bubble ([Gentleman's Gazette](https://www.gentlemansgazette.com/how-a-suit-should-fit/), [Art of Manliness](https://www.artofmanliness.com/style/clothing/good-fitted-suit-visual/)).
- The jacket collar touches the shirt collar all round the neck. No gap (both).
- About 1.3 cm of shirt cuff shows (Art of Manliness).
- The sleeve hangs without spiral folds, the armhole ends just under the armpit (both).
- One button closed, near the waist, without an X of folds (both).

## 4. Mesh that bends well
- Elbow and knee: at least 3 loops across the bend. No pole (a point where 3 or 5 and more edges meet) on the line that bends ([topology notes](https://michael-vl.github.io/learning-wiki/blender/topology/)).
- Face: rings round the eyes and round the mouth, a line from the nose to the corner of the mouth, at least 3 loops for brows, eyes and mouth ([Blender Studio, live retopology](https://studio.blender.org/blog/live-retopology-at-bcon22), topology notes).
- A thing that must move with another one gets its loops in the same places (Blender Studio, same page).
- When a joint loses volume: a correcting shape key that a joint turns on ([Blender Artists](https://blenderartists.org/t/how-to-realistically-deform-an-arm-using-corrective-shape-keys/571345)). In Godot we do that with a blend shape and a line of code. The fencers' folds already work like this.

## 5. Faces and expressions (for the faces work)
- **Shape keys for the soft parts** (lips, cheeks, brows), **bones for the hard ones** (jaw, eyes, lids) ([Blender Studio, facial rigging](https://studio.blender.org/blog/proposal-facial-rigging-with-shape-keys)). Shapes are designed by hand, not left to the computer in between.
- First list: lid up, lid closed, lower lid up, brows down, brows up inside, brows up, corner of the mouth up, corner down, nose up, jaw open, "O", "M". Split left and right with a soft middle ([Tuts+](https://design.tutsplus.com/tutorials/create-a-facial-animation-setup-in-blender-part-1--cg-32251)). Shut eyes and open mouth come first, they show if the mesh works ([Blender Studio, expression tests](https://studio.blender.org/training/stylized-character-workflow/5da05942e2e7bac4cc81bd5a)).
- The jaw turns under the ear, not at the teeth ([Blender Studio, first expression](https://studio.blender.org/training/stylized-character-workflow/5da05969e2e7bac4cc81bd5e)).
- **A real smile** needs the cheeks and the lower lids. Mouth alone looks fake (same page, [Animation Mentor](https://www.animationmentor.com/blog/tutorial-how-to-animate-facial-expressions-and-emotion/)).
- **Fear or caught:** eyes wide like surprise, but the lips tight. **Contempt:** one side only, one brow. **Anger:** eyes wide and fixed, not only the brows (Animation Mentor). Good for Sterling and Reyes.
- **Never the same left and right.** The face opens to the side the person looks at. The highest point of the upper lid follows the pupil. The same amount of white on both sides of the iris ([CG Channel, 5 tips](https://www.cgchannel.com/2023/04/5-expert-tips-to-bring-appeal-to-your-facial-animation)).
- **Blink:** down in 3 to 5 frames, a short stop, up in 2 to 4 (at 24 a second). Upper lid first, lower lid a little later ([Animation Mentor, blinks](https://www.animationmentor.com/blog/tutorial-animate-blinks-eye-movement/)). Our people already stop blinking when they lie, that fits: "minimal blinking to show fear or intense focus".
- **Eyes:** iris a bit hollow, a clear dome over it, a soft shadow from the upper lid ([Creative Bloq](https://creativebloq.com/how-to/sculpt-convincing-eyes-in-zbrush), [80.lv, hand painting](https://80.lv/articles/how-to-enhance-hand-painting-with-blender-shaders-for-stylized-character-art)). One highlight is enough (Sprite Fright).

## 6. Skin, cloth and hair: how they look
- **Skin colours by place:** warm red on lips, nose, round the eyes, ears. Yellow on forehead and cheekbones. Blue green round the eyes and temples ([80.lv, Dishonored 2](https://80.lv/articles/crafting-the-characters-of-dishonored-2-a-detailed-guide-and-strategy)). For us only a breath of it, see `people-one-family.md`.
- **Shadow has its own colour,** not black: light colour times a tint, reddish on skin ([Guilty Gear Xrd, Arc System Works slides](https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf)). They also bend the normals by hand so that the shadow falls in clean shapes, and give every person an own light. We already do both for the faces.
- **Paint a part of the light, leave a part to the lamp** ([80.lv, Arcane-like person](https://80.lv/articles/creating-a-game-ready-character-with-an-arcane-aesthetic), 80.lv hand painting). First dark in the creases, then the middle tone, then light on the edges that stick out.
- **Cloth:** the stuff is told by how it takes light, not by a loud pattern (Dishonored 2). Seams, ribs and stitches a bit too big, and only where the eye goes ("selective detail", Sprite Fright). Rough, no shine.
- **Clothes get darker towards the bottom,** so the face stays the lightest place (Dishonored 2).
- **Hair:** big form, then 5 to 9 broad locks, then a few thin ones that break the outline. Not mirrored, not copied in a row ([CG Cookie](https://blog.cgcookie.com/posts/how-to-model-hair-in-blender/), [80.lv, stylized hair](https://80.lv/articles/guide-sculpting-stylized-hair-in-zbrush/)).

## 7. Light on a person
- Key light from the side and above, 30 to 40 degrees away from the camera, never from the camera. Fill weak and cool, 60 to 90 degrees from the key. Rim light from behind to cut the person out of the wall ([Blender Studio, Sprite Fright light](https://studio.blender.org/blog/Sprite-Fright-Master-Class-Lighting-Rendering/), [Creative Bloq, key, fill, rim](https://www.creativebloq.com/3d/how-to-use-key-fill-and-rim-lighting-in-3d-art)).
- The wall behind the head has less contrast than the face (Sprite Fright).
- The edge of the shadow must not run down the middle of the face (Sprite Fright).
- Think like a painter and take things away ([Blender Studio, Wing It](https://studio.blender.org/blog/wing-it-from-concept-to-render/)).

## 8. What I found in our own people (29 December, close up, front and side)
Pictures: `look/check_people-close_before.jpg`, beside Keiki's line-up.
- **Leah is made of clay.** Cardigan, blouse and skirt are one lump, grown from small cubes of 4.5 mm (`tools/blender/v2/leah/cloth.py`). So edges are round and wavy, the front of the collar has holes, the sleeves are balloons. No knit, no ribs, no buttons on the blouse.
- **Reyes wears a painting.** Jacket, shirt and tie are one mesh with a picture on it (`ReyesSuit`, `tools/blender/v2/reyes/build3.py`). Lapel and tie have no edge and no shadow of their own. From the side the back is torn and the collar floats.
- **Sterling is the best one:** coat, lapels and shirt are own pieces. But from the side the collar breaks and the seam of the sleeve is a saw.
- Hair of Reyes and Sterling is painted for one camera. From the side it is a stripe pattern. This belongs to the faces work.

## 9. From Blender to Godot
- glTF, "+Y up", normals on, 4 joints per point. "Apply modifiers" stops shape keys from being written, so apply Solidify and Subdivision before you add shape keys (Blender help: "WARNING: prevents exporting shape keys").
- Keep the outline or thickness out of modifiers when shape keys come later ([CoderNunk](https://codernunk.com/tutorials/complete-3d-character-guide/)).
- Few materials per person: every one is one more thing to draw. One cloth material with one picture is enough.
- Scale 1 before joints are added (CoderNunk).

## 10. Facial expressions, deeper (faces work, 2 January)
Read: about 35 pages on real faces, lying, drawn faces, other games and the Blender way. Two sources for a fact where I found two.

**Real faces**
- Every look is a few muscles together ([FACS list](https://en.wikipedia.org/wiki/Facial_Action_Coding_System), [Tuts+, expressions](https://design.tutsplus.com/tutorials/human-anatomy-fundamentals-mastering-facial-expressions--cms-21140)). **Fear:** brows up and together, upper lids up, lips pulled to the side, jaw a bit open. **Surprise:** brows and lids up, jaw open. **Anger:** brows down, lids tight, lips tight.
- **Contempt = one corner of the mouth** up and tight, only on one side, head straight ([Matsumoto and Ekman 2004](https://www.humintell.com/wp-content/uploads/2022/02/2004-Matsumoto-and-Ekman.pdf), FACS list). That is the "a bit cunning" of Reyes.
- **Blinks:** about 17 a minute at rest, 26 while talking, 4.5 while reading ([Bentivoglio 1997, abstract](https://scilit.net/publications/4970d8a142cd82bf5d8297f233fde1ca)). A real blink is not even: closing and opening are not the same, and people like a blink best when the eye really shuts ([Trutoiu 2011, Disney and Carnegie Mellon](https://publications.ri.cmu.edu/modeling-and-animating-eye-blinks)).

**Lying (strict on facts)**
- Real signs are very weak. 158 signs were tested, most show nothing. A little more often: lips pressed together, chin up, tense. Looking away: no difference ([DePaulo 2003](https://pubmed.ncbi.nlm.nih.gov/12555795/), numbers in the [full text](https://smg.media.mit.edu/library/DePauloEtAl.Cues%20to%20Deception.pdf), [APA Monitor](https://www.apa.org/monitor/julaug04/detecting)).
- People blink **less while** they lie and **more right after** ([Leal and Vrij 2008](https://researchportal.port.ac.uk/en/publications/blinking-during-and-after-lying/)).
- So the face in our game is a **sign for the player, as in detective films**, not a real lie test. No text in the game may say that you can really see a lie.

**Faces that a player can read**
- In comics people name joy right 78 times of 100, anger 62, sadness 49, fear 34, surprise 19. Wide eyes alone are mixed up. Fear works best with raised lids **and** a tight mouth, worry with the inner brows up **and** the corners down ([Carnegie Mellon, cartoon emotions](https://www.cs.cmu.edu/~spdow/files/CartoonEmotion-D&E2012.pdf)). Fine mixtures are hard to name ([test of McCloud's book](https://dare.uva.nl/id/cf94ee41-3c08-4407-93ac-547a8ef5e7cb)).
- Inner brows up always read as sad or worried, whatever the mouth does ([Who's Lila, maker's interview](https://www.gamedeveloper.com/design/becoming-a-barefaced-liar-in-reverse-detective-adventure-who-s-lila)).
- L.A. Noire copied real actors, and players still could not tell "a guilty smirk from a Mona Lisa smile" ([Edge](https://www.pressreader.com/australia/edge/20200813/283918820184538), [Idiolect](https://idiolect.org.uk/notes/2011/05/09/real-fake-emotions/)). So: few looks, each with its own clear shape of brows and mouth.

**How games with a drawn look do it**
- Ace Attorney: 7 or 8 held faces for one person, small loops on top, the mouth runs while the text runs. The strong faces come late ([how it is animated, transcript](https://amara.org/subtitles/ojQ3BHqKKYoA/en/1/download/The%20Animation%20of%20Phoenix%20Wright.en.txt), [MoeGamer](https://moegamer.net/2024/02/18/how-ace-attorney-does-so-much-with-so-little/)). For the one strong pose they even change the model ([Shacknews](https://shacknews.com/article/80432/dual-destinies-2d-to-3d-transition-34very-problematic34)).
- Guilty Gear Xrd: parts of the face may leave their natural place if the look gets clearer, and lines are real geometry, not a picture ([slides](https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf)).
- Order: **eyes and brows first, then the mouth**, then hold. From one mood to the next there is a short calm face between ([Animation Mentor, facial animation 101](https://www.animationmentor.com/blog/facial-animation-101/)).

**How to build it**
- Two ways: small pieces (one brow, one lid) or whole looks that are cut into parts later. The second takes longer and looks better ([Animating with Blender](https://www.oreilly.com/library/view/animating-with-blender/9780080928111/9780080928111_ch10lev2sec1.html)). Blender Studio's newest face course does brows, cheeks and mouth corners with shape keys, lids and lips with joints ([course page](https://studio.blender.org/training/facial-rigging/), [Storm log](https://studio.blender.org/projects/storm/production-log/316/)).
- Test the looks before the face is finished ([lesson 3](https://studio.blender.org/training/stylized-character-workflow/5da05942e2e7bac4cc81bd5a)). Darker, thicker lips and lids make a small face easier to read ([extra appeal](https://studio.blender.org/training/stylized-character-workflow/5da059db7dfc052a67018c0c/)).
- The file format: every shape needs the same number of points, 8 shapes are safe everywhere, names go into `targetNames` ([glTF 2.0](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html), [Vulkan tutorial](https://docs.vulkan.org/tutorial/latest/Advanced_glTF/Morph_Targets_Facial_Animation/02_shape_key_ingestion.html)).
- Free face movements (CC0) are already in the MakeHuman data we use for the heads, so nothing new has to be downloaded.

**Read, but not used:** face shadow maps ([Stylized Shadow](https://sydianandrewchen.github.io/projects/3-stylized-facial-shadow-workflow)), the 52 shapes for face cameras (ARKit), filmed actors drawn over ([Interrogation](https://gamedeveloper.com/production/how-we-combined-film-and-comics-to-create-the-noir-aesthetic-of-interrogation)). **Not readable for me:** the shape key pages of the Blender manual (they refuse my reader, I used the help inside Blender 5.3.1), and the videos.

## Read, but not used now
- Hair cards ([3D artist's handbook](https://sidney-eliot.github.io/3d-artists-handbook/mesh/hair)): good for real hair, wrong for our solid cut hair.
- Killing the in-between frames like Guilty Gear ([transcript, New Frame Plus](https://amara.org/subtitles/bDmpkclvfB5I/en/1/download/The%20Animation%20of%20Guilty%20Gear%20Xrd%20%20Dragon%20Ball%20FighterZ.en.dfxp)): Keiki wants soft movement.
- Marvelous Designer, ZBrush, Substance: not free, not needed.
- Blender Studio's free lessons to watch, if Keiki wants to see one: "Basic Expression Shapekeys" and "Planning the Facial Retopology" in the [Stylized Character Workflow](https://studio.blender.org/training/stylized-character-workflow/).
- Not found: a written page for how the Blender manual makes clothes step by step. The manual explains the tools, the lessons explain the way.

## What the work showed (January 2, after Leah, Reyes and Sterling)
Tried in our own game, so these hold for our people:
- **Body first, then cloth.** Take the real body (MakeHuman, CC0), put it into the pose of the game, and let the cloth fall from the quiet pose into it. A jacket needs a stiff chest (held 72 parts of 100) and loose elbows, a cardigan needs to be loose everywhere.
- **Few points while it falls.** About 6,000 points and strong bending give calm big folds in 20 to 30 seconds. Four times more points took 5 minutes and looked like silk.
- **Cut after the fall.** Leave 2 to 6 cm more cloth at every edge and cut when it lies still. Edges that fall by themselves get wavy.
- **Collars and lapels are their own flat pieces**, 2.4 mm thick, laid on the jacket: 6 mm up at the fold, 3.4 mm at the outer edge. That gap makes the small shadow which says "two layers".
- **What is under a layer must stay under it.** The shirt collar ends below the lapel, skin under cloth is taken away.
- **Colour on the points in three tones, and a very light picture** (4 to 18 parts of 100) for knit, rib or wool. Stronger pictures looked like carpet.
- **Fencing clothes:** the same order can work there: body, plastron, jacket, and the lame as the top layer, each one 1 to 3 mm over the next, not thick.
- Scripts: `tools/blender/bodies/clothes/` on the branch look/bodies.
