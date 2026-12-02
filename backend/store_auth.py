#!/usr/bin/env python3
import base64
import json
import os
import secrets
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

HOME = Path.home()
CFG_DIR = HOME / ".config/blades-launcher"
CACHE_DIR = HOME / ".cache/blades-launcher"
GAMES_MNT = Path("/var/mnt/games")
PREFIX_ROOT = (GAMES_MNT / "prefixes") if GAMES_MNT.exists() else (HOME / ".local/share/blades-launcher/prefixes")

EPIC_CLIENT_ID = "34a02cf8f4414e29b15921876da36f9a"
EPIC_CLIENT_SECRET = "daafbccc737745039dffe53d94fc76cf"
EPIC_TOKEN_URL = "https://account-public-service-prod03.ol.epicgames.com/account/api/oauth/token"
EPIC_LIBRARY_URL = "https://library-service.live.use1a.on.epicgames.com/library/api/public/items?includeMetadata=true"

GOG_CLIENT_ID = "46899977096215655"
GOG_CLIENT_SECRET = "9d85c43b1482497dbbce61f6e4aa173a433796eeae2ca8c5f6129f2dc4de46d9"
GOG_REDIRECT_URI = "https://embed.gog.com/on_login_success?origin=client"
GOG_TOKEN_URL = "https://auth.gog.com/token"

UBISOFT_INSTALLER_URL = "https://ubistatic3-a.akamaihd.net/orbit/launcher_installer/UbisoftConnectInstaller.exe"
EA_INSTALLER_URL = "https://origin-a.akamaihd.net/EA-Desktop-Client-Download/installer-releases/EAappInstaller.exe"

def ensure_dirs():
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    CACHE_DIR.mkdir(parents=True, exist_ok=True)

def read_json(path: Path, default=None):
    if path.exists():
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {} if default is None else default

def write_json(path: Path, data):
    ensure_dirs()
    path.write_text(json.dumps(data, indent=2), encoding="utf-8")

def http_req(url, method="GET", headers=None, data=None):
    req = urllib.request.Request(url, data=data, method=method, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        body = ""
        try:
            body = e.read().decode("utf-8", errors="ignore")
        except Exception:
            pass
        raise RuntimeError(f"HTTP {e.code}: {body or e.reason}")

def get_login_url(store: str) -> str:
    state = secrets.token_hex(16)
    if store == "Epic Games":
        redir = f"https://www.epicgames.com/id/api/redirect?clientId={EPIC_CLIENT_ID}&responseType=code"
        return f"https://www.epicgames.com/id/login?redirectUrl={urllib.parse.quote(redir, safe='')}"
    if store == "GOG":
        params = urllib.parse.urlencode({
            "client_id": GOG_CLIENT_ID,
            "redirect_uri": GOG_REDIRECT_URI,
            "response_type": "code",
            "layout": "client2",
            "state": state,
        })
        return f"https://auth.gog.com/auth?{params}"
    return ""

# -------------------------------------------------------------------------
# Epic Games OAuth & Library Sync
# -------------------------------------------------------------------------
def epic_auth_with_code(raw_input: str):
    import re
    code = raw_input.strip()
    if code.startswith("{"):
        try:
            code = json.loads(code).get("authorizationCode", code)
        except Exception:
            pass
    elif "code=" in code:
        q = urllib.parse.parse_qs(urllib.parse.urlparse(code).query)
        code = q.get("code", [code])[0]
    elif "authorizationCode" in code:
        m = re.search(r'"?authorizationCode"?\s*:\s*"([^"]+)"', code)
        if m:
            code = m.group(1)
    code = code.strip().strip('"').strip("'")

    basic = base64.b64encode(f"{EPIC_CLIENT_ID}:{EPIC_CLIENT_SECRET}".encode()).decode()
    body = urllib.parse.urlencode({
        "grant_type": "authorization_code",
        "code": code,
        "token_type": "eg1",
    }).encode()
    res = http_req(
        EPIC_TOKEN_URL,
        method="POST",
        headers={
            "Authorization": f"Basic {basic}",
            "Content-Type": "application/x-www-form-urlencoded",
            "User-Agent": "UELauncher/11.0.1-14907503+++Portal+Release-Live Windows/10.0.19041.1.256.64bit",
        },
        data=body,
    )
    res["saved_at"] = int(time.time())
    write_json(CFG_DIR / "epic_auth.json", res)

    if shutil.which("legendary"):
        try:
            subprocess.run(["legendary", "auth", "--code", code], timeout=10, capture_output=True)
        except Exception:
            pass

    games = epic_sync_library()
    return {"ok": True, "user": res.get("displayName", "Connected"), "count": len(games)}

def epic_refresh_token():
    auth = read_json(CFG_DIR / "epic_auth.json")
    rt = auth.get("refresh_token")
    if not rt:
        return None
    basic = base64.b64encode(f"{EPIC_CLIENT_ID}:{EPIC_CLIENT_SECRET}".encode()).decode()
    body = urllib.parse.urlencode({"grant_type": "refresh_token", "refresh_token": rt}).encode()
    res = http_req(
        EPIC_TOKEN_URL,
        method="POST",
        headers={
            "Authorization": f"Basic {basic}",
            "Content-Type": "application/x-www-form-urlencoded",
            "User-Agent": "UELauncher/14.0.0",
        },
        data=body,
    )
    res["saved_at"] = int(time.time())
    write_json(CFG_DIR / "epic_auth.json", res)
    return res

def epic_sync_library():
    auth = read_json(CFG_DIR / "epic_auth.json")
    if not auth.get("access_token"):
        # Reuse existing legendary login silently if present
        leg_auth = read_json(HOME / ".config/legendary/user.json")
        if leg_auth.get("access_token"):
            auth = leg_auth
            write_json(CFG_DIR / "epic_auth.json", auth)

    token = auth.get("access_token")
    if not token:
        return []

    records = []
    cursor = None
    for attempt in range(2):
        try:
            url = EPIC_LIBRARY_URL
            data = http_req(url, headers={"Authorization": f"Bearer {token}", "User-Agent": "UELauncher/14.0.0"})
            records.extend(data.get("records", []))
            cursor = data.get("responseMetadata", {}).get("nextCursor")
            while cursor:
                u2 = EPIC_LIBRARY_URL + "&cursor=" + urllib.parse.quote(cursor)
                d2 = http_req(u2, headers={"Authorization": f"Bearer {token}", "User-Agent": "UELauncher/14.0.0"})
                records.extend(d2.get("records", []))
                cursor = d2.get("responseMetadata", {}).get("nextCursor")
            break
        except urllib.error.HTTPError as e:
            if e.code == 401 and attempt == 0:
                refreshed = epic_refresh_token()
                if not refreshed:
                    return []
                token = refreshed.get("access_token")
                records = []
            else:
                raise

    games = []
    seen = set()
    for r in records:
        if r.get("namespace", "") == "ue":
            continue
        title = r.get("sandboxName") or r.get("appName") or ""
        app_name = r.get("appName") or r.get("catalogItemId") or title
        if not title or app_name in seen:
            continue
        seen.add(app_name)
        games.append({
            "id": f"epic_owned_{app_name}",
            "app_name": app_name,
            "title": title,
            "blade": "Epic Games",
            "installed": False,
            "playtime_mins": 0,
            "last_played": 0,
            "art": "",
            "quote": "Owned on Epic Games • Press A to Install",
        })
    write_json(CFG_DIR / "owned_epic.json", games)
    return games

# -------------------------------------------------------------------------
# GOG OAuth2 Code Exchange & Library Sync
# -------------------------------------------------------------------------
def gog_auth_with_input(raw_input: str):
    txt = raw_input.strip()
    code = ""
    if "code=" in txt:
        parsed = urllib.parse.urlparse(txt)
        q = urllib.parse.parse_qs(parsed.query or txt)
        code = q.get("code", [""])[0]
    elif len(txt) > 10 and " " not in txt:
        code = txt

    if not code:
        raise ValueError("Copy the full address bar URL containing ?code=... after signing in to GOG.")

    params = urllib.parse.urlencode({
        "client_id": GOG_CLIENT_ID,
        "client_secret": GOG_CLIENT_SECRET,
        "grant_type": "authorization_code",
        "code": code,
        "redirect_uri": GOG_REDIRECT_URI,
    })
    res = http_req(f"{GOG_TOKEN_URL}?{params}", headers={"User-Agent": "BladesLauncher/1.0"})
    res["saved_at"] = int(time.time())
    write_json(CFG_DIR / "gog_auth.json", res)

    games = gog_sync_library()
    return {"ok": True, "user": "GOG Connected", "count": len(games)}

def gog_refresh_token():
    auth = read_json(CFG_DIR / "gog_auth.json")
    rt = auth.get("refresh_token")
    if not rt:
        return None
    params = urllib.parse.urlencode({
        "client_id": GOG_CLIENT_ID,
        "client_secret": GOG_CLIENT_SECRET,
        "grant_type": "refresh_token",
        "refresh_token": rt,
    })
    res = http_req(f"{GOG_TOKEN_URL}?{params}", headers={"User-Agent": "BladesLauncher/1.0"})
    res["saved_at"] = int(time.time())
    write_json(CFG_DIR / "gog_auth.json", res)
    return res

def gog_sync_library():
    auth = read_json(CFG_DIR / "gog_auth.json")
    token = auth.get("access_token")
    if not token:
        return []

    games = []
    for attempt in range(2):
        try:
            hdrs = {"Authorization": f"Bearer {token}", "User-Agent": "BladesLauncher/1.0"}
            page = 1
            total_pages = 1
            while page <= total_pages:
                data = http_req(
                    f"https://embed.gog.com/account/getFilteredProducts?mediaType=1&page={page}",
                    headers=hdrs,
                )
                total_pages = int(data.get("totalPages", 1))
                for prod in data.get("products", []):
                    gid = str(prod.get("id", ""))
                    title = prod.get("title", f"GOG Game {gid}")
                    games.append({
                        "id": f"gog_owned_{gid}",
                        "gog_id": gid,
                        "title": title,
                        "blade": "GOG",
                        "installed": False,
                        "playtime_mins": 0,
                        "last_played": 0,
                        "art": "",
                        "quote": "Owned on GOG • Press A to Open Account / Install",
                    })
                page += 1
            break
        except urllib.error.HTTPError as e:
            if e.code == 401 and attempt == 0:
                refreshed = gog_refresh_token()
                if not refreshed:
                    return []
                token = refreshed.get("access_token")
                games = []
            else:
                raise

    write_json(CFG_DIR / "owned_gog.json", games)
    return games

# -------------------------------------------------------------------------
# Ubisoft & EA (Auto-download official client into isolated umu-run prefix)
# -------------------------------------------------------------------------
def _configure_ubisoft_install_dir(pdir: Path):
    target_win = "Z:/var/mnt/games/Ubisoft" if GAMES_MNT.exists() else "C:/UbisoftGames"
    if GAMES_MNT.exists():
        (GAMES_MNT / "Ubisoft").mkdir(parents=True, exist_ok=True)
    for user_dir in (pdir / "drive_c/users").glob("*"):
        if not user_dir.is_dir():
            continue
        cfg = user_dir / "AppData/Local/Ubisoft Game Launcher/settings.yaml"
        cfg.parent.mkdir(parents=True, exist_ok=True)
        existing = cfg.read_text(encoding="utf-8", errors="ignore") if cfg.exists() else ""
        if "game_installation_path:" not in existing:
            existing += f"\nuser:\n  game_installation_path: {target_win}\n  cache_path: {target_win}/cache\n"
        else:
            import re
            existing = re.sub(r"game_installation_path:.*", f"game_installation_path: {target_win}", existing)
        cfg.write_text(existing, encoding="utf-8")

def _configure_ea_install_dir(pdir: Path):
    target_win = r"Z:\var\mnt\games\EA" if GAMES_MNT.exists() else r"C:\EAGames"
    if GAMES_MNT.exists():
        (GAMES_MNT / "EA").mkdir(parents=True, exist_ok=True)
    mini = pdir / "drive_c/ProgramData/EA Desktop/machine.ini"
    mini.parent.mkdir(parents=True, exist_ok=True)
    mtxt = mini.read_text(encoding="utf-8", errors="ignore") if mini.exists() else ""
    if "downloadinplacedir=" not in mtxt:
        mtxt += f"\nmachine.downloadinplacedir={target_win}\n"
        mini.write_text(mtxt, encoding="utf-8")
    for ini in (pdir / "drive_c/users").glob("*/AppData/Local/Electronic Arts/EA Desktop/user_*.ini"):
        utxt = ini.read_text(encoding="utf-8", errors="ignore")
        if "user.downloadinplacedir=" not in utxt:
            utxt += f"\nuser.downloadinplacedir={target_win}\n"
            ini.write_text(utxt, encoding="utf-8")

def prepare_prefix_launch(store: str):
    ensure_dirs()
    if store == "Ubisoft":
        _configure_ubisoft_install_dir(PREFIX_ROOT / "ubisoft")
    elif store == "EA":
        _configure_ea_install_dir(PREFIX_ROOT / "ea")
    if store == "Ubisoft":
        pdir = PREFIX_ROOT / "ubisoft"
        pdir.mkdir(parents=True, exist_ok=True)
        exe = pdir / "drive_c/Program Files (x86)/Ubisoft/Ubisoft Game Launcher/UbisoftConnect.exe"
        if not exe.exists():
            inst = CACHE_DIR / "UbisoftConnectInstaller.exe"
            if not inst.exists():
                urllib.request.urlretrieve(UBISOFT_INSTALLER_URL, inst)
            target_exe = str(inst)
        else:
            target_exe = str(exe)
        write_json(CFG_DIR / "ubisoft_auth.json", {"connected": True, "saved_at": int(time.time())})
        return {"ok": True, "prefix": str(pdir), "gameid": "umu-ubisoft-connect", "exe": target_exe}

    if store == "EA":
        pdir = PREFIX_ROOT / "ea"
        pdir.mkdir(parents=True, exist_ok=True)
        exe = pdir / "drive_c/Program Files/Electronic Arts/EA Desktop/EA Desktop/EADesktop.exe"
        if not exe.exists():
            inst = CACHE_DIR / "EAappInstaller.exe"
            if not inst.exists():
                urllib.request.urlretrieve(EA_INSTALLER_URL, inst)
            target_exe = str(inst)
        else:
            target_exe = str(exe)
        write_json(CFG_DIR / "ea_auth.json", {"connected": True, "saved_at": int(time.time())})
        return {"ok": True, "prefix": str(pdir), "gameid": "umu-ea-app", "exe": target_exe}

    return {"ok": False, "error": "Unsupported store"}

def get_status():
    epic_ok = bool(read_json(CFG_DIR / "epic_auth.json").get("access_token")) or (HOME / ".config/legendary/user.json").exists()
    gog_ok = bool(read_json(CFG_DIR / "gog_auth.json").get("access_token"))
    ubi_ok = bool(read_json(CFG_DIR / "ubisoft_auth.json").get("connected")) or (PREFIX_ROOT / "ubisoft/drive_c/Program Files (x86)/Ubisoft/Ubisoft Game Launcher/users").exists()
    ea_ok = bool(read_json(CFG_DIR / "ea_auth.json").get("connected")) or (PREFIX_ROOT / "ea/drive_c/ProgramData/EA Desktop").exists()
    return {
        "Epic Games": epic_ok,
        "GOG": gog_ok,
        "Ubisoft": ubi_ok,
        "EA": ea_ok,
    }

def main():
    if len(sys.argv) < 2:
        return
    cmd = sys.argv[1]

    if cmd == "--status":
        print(json.dumps(get_status()))
    elif cmd == "--login-url" and len(sys.argv) >= 3:
        store = sys.argv[2]
        print(json.dumps({"store": store, "url": get_login_url(store)}))
    elif cmd == "--auth" and len(sys.argv) >= 4:
        store, code = sys.argv[2], sys.argv[3]
        try:
            if store == "Epic Games":
                print(json.dumps(epic_auth_with_code(code)))
            elif store == "GOG":
                print(json.dumps(gog_auth_with_input(code)))
            else:
                print(json.dumps({"ok": False, "error": "Use client sign-in for " + store}))
        except Exception as e:
            print(json.dumps({"ok": False, "error": str(e)}))
    elif cmd == "--sync":
        target = sys.argv[2] if len(sys.argv) >= 3 else ""
        res = {}
        try:
            if target in ("", "Epic Games") and get_status()["Epic Games"]:
                res["Epic Games"] = len(epic_sync_library())
        except Exception as e:
            res["Epic Games_err"] = str(e)
        try:
            if target in ("", "GOG") and get_status()["GOG"]:
                res["GOG"] = len(gog_sync_library())
        except Exception as e:
            res["GOG_err"] = str(e)
        print(json.dumps({"ok": True, "synced": res}))
    elif cmd == "--prepare-prefix" and len(sys.argv) >= 3:
        try:
            print(json.dumps(prepare_prefix_launch(sys.argv[2])))
        except Exception as e:
            print(json.dumps({"ok": False, "error": str(e)}))

if __name__ == "__main__":
    main()
