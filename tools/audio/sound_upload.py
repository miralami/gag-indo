"""Upload the OGG renders in assets/audio/out through Open Cloud and wire the IDs into Config/Audio.

    python tools/audio/sound_upload.py            # upload, record IDs in assets/audio/out/upload_manifest.json
    python tools/audio/sound_upload.py --apply    # also set the ids in src/shared/Config/Audio.luau

Same key handling as tools/icon_upload.py (ROBLOX_API_KEY, never printed). Every ID comes from a
completed Open Cloud operation; re-running skips slots already in the manifest.
"""

import argparse
import json
import re
import sys
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from icon_upload import ASSETS_URL, CREATOR_USER_ID, HEADERS, api_key, clean, wait_operation  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "assets" / "audio" / "out"
AUDIO_CONFIG = ROOT / "src" / "shared" / "Config" / "Audio.luau"


# What the asset page says about a slot that is not a Wikimedia Commons recording.
OWN = "Composed for the game (MIDI), played by the MIT-licensed MuseScore SoundFont, mixed in REAPER."
SOURCES = {"music_desa": OWN, "suari_desa": OWN}


def post_audio(path: Path, name: str, description: str, key: str):
    request_json = json.dumps(
        {
            "assetType": "Audio",
            "displayName": name,
            "description": description,
            "creationContext": {"creator": {"userId": CREATOR_USER_ID}},
        }
    )
    with path.open("rb") as handle:
        response = requests.post(
            ASSETS_URL,
            headers={**HEADERS, "x-api-key": key},
            files={"request": (None, request_json, "application/json"), "fileContent": (path.name, handle, "audio/ogg")},
            timeout=300,
        )
    try:
        return response.status_code, response.json()
    except ValueError:
        return response.status_code, clean(response.text, key)


def upload():
    manifest_path = OUT / "upload_manifest.json"
    by_slot = {}
    if manifest_path.exists():
        by_slot = {item["slot"]: item for item in json.loads(manifest_path.read_text(encoding="utf-8"))}
    key = api_key()
    for path in sorted(OUT.glob("*.ogg")):
        slot = path.stem
        if slot in by_slot:
            continue
        code, body = post_audio(path, f"jd_sound_{slot}", f"Juragan Desa sound bed ({slot}). " + SOURCES.get(slot, "Sources: Wikimedia Commons, see repo assets/audio/SOURCES.md."), key)
        if code not in (200, 201) or not isinstance(body, dict):
            print(f"stop at {slot}: HTTP {code}: {str(body)[:300]}")
            break
        op_id = body.get("operationId") or body.get("path", "").split("/")[-1]
        poll_code, result = wait_operation(str(op_id), key)
        response = result.get("response") if isinstance(result, dict) else None
        asset_id = response and response.get("assetId")
        if poll_code != 200 or not asset_id:
            print(f"stop at {slot}: operation HTTP {poll_code}: {str(result)[:300]}")
            break
        by_slot[slot] = {
            "slot": slot,
            "file": path.relative_to(ROOT).as_posix(),
            "asset_id": str(asset_id),
            "moderation_state": (response.get("moderationResult") or {}).get("moderationState"),
            "operation_id": str(op_id),
        }
        manifest_path.write_text(json.dumps(list(by_slot.values()), indent=2) + "\n", encoding="utf-8")
        print(f"{slot}: {asset_id}")
    return by_slot


def apply_ids(by_slot) -> int:
    text = AUDIO_CONFIG.read_text(encoding="utf-8")
    changed = 0
    for slot, item in by_slot.items():
        pattern = re.compile(r"(\n\t" + re.escape(slot) + r' = \{ group = "\w+", id = )\d+')
        text, n = pattern.subn(r"\g<1>" + item["asset_id"], text)
        changed += n
    AUDIO_CONFIG.write_text(text, encoding="utf-8")
    return changed


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    ids = upload()
    print(f"{len(ids)} slots have IDs")
    if args.apply:
        print(f"Config/Audio.luau: {apply_ids(ids)} slots set")
