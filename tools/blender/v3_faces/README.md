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

Body data: MakeHuman, CC0 (data of MPFB). Why it is made this way: `docs/faces/faces-research.md`. Set up: `art_source/heads/README.md`.
The paths at the top of the files are those of the build computer.
