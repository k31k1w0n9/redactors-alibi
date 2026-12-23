#!/usr/bin/env python3
"""Downloads 18 CC0 1.0 Poly Haven 1k glTF models (and their referenced .bin /
1k textures) into art_source/third_party/polyhaven/<asset_id>/ and records a
CC0 provenance manifest.
"""
import json
import os
import sys
import urllib.request

ASSETS = [
    "metal_office_desk",
    "desk_lamp_arm_01",
    "hanging_industrial_lamp",
    "drawer_cabinet",
    "modern_arm_chair_01",
    "tea_set_01",
    "power_box_01",
    "garden_gloves_01",
    "steel_frame_shelves_01",
    "hanging_picture_frame_01",
    "round_spectacles",
    "binder_notebook",
    "clipboard",
    "office_notepads",
    "stationery_supplies",
    "vintage_stapler",
    "wall_clock",
    "metal_trash_can",
]

OUT_ROOT = "/home/antigravity/redactors-alibi/art_source/third_party/polyhaven"
UA = {"User-Agent": "RedactorsAlibi-AssetPipeline/1.0"}


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=20) as resp:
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
    manifest = {"license": "CC0-1.0", "source": "https://polyhaven.com/models", "assets": {}}
    failed = []
    for asset_id in ASSETS:
        try:
            files_data = fetch_json(f"https://api.polyhaven.com/files/{asset_id}")
            gltf_sec = files_data.get("gltf", {})
            if not gltf_sec:
                raise RuntimeError("No gltf section")
            res = "1k" if "1k" in gltf_sec else sorted(gltf_sec.keys())[0]
            entry = gltf_sec[res]["gltf"]
            asset_dir = os.path.join(OUT_ROOT, asset_id)
            os.makedirs(asset_dir, exist_ok=True)
            gltf_url = entry["url"]
            gltf_name = os.path.basename(gltf_url)
            gltf_path = os.path.join(asset_dir, gltf_name)
            total_bytes = download_file(gltf_url, gltf_path)
            included = entry.get("include", {})
            downloaded_files = [gltf_name]
            for rel_path, meta in included.items():
                sub_url = meta["url"]
                # Skip huge extra textures? Keep .bin and all referenced 1k include files so glTF loads cleanly
                dest_sub = os.path.join(asset_dir, rel_path)
                total_bytes += download_file(sub_url, dest_sub)
                downloaded_files.append(rel_path)
            manifest["assets"][asset_id] = {
                "resolution": res,
                "gltf_file": gltf_name,
                "files_count": len(downloaded_files),
                "total_bytes": total_bytes,
                "url": f"https://polyhaven.com/a/{asset_id}",
                "license": "CC0-1.0",
            }
            print(f"[OK] {asset_id} ({res}): {len(downloaded_files)} files, {total_bytes:,} bytes")
        except Exception as exc:
            print(f"[FAIL] {asset_id}: {exc}", file=sys.stderr)
            failed.append(asset_id)

    manifest_path = os.path.join(OUT_ROOT, "manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, sort_keys=True)
    print(f"Done: {len(ASSETS) - len(failed)}/{len(ASSETS)} assets downloaded -> {manifest_path}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
