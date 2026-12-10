"""Print the Roblox moderation state of every uploaded icon and sound, from the upload manifests.

    python tools/asset_moderation.py

Reads GET /assets/v1/assets/{id} with ROBLOX_API_KEY (never printed) and writes the latest state
back into each upload_manifest.json, so the manifests show Approved / Rejected / Reviewing.
"""

import json
from pathlib import Path

import requests

from icon_upload import HEADERS, api_key, clean

ROOT = Path(__file__).resolve().parent.parent
MANIFESTS = [
    ROOT / "docs/v2/visual/art/icons/final_v1/upload_manifest.json",
    ROOT / "docs/v2/visual/art/icons/drawn_v1/upload_manifest.json",
    ROOT / "assets/audio/out/upload_manifest.json",
]


def main() -> None:
    key = api_key()
    totals: dict[str, int] = {}
    for path in MANIFESTS:
        if not path.exists():
            continue
        items = json.loads(path.read_text(encoding="utf-8"))
        for item in items:
            url = f"https://apis.roblox.com/assets/v1/assets/{item['asset_id']}?readMask=moderationResult"
            r = requests.get(url, headers={**HEADERS, "x-api-key": key}, timeout=60)
            if r.status_code != 200:
                state = f"HTTP {r.status_code}: {clean(r.text, key)[:120]}"
            else:
                state = (r.json().get("moderationResult") or {}).get("moderationState", "?")
                item["moderation_state"] = state
            totals[state] = totals.get(state, 0) + 1
            print(f"{path.parent.name:10} {item['slot']:16} {item['asset_id']:>16}  {state}")
        path.write_text(json.dumps(items, indent=2) + "\n", encoding="utf-8")
    print(totals)


if __name__ == "__main__":
    main()
