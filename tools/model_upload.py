"""Upload one model file (GLB or FBX) through Open Cloud and print its asset ID.

    python tools/model_upload.py assets/rumah_warga/rumah_warga.glb jd_rumah_warga "description"

Same key handling and creator account as tools/icon_upload.py (ROBLOX_API_KEY, never printed).
Each run creates a new permanent asset: record the ID in ASSET_MANIFEST.md and do not re-run.
"""

import json
import sys
from pathlib import Path

import requests

from icon_upload import ASSETS_URL, CREATOR_USER_ID, HEADERS, api_key, clean, wait_operation

TYPES = {".glb": "model/gltf-binary", ".fbx": "model/fbx"}


def main() -> None:
    path, name, description = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
    key = api_key()
    request_json = json.dumps(
        {
            "assetType": "Model",
            "displayName": name,
            "description": description,
            "creationContext": {"creator": {"userId": CREATOR_USER_ID}},
        }
    )
    with path.open("rb") as handle:
        response = requests.post(
            ASSETS_URL,
            headers={**HEADERS, "x-api-key": key},
            files={"request": (None, request_json, "application/json"), "fileContent": (path.name, handle, TYPES[path.suffix])},
            timeout=300,
        )
    if response.status_code not in (200, 201):
        raise SystemExit(f"HTTP {response.status_code}: {clean(response.text, key)}")
    body = response.json()
    operation = str(body.get("operationId") or body.get("path", "").split("/")[-1])
    print(f"operation {operation}")
    code, result = wait_operation(operation, key)
    done = result.get("response") if isinstance(result, dict) else None
    if code != 200 or not done or not done.get("assetId"):
        raise SystemExit(f"operation HTTP {code}: {clean(str(result), key)}")
    print(f"assetId {done['assetId']} moderation {(done.get('moderationResult') or {}).get('moderationState')}")


if __name__ == "__main__":
    main()
