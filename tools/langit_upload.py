"""Upload the six faces of a painted sky (assets/langit) and print their IDs.

    python tools/langit_upload.py <folder with SkyboxFt.png ...> v1

Same key and creator account as tools/icon_upload.py. The IDs go into src/shared/SkyMapR6.luau and ASSET_MANIFEST.md.
"""

import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from icon_upload import api_key, post_asset, wait_operation

FACES = ("Bk", "Dn", "Ft", "Lf", "Rt", "Up")


def one(face: str) -> str:
    folder, tag, key = Path(sys.argv[1]), sys.argv[2], api_key()
    code, body = post_asset(folder / f"Skybox{face}.png", f"jd_langit_{tag}_{face}", "Painted sky with far mountains, original work", key)
    if code not in (200, 201):
        return f"{face}: HTTP {code} {str(body)[:200]}"
    _, result = wait_operation(str(body.get("operationId") or body["path"].split("/")[-1]), key)
    response = result.get("response") or {}
    return f"Skybox{face} = {response.get('assetId')}, -- {(response.get('moderationResult') or {}).get('moderationState')}"


if __name__ == "__main__":
    with ThreadPoolExecutor(3) as pool:
        print("\n".join(pool.map(one, FACES)))
