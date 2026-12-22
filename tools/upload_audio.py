#!/usr/bin/env python3
"""Uploads audio/*.wav and *.mp3 to Roblox once each; ids are remembered in audio/ids.json."""
import glob, json, os, sys, time, urllib.request, uuid

API = "https://apis.roblox.com/assets/v1/"
IDS = "audio/ids.json"
TXT = "audio/uploaded.txt"  # "name id" per line; anything listed is never uploaded again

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
    """Repo variable first, then Open Cloud, then the public games list."""
    for var, key in (("ROBLOX_CREATOR_USER_ID", "userId"), ("ROBLOX_CREATOR_GROUP_ID", "groupId")):
        if os.environ.get(var):
            return {key: os.environ[var]}
    try:
        u = call(f"https://apis.roblox.com/cloud/v2/universes/{universe}",
                 headers={"x-api-key": os.environ.get("ROBLOX_API_KEY", "")})
        for field, key in (("user", "userId"), ("group", "groupId")):
            if u.get(field):
                return {key: u[field].split("/")[-1]}
    except Exception as e:
        print("Open Cloud universe lookup failed: " + " ".join(str(e).split()))
    c = call(f"https://games.roblox.com/v1/games?universeIds={universe}")["data"][0]["creator"]
    if not c.get("id") or c.get("type") not in ("User", "Group"):
        raise RuntimeError("cannot find the game owner: set the ROBLOX_CREATOR_USER_ID or ROBLOX_CREATOR_GROUP_ID repo variable")
    return {("groupId" if c["type"] == "Group" else "userId"): str(c["id"])}

def start(path, name, owner):
    meta = {"assetType": "Audio", "displayName": "NZP " + name,
            "description": "NZ:P audio (c) NZ:P Team, CC BY-SA 4.0. github.com/nzp-team/assets",
            "creationContext": {"creator": owner}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\n'
            f'Content-Type: audio/{"mpeg" if path.endswith(".mp3") else "wav"}\r\n\r\n').encode() + open(path, "rb").read() + f"\r\n--{b}--\r\n".encode()
    return call(API + "assets", body, {"Content-Type": "multipart/form-data; boundary=" + b})["path"]

def main(universe):
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
    if os.path.exists(TXT):
        for line in open(TXT):
            parts = line.split()
            if len(parts) == 2 and parts[1].isdigit():
                ids[parts[0]] = {"id": int(parts[1])}
    def save():
        json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
        with open(TXT, "w") as f:
            f.writelines(f"{n} {e['id']}\n" for n, e in sorted(ids.items()) if "id" in e)
    owner, failed = None, False
    for path in sorted(glob.glob("audio/*.wav") + glob.glob("audio/*.mp3")):
        name = os.path.splitext(os.path.basename(path))[0]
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
    save()  # keeps the txt complete even when nothing new was uploaded
    sys.exit(1 if failed else 0)

if __name__ == "__main__":
    main(sys.argv[1])
