# Faces that change

Who shows what, how it works in the game, how it is built, and what I read for it (2 January 2027).

## Who has which look
| Person | Looks | Where it comes from |
|---|---|---|
| Reyes (A and B) | calm, looks away, lies (one corner of the mouth up, on the side that the player sees, the other brow up, half closed lids), caught (wide eyes, inner brows up, mouth open) | `reyes2_glb.py` |
| Corinne Sterling (files: marsh) | calm, looks away (lids low, lips pressed), lies (the frown goes, a polite smile, cold eyes), caught (the mask falls: wide eyes, mouth open) | `sterling_looks.py` |
| Leah | blink, talk, smile (now with the lower lids), worried (inner brows up, mouth corners down) | `leah_looks.py` |
| Mr. Varga | blink, talk, smile, stern. Only in `art_source/heads/varga_head.glb`, the club has to take it in | `varga_glb.py` |
| Hale | nothing: his face is never shown | |

Everybody's calm face is the face from before. Nothing in it was changed.

## In the game
- `scenes/world/talking_face.gd` sits under a person of the talk scene. `InterrogationBay3D` tells it the state (`COMPOSED`, `EVASIVE`, `DECEPTION`, `TRAP_SPRUNG`), and the signal `line_spoken` of the talk moves the mouth.
- Eyes and brows go first, the mouth follows 0.1 seconds later. After 3 seconds the shock gets smaller, but it stays a little.
- Blinks: about 17 a minute, fewer while somebody lies, more right after it.
- While Reyes lies, the ribbed glass slides in front of him. It is there after 0.2 seconds, so his smile is nearly hidden. Idea, not built and not asked yet: the glass waits half a second. Sterling has no glass.
- Leah: `scenes/world/morning_desk_3d.gd`. Serious words (smile 0) bring the worried look.
- A head without these shapes still works: the face then stays as it is.
- Check: `godot --headless --path . --script res://tests/test_talking_faces.gd`

## When the branches are joined
1. `line_spoken` goes to both `person_says` (bodies) and `face_says` (faces) in `scenes/main.gd`. Git joins that without a conflict.
2. Run `tools/blender/bodies/give_joints.py` again for reyes, sterling and leah, because the bodies branch has its own copies of the characters. The shapes stay in the file (tried).
3. The new head of Mr. Varga: `tools/club/people/py/new_head.py` drops the shapes now. To use his smile, it must carry them too.

## What I read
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
