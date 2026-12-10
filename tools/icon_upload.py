"""Upload icon renders through Open Cloud and wire the IDs into the game.

    python tools/icon_upload.py                 # upload docs/v2/visual/art/icons/render_v1/*.png
    python tools/icon_upload.py --apply         # also write the IDs into IconMap.luau

The API key is read from ROBLOX_API_KEY (process env, then the Windows user environment) and is
never printed, logged or written. Every ID comes from a completed GET /assets/v1/operations/{id};
none is guessed. Re-running skips slots already in the folder's upload_manifest.json.
Uploads land under the creator account below, the same one the round-3 icons used.
"""

import argparse
import json
import os
import re
import time
from pathlib import Path
from typing import Any

import requests

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "docs" / "v2" / "visual" / "art" / "icons"
ICON_MAP = ROOT / "src" / "shared" / "IconMap.luau"
ASSETS_URL = "https://apis.roblox.com/assets/v1/assets"
OPERATION_URL = "https://apis.roblox.com/assets/v1/operations/{id}"
CREATOR_USER_ID = "172146044"
HEADERS = {"User-Agent": "JuraganDesa-asset-pipeline/1.0"}


def api_key() -> str:
    key = os.environ.get("ROBLOX_API_KEY")
    if not key and os.name == "nt":
        import winreg

        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as handle:
                key = winreg.QueryValueEx(handle, "ROBLOX_API_KEY")[0]
        except OSError:
            key = None
    if not key:
        raise RuntimeError("ROBLOX_API_KEY is not set")
    return key


def clean(text: str, key: str) -> str:
    return text.replace(key, "[REDACTED]")[:300]


def post_asset(path: Path, name: str, description: str, key: str) -> tuple[int, Any]:
    request_json = json.dumps(
        {
            "assetType": "Image",
            "displayName": name,
            "description": description,
            "creationContext": {"creator": {"userId": CREATOR_USER_ID}},
        }
    )
    with path.open("rb") as handle:
        response = requests.post(
            ASSETS_URL,
            headers={**HEADERS, "x-api-key": key},
            files={"request": (None, request_json, "application/json"), "fileContent": (path.name, handle, "image/png")},
            timeout=120,
        )
    try:
        return response.status_code, response.json()
    except ValueError:
        return response.status_code, clean(response.text, key)


def wait_operation(operation_id: str, key: str) -> tuple[int, Any]:
    url = OPERATION_URL.format(id=operation_id)
    for _ in range(90):
        response = requests.get(url, headers={**HEADERS, "x-api-key": key}, timeout=60)
        if response.status_code != 200:
            return response.status_code, clean(response.text, key)
        body = response.json()
        if body.get("done") is True or body.get("error"):
            return 200, body
        time.sleep(2)
    return 408, {"error": "operation polling timed out"}


def upload(folder: Path, tag: str) -> dict[str, dict[str, Any]]:
    manifest_path = folder / "upload_manifest.json"
    by_slot: dict[str, dict[str, Any]] = {}
    if manifest_path.exists():
        by_slot = {item["slot"]: item for item in json.loads(manifest_path.read_text(encoding="utf-8"))}
    key = api_key()
    for path in sorted(p for p in folder.glob("*.png") if not p.name.startswith("contact_")):
        slot = path.stem
        if slot in by_slot:
            continue
        code, body = post_asset(path, f"jd_icon_{tag}_{slot}", f"Juragan Desa icon {tag} ({slot}).", key)
        if code not in (200, 201) or not isinstance(body, dict):
            print(f"stop at {slot}: HTTP {code}: {str(body)[:200]}")
            break
        op_id = body.get("operationId") or body.get("path", "").split("/")[-1]
        poll_code, result = wait_operation(str(op_id), key)
        response = result.get("response") if isinstance(result, dict) else None
        asset_id = response and response.get("assetId")
        if poll_code != 200 or not asset_id:
            print(f"stop at {slot}: operation HTTP {poll_code}: {str(result)[:200]}")
            break
        by_slot[slot] = {
            "slot": slot,
            "file": path.relative_to(ROOT).as_posix(),
            "asset_id": str(asset_id),
            "moderation_state": (response.get("moderationResult") or {}).get("moderationState")
            or response.get("moderationState"),
            "operation_id": str(op_id),
            "source": "AI-generated (Gemini) sheet, cut and cleaned by tools/icon_redraw.py",
        }
        manifest_path.write_text(json.dumps(list(by_slot.values()), indent=2) + "\n", encoding="utf-8")
        print(f"{slot}: {asset_id}")
    return by_slot


def apply_ids(by_slot: dict[str, dict[str, Any]]) -> int:
    text = ICON_MAP.read_text(encoding="utf-8")
    changed = 0
    for slot, item in by_slot.items():
        pattern = re.compile(r'(\{ id = )\d+(, slot = "' + re.escape(slot) + r'")')
        text, n = pattern.subn(r"\g<1>" + item["asset_id"] + r"\g<2>", text)
        changed += n
    ICON_MAP.write_text(text, encoding="utf-8")
    return changed


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dir", default="render_v1", help="folder under docs/v2/visual/art/icons")
    parser.add_argument("--tag", default="v1")
    parser.add_argument("--apply", action="store_true", help="write the IDs into IconMap.luau")
    args = parser.parse_args()
    by_slot = upload(ICONS / args.dir, args.tag)
    print(f"{len(by_slot)} slots have IDs in {args.dir}/upload_manifest.json")
    if args.apply:
        print(f"IconMap.luau: {apply_ids(by_slot)} slots set")


if __name__ == "__main__":
    main()
