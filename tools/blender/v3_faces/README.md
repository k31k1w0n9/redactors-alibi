# New faces (test, December 2026)

Builds a head with a real skull and a simple drawn skin, and writes it into the character file. Nothing else in the file changes.

- `people.py`: the shape of each person (`SPEC`), then hair, light and paint
- `shade.py`, `chisel.py`: light, shadow and flat planes from the real bones
- `facepaint.py`: the skin tones, eyes, lips, brows and folds
- `hairs.py`: hair as one solid shape with a few broad locks
- `finish.py`, `glbfix.py`: fewer triangles, then the new head goes into the .glb
- `reyes_glb.py`, `varga_glb.py`: make the two test files

Body data: MakeHuman, CC0 (data of MPFB). Why it is made this way: `look/faces-research.md` in the project files.
The paths at the top of the files are those of the build computer.
