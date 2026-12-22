#!/usr/bin/env python3
"""Uploads audio/*.wav to Roblox once each; ids are remembered in audio/ids.json."""
import glob, json, os, sys, time, urllib.request, uuid

API = "https://apis.roblox.com/assets/v1/"
IDS = "audio/ids.json"

def call(url, data=None, headers=None):
    h = dict(headers or {})
    if url.startswith(API):
        h["x-api-key"] = os.environ["ROBLOX_API_KEY"]
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data, h), timeout=60) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"HTTP {e.code}: {e.read().decode(errors='replace')[:500]}")

def creator(universe):
    c = call(f"https://games.roblox.com/v1/games?universeIds={universe}")["data"][0]["creator"]
    return {("groupId" if c["type"] == "Group" else "userId"): str(c["id"])}

def start(path, name, owner):
    meta = {"assetType": "Audio", "displayName": "NZP " + name,
            "description": "NZ:P menu sound (c) NZ:P Team, CC BY-SA 4.0. github.com/nzp-team/assets",
            "creationContext": {"creator": owner}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.wav"\r\n'
            'Content-Type: audio/wav\r\n\r\n').encode() + open(path, "rb").read() + f"\r\n--{b}--\r\n".encode()
    return call(API + "assets", body, {"Content-Type": "multipart/form-data; boundary=" + b})["path"]

def main(universe):
    ids = json.load(open(IDS))
    def save():
        json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
    owner, failed = None, False
    for path in sorted(glob.glob("audio/*.wav")):
        name = os.path.basename(path)[:-4]
        entry = ids.get(name, {})
        if "id" in entry:
            continue
        try:
            if "operation" not in entry:  # never upload twice: monthly quota
                owner = owner or creator(universe)
                entry = ids[name] = {"operation": start(path, name, owner)}
                save()
            for _ in range(30):
                op = call(API + entry["operation"])
                if op.get("done"):
                    break
                time.sleep(4)
            else:
                raise RuntimeError("still processing; the next run checks again")
            if "response" not in op:
                del ids[name]
                save()
                raise RuntimeError(f"rejected: {op.get('error')}")
            ids[name] = {"id": int(op["response"]["assetId"])}
            save()
            print(f"{name}: rbxassetid://{ids[name]['id']}")
        except Exception as e:
            failed = True
            print(f"::error::{name}: " + " ".join(str(e).split()))
    sys.exit(1 if failed else 0)

if __name__ == "__main__":
    main(sys.argv[1])
