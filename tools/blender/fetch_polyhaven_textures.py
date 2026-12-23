#!/usr/bin/env python3
"""Downloads 6 CC0 1.0 Poly Haven 1k architectural PBR texture sets (Diffuse,
nor_gl, arm JPGs) into assets/environment/textures/<asset_id>/ using
standardized filenames (diff_1k.jpg, nor_gl_1k.jpg, arm_1k.jpg) for
deterministic loading in both Blender 4.2.23 LTS and Godot 4.8.
"""
import json
import os
import sys
import urllib.request

TEXTURES = [
    "blue_plaster_wall",
    "blue_floor_tiles_01",
    "terrazzo_tiles",
    "brushed_concrete_04",
    "blue_metal_plate",
    "dirty_carpet",
    "plaster_grey_04",
    "large_floor_tiles_02",
]

MAP_TARGETS = {
    "Diffuse": "diff_1k.jpg",
    "nor_gl": "nor_gl_1k.jpg",
    "arm": "arm_1k.jpg",
}

OUT_ROOT = "/home/antigravity/redactors-alibi/assets/environment/textures"
MANIFEST_PATH = "/home/antigravity/redactors-alibi/art_source/third_party/polyhaven/textures_manifest.json"
UA = {"User-Agent": "RedactorsAlibi-TexturePipeline/1.0"}


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=25) as resp:
        return json.loads(resp.read().decode("utf-8"))


def download_file(url: str, dest: str) -> int:
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if os.path.exists(dest) and os.path.getsize(dest) > 0:
        return os.path.getsize(dest)
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=45) as resp:
        data = resp.read()
    with open(dest, "wb") as f:
        f.write(data)
    return len(data)


def main() -> int:
    os.makedirs(OUT_ROOT, exist_ok=True)
    os.makedirs(os.path.dirname(MANIFEST_PATH), exist_ok=True)
    manifest = {"license": "CC0-1.0", "source": "https://polyhaven.com/textures", "textures": {}}
    failed = []
    for tex_id in TEXTURES:
        try:
            data = fetch_json(f"https://api.polyhaven.com/files/{tex_id}")
            tex_dir = os.path.join(OUT_ROOT, tex_id)
            os.makedirs(tex_dir, exist_ok=True)
            total_bytes = 0
            files_out = {}
            for map_key, out_name in MAP_TARGETS.items():
                sec = data.get(map_key, {})
                res = "1k" if "1k" in sec else sorted(sec.keys())[0]
                jpg_info = sec[res].get("jpg")
                if not jpg_info or "url" not in jpg_info:
                    raise RuntimeError(f"Missing {map_key}/{res}/jpg for {tex_id}")
                dest = os.path.join(tex_dir, out_name)
                sz = download_file(jpg_info["url"], dest)
                total_bytes += sz
                files_out[out_name] = {"map": map_key, "resolution": res, "bytes": sz}
            manifest["textures"][tex_id] = {
                "url": f"https://polyhaven.com/a/{tex_id}",
                "license": "CC0-1.0",
                "total_bytes": total_bytes,
                "files": files_out,
            }
            print(f"[OK] {tex_id}: {len(files_out)} maps, {total_bytes:,} bytes")
        except Exception as exc:
            print(f"[FAIL] {tex_id}: {exc}", file=sys.stderr)
            failed.append(tex_id)

    with open(MANIFEST_PATH, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, sort_keys=True)
    print(f"Done: {len(TEXTURES) - len(failed)}/{len(TEXTURES)} texture sets -> {OUT_ROOT}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
