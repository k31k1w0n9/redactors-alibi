# New faces (test, December 2026)

Builds a head with a real skull and a simple drawn skin, and writes it into the character file. Nothing else in the file changes.

- `people.py`: the shape of each person (`SPEC`), then hair, light and paint
- `shade.py`, `chisel.py`: light, shadow and flat planes from the real bones
- `facepaint.py`: the skin tones, eyes, lips, brows and folds
- `hairs.py`: hair as one solid shape with a few broad locks
- `finish.py`, `glbfix.py`: fewer triangles, then the new head goes into the .glb
- `jaw.py`: finds the edge of the jaw at every angle, cuts under it, so that it can be seen
- `glasses.py`: the glasses of Reyes and Victor, with nose pads, hinges, arms and lenses
- `fit.py`, `reyes2.py`, `reyes2_glb.py A|B`: Reyes from his old face, two versions
- `varga_glb.py`: the test file of Mr. Varga

Faces that change (January 2027):
- `expr.py`: the looks. `LOOKS` says for each person which lids, brows and mouth muscles move, `LINES` the drawn lines that come with a look. Lids turn around the ball of the eye, brows slide over the bone, the mouth uses the free muscle data of MakeHuman (CC0). It also makes the teeth and the dark mouth.
- `sterling_looks.py`: gives the looks to the head Sterling has now, without touching her calm face
- `leah_looks.py`: Leah's blink, smile and worried look. `LEAH=other.glb python3 leah_looks.py` does the same for another file of her, for example `char_leah_1968_v2.glb`
- `reyes2_glb.py` and `varga_glb.py` write the looks by themselves

In the game: `scenes/world/talking_face.gd` (who shows what and when), the check `tests/test_talking_faces.gd`.
Names of the shapes: `blink, talk, evasive_eyes, evasive_mouth, lying_eyes, lying_mouth, caught_eyes, caught_mouth`. Mr. Varga: `blink, talk, smile, stern`. Leah: `blink, talk, smile, worry`.

Body data: MakeHuman, CC0 (data of MPFB). Why it is made this way: `docs/faces/faces-research.md`. Set up: `art_source/heads/README.md`.
The paths at the top of the files are those of the build computer.
