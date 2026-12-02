#!/usr/bin/env python3
from collections import deque
import json
import os
import platform
import re
import shutil
import socket
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

HOME = Path.home()
GAMES_MNT = Path("/var/mnt/games")

STEAM_ROOTS = [
    HOME / ".local/share/Steam",
    HOME / ".steam/steam",
    HOME / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
]

EXTRA_STEAM_LIBS = [
    GAMES_MNT,
    GAMES_MNT / "SteamLibrary",
    GAMES_MNT / "Steam",
]

SKIP_DIRS = {
    "steamapps", "steamlibrary", "compatdata", "shadercache", "prefixes",
    "retroarch", ".git", ".cache", "node_modules", "__pycache__"
}

BLADE_KEYWORDS = {
    "PlayStation": ("playstation", "psx", "ps1", "ps2", "ps3", "ps4", "psp", "psvita", "vita", "duckstation", "pcsx2", "rpcs3"),
    "Nintendo": ("nintendo", "nes", "snes", "n64", "gamecube", "gc", "wii", "wiiu", "wii u", "switch", "gba", "gbc", "gb", "nds", "3ds", "dolphin", "cemu", "ryujinx"),
    "Xbox": ("xbox", "xbox360", "xbox 360", "ogxbox", "og xbox", "xemu", "xenia", "xbla"),
}

ROM_EXTS = {
    ".iso", ".chd", ".rvz", ".wua", ".nsp", ".xci", ".xiso", ".cci", ".zar", ".xex",
    ".nes", ".sfc", ".n64", ".z64", ".gba", ".cso", ".pbp", ".bin", ".cue", ".wbfs", ".3ds", ".nds"
}

def in_flatpak():
    return Path("/.flatpak-info").exists()

def host_cmd(cmd):
    if in_flatpak() and shutil.which("flatpak-spawn"):
        return ["flatpak-spawn", "--host"] + cmd
    return cmd

def has_flatpak(app_id: str):
    return (
        Path(f"/var/lib/flatpak/app/{app_id}").exists()
        or (HOME / f".local/share/flatpak/app/{app_id}").exists()
    )

def find_emulator_cmd(blade: str, folder_hint: str, file_path: str, marker: str = ""):
    hint = folder_hint.lower()
    ext = Path(file_path).suffix.lower()

    if blade == "Xbox":
        if any(k in hint for k in ("360", "xenia", "xbla")) or ext in (".xex", ".zar") or marker == "default.xex":
            for cand in ("xenia_canary", "xenia", str(HOME / ".local/bin/xenia_canary"), str(HOME / "Applications/xenia_canary")):
                if shutil.which(cand) or Path(cand).exists():
                    return [cand, file_path]
        if has_flatpak("app.xemu.xemu"):
            return ["flatpak", "run", "app.xemu.xemu", "-dvd_path", file_path]
        if shutil.which("xemu"):
            return ["xemu", "-dvd_path", file_path]

    elif blade == "PlayStation":
        if any(k in hint for k in ("ps2", "pcsx2")) and has_flatpak("net.pcsx2.PCSX2"):
            return ["flatpak", "run", "net.pcsx2.PCSX2", "--", file_path]
        if any(k in hint for k in ("ps1", "psx", "duckstation")) and has_flatpak("org.duckstation.DuckStation"):
            return ["flatpak", "run", "org.duckstation.DuckStation", "--", file_path]
        if any(k in hint for k in ("ps3", "rpcs3")) and has_flatpak("net.rpcs3.RPCS3"):
            return ["flatpak", "run", "net.rpcs3.RPCS3", file_path]
        if any(k in hint for k in ("psp", "ppsspp")) and has_flatpak("org.ppsspp.PPSSPP"):
            return ["flatpak", "run", "org.ppsspp.PPSSPP", file_path]

    elif blade == "Nintendo":
        if any(k in hint for k in ("gc", "gamecube", "wii", "dolphin")) and "wiiu" not in hint and "wii u" not in hint:
            if has_flatpak("org.DolphinEmu.dolphin-emu"):
                return ["flatpak", "run", "org.DolphinEmu.dolphin-emu", "-e", file_path]
        if any(k in hint for k in ("wiiu", "wii u", "cemu")) and has_flatpak("info.cemu.Cemu"):
            return ["flatpak", "run", "info.cemu.Cemu", "-g", file_path]
        if any(k in hint for k in ("switch", "ryujinx")) and has_flatpak("org.ryujinx.Ryujinx"):
            return ["flatpak", "run", "org.ryujinx.Ryujinx", file_path]

    return ["xdg-open", file_path]

def find_steam_root():
    for p in STEAM_ROOTS:
        if (p / "steamapps/libraryfolders.vdf").exists():
            return p
    return None

def parse_vdf_libs(vdf_path: Path):
    libs = []
    try:
        text = vdf_path.read_text(encoding="utf-8", errors="ignore")
        for m in re.finditer(r'"path"\s+"([^"]+)"', text):
            libs.append(Path(m.group(1)))
    except Exception:
        pass
    return libs

def parse_acf(path: Path):
    data = {}
    try:
        txt = path.read_text(encoding="utf-8", errors="ignore")
        for m in re.finditer(r'"([^"]+)"\s+"([^"]*)"', txt):
            data[m.group(1)] = m.group(2)
    except Exception:
        pass
    return data

def parse_steam_playtime(steam_root: Path):
    stats = {}
    if not steam_root:
        return stats
    userdata = steam_root / "userdata"
    if not userdata.exists():
        return stats
    for uid in userdata.iterdir():
        cfg = uid / "config/localconfig.vdf"
        if not cfg.exists():
            continue
        try:
            txt = cfg.read_text(encoding="utf-8", errors="ignore")
            for m in re.finditer(r'"(\d{3,10})"\s*\{([^{}]*)\}', txt):
                appid, body = m.group(1), m.group(2)
                lp = re.search(r'"LastPlayed"\s+"(\d+)"', body)
                pt = re.search(r'"Playtime"\s+"(\d+)"', body)
                if lp or pt:
                    stats[appid] = {
                        "last_played": int(lp.group(1)) if lp else 0,
                        "playtime_mins": int(pt.group(1)) if pt else 0,
                    }
        except Exception:
            pass
    return stats

def find_steam_art(steam_root: Path, appid: str):
    if not steam_root:
        return ""
    cache = steam_root / "appcache/librarycache"
    for name in ("header.jpg", "capsule_616x353.jpg", "library_hero.jpg", "library_600x900.jpg"):
        p = cache / appid / name
        if p.exists():
            return str(p)
        p2 = cache / f"{appid}_{name}"
        if p2.exists():
            return str(p2)
    app_dir = cache / appid
    if app_dir.exists():
        imgs = [p for p in app_dir.rglob("*.jpg") if "logo" not in p.name.lower()]
        for pref in ("header", "capsule", "library_hero", "library_600x900"):
            for p in imgs:
                if pref in p.name.lower():
                    return str(p)
        if imgs:
            return str(imgs[0])
    return ""

def scan_steam():
    games = []
    root = find_steam_root()
    play_stats = parse_steam_playtime(root)

    libs = []
    if root:
        libs.extend(parse_vdf_libs(root / "steamapps/libraryfolders.vdf"))
        libs.append(root)
    libs.extend(EXTRA_STEAM_LIBS)

    seen_libs = set()
    seen_apps = set()
    for lib in libs:
        try:
            rlib = lib.resolve()
        except Exception:
            rlib = lib
        if rlib in seen_libs:
            continue
        seen_libs.add(rlib)

        steamapps = rlib / "steamapps"
        if not steamapps.exists():
            continue
        for acf in steamapps.glob("appmanifest_*.acf"):
            meta = parse_acf(acf)
            appid = meta.get("appid")
            name = meta.get("name", "")
            if not appid or not name or appid in seen_apps:
                continue
            if any(skip in name for skip in ("Proton ", "Steam Linux Runtime", "Steamworks Common")):
                continue
            seen_apps.add(appid)
            st = play_stats.get(appid, {})
            games.append({
                "id": f"steam_{appid}",
                "appid": appid,
                "title": name,
                "blade": "Steam",
                "playtime_mins": st.get("playtime_mins", 0),
                "last_played": st.get("last_played", 0),
                "art": find_steam_art(root, appid),
                "quote": f"Installed in {steamapps}",
                "cmd": ["steam", "-applaunch", appid],
            })
    return games

def detect_retroarch():
    info = {
        "installed": False,
        "mode": "Not Installed",
        "config_dir": None,
        "launch_base": [],
        "cores_count": 0,
        "playlists_count": 0,
    }
    flatpak_cfg = HOME / ".var/app/org.libretro.RetroArch/config/retroarch"
    native_cfg = HOME / ".config/retroarch"

    if flatpak_cfg.exists() or has_flatpak("org.libretro.RetroArch"):
        info["installed"] = True
        info["mode"] = "Flatpak (org.libretro.RetroArch)"
        info["config_dir"] = flatpak_cfg
        info["launch_base"] = ["flatpak", "run", "org.libretro.RetroArch"]
    elif shutil.which("retroarch") or native_cfg.exists():
        info["installed"] = True
        info["mode"] = "Native"
        info["config_dir"] = native_cfg
        info["launch_base"] = ["retroarch"]

    if info["config_dir"] and info["config_dir"].exists():
        cores_dir = info["config_dir"] / "cores"
        if cores_dir.exists():
            info["cores_count"] = len(list(cores_dir.glob("*.so")))
        pl_dir = info["config_dir"] / "playlists"
        if pl_dir.exists():
            info["playlists_count"] = len([p for p in pl_dir.glob("*.lpl") if not p.name.startswith("content_")])
    return info

def parse_retroarch_cfg(cfg_path: Path):
    opts = {}
    if not cfg_path.exists():
        return opts
    try:
        for line in cfg_path.read_text(encoding="utf-8", errors="ignore").splitlines():
            m = re.match(r'^\s*([a-zA-Z0-9_]+)\s*=\s*"([^"]*)"', line)
            if m:
                k, v = m.group(1), m.group(2)
                if v.startswith("~/"):
                    v = str(HOME / v[2:])
                opts[k] = v
    except Exception:
        pass
    return opts

def sanitize_ra_thumb(name: str):
    return re.sub(r'[&*/:`<>?\\|]', "_", name)

def find_retroarch_thumb(thumbs_dir: Path, db_name: str, label: str):
    if not thumbs_dir or not thumbs_dir.exists():
        return ""
    system_name = db_name[:-4] if db_name.endswith(".lpl") else db_name
    safe_label = sanitize_ra_thumb(label)
    for folder in ("Named_Boxarts", "Named_Snaps", "Named_Titles"):
        for ext in (".png", ".jpg"):
            cand = thumbs_dir / system_name / folder / f"{safe_label}{ext}"
            if cand.exists():
                return str(cand)
    return ""

def scan_retroarch():
    ra = detect_retroarch()
    games = []
    if not ra["installed"] or not ra["config_dir"] or not ra["config_dir"].exists():
        return games, ra

    cfg = parse_retroarch_cfg(ra["config_dir"] / "retroarch.cfg")
    pl_dir = Path(cfg.get("playlist_directory", ra["config_dir"] / "playlists"))
    thumbs_dir = Path(cfg.get("thumbnails_directory", ra["config_dir"] / "thumbnails"))
    launch_base = ra["launch_base"]

    seen_roms = set()
    if pl_dir.exists():
        for lpl in sorted(pl_dir.glob("*.lpl")):
            if lpl.name.startswith("content_"):
                continue
            try:
                data = json.loads(lpl.read_text(encoding="utf-8", errors="ignore"))
                default_core = data.get("default_core_path", "DETECT")
                for item in data.get("items", []):
                    rom_path = item.get("path", "")
                    real_file = rom_path.split("#")[0]
                    if not rom_path or rom_path in seen_roms:
                        continue
                    seen_roms.add(rom_path)
                    label = item.get("label", Path(real_file).stem)
                    core_path = item.get("core_path", "DETECT")
                    if not core_path or core_path == "DETECT":
                        core_path = default_core
                    db_name = item.get("db_name", lpl.name)
                    core_name = item.get("core_name", "Auto Core")
                    cmd = list(launch_base)
                    if core_path and core_path != "DETECT":
                        cmd.extend(["-L", core_path])
                    cmd.append(real_file)
                    games.append({
                        "id": f"ra_{lpl.stem}_{len(games)}",
                        "title": label,
                        "blade": "RetroArch",
                        "playtime_mins": 0,
                        "last_played": 0,
                        "art": find_retroarch_thumb(thumbs_dir, db_name, label),
                        "quote": f"Playlist: {lpl.stem} • Core: {core_name}",
                        "cmd": cmd,
                    })
            except Exception:
                pass
    return games, ra

def scan_legendary():
    games = []
    if not shutil.which("legendary"):
        return games
    try:
        out = subprocess.check_output(["legendary", "list-installed", "--json"], text=True, timeout=5)
        for item in json.loads(out):
            app_name = item.get("app_name", "")
            title = item.get("title", app_name)
            games.append({
                "id": f"epic_{app_name}",
                "app_name": app_name,
                "title": title,
                "blade": "Epic Games",
                "installed": True,
                "playtime_mins": 0,
                "last_played": 0,
                "art": "",
                "quote": "Epic Games title (runs via umu-run + Proton)",
                "cmd": ["legendary", "launch", app_name],
            })
    except Exception:
        pass
    return games

def scan_gog_in_dir(base: Path):
    games = []
    if not base.exists():
        return games
    for info in base.glob("*/*/goggame-*.info"):
        try:
            data = json.loads(info.read_text(encoding="utf-8", errors="ignore"))
            title = data.get("name", info.parent.name)
            gid = str(data.get("gameId", info.parent.name))
            start_sh = info.parent / "start.sh"
            cmd = [str(start_sh)] if start_sh.exists() else ["xdg-open", str(info.parent)]
            games.append({
                "id": f"gog_{gid}",
                "gog_id": gid,
                "title": title,
                "blade": "GOG",
                "installed": True,
                "playtime_mins": 0,
                "last_played": 0,
                "art": "",
                "quote": f"DRM-Free GOG install in {info.parent}",
                "cmd": cmd,
            })
        except Exception:
            pass
    return games

def _matches_blade_dir(dir_name: str, blade: str) -> bool:
    low = dir_name.lower()
    return any(kw in low for kw in BLADE_KEYWORDS[blade])

def _find_console_dirs(blade: str):
    roots = [GAMES_MNT, HOME / "Emulation/roms", HOME / "Games", HOME / "ROMs"]
    found = []
    seen = set()
    q = deque()
    for r in roots:
        if r.exists():
            q.append((r, 0))
    while q:
        cur, depth = q.popleft()
        try:
            rc = cur.resolve()
        except Exception:
            rc = cur
        if rc in seen:
            continue
        seen.add(rc)

        if depth > 0 and _matches_blade_dir(cur.name, blade):
            found.append(cur)
            continue

        if depth >= 2:
            continue
        try:
            for sub in cur.iterdir():
                if not sub.is_dir():
                    continue
                low = sub.name.lower()
                if low.startswith(".") or low in SKIP_DIRS:
                    continue
                q.append((sub, depth + 1))
        except Exception:
            pass
    return found

def scan_console_blade(blade: str):
    games = []
    seen_paths = set()
    for folder in _find_console_dirs(blade):
        q = deque([(folder, 0)])
        while q:
            cur, depth = q.popleft()
            try:
                entries = sorted(cur.iterdir(), key=lambda p: p.name.lower())
            except Exception:
                continue

            if depth > 0 and blade == "Xbox":
                found_marker = False
                for marker in ("default.xex", "default.xbe"):
                    mpath = cur / marker
                    if mpath.exists() and str(mpath) not in seen_paths:
                        seen_paths.add(str(mpath))
                        games.append({
                            "id": f"rom_{blade}_{cur.name}_{len(games)}",
                            "title": cur.name.replace("_", " "),
                            "blade": blade,
                            "playtime_mins": 0,
                            "last_played": 0,
                            "art": "",
                            "quote": f"{blade} Folder ({cur.parent.name} • {marker})",
                            "cmd": find_emulator_cmd(blade, cur.parent.name, str(mpath), marker),
                        })
                        found_marker = True
                if found_marker:
                    continue

            for entry in entries:
                if entry.is_file() and entry.suffix.lower() in ROM_EXTS:
                    pstr = str(entry)
                    if pstr in seen_paths:
                        continue
                    seen_paths.add(pstr)
                    games.append({
                        "id": f"rom_{blade}_{entry.stem}_{len(games)}",
                        "title": entry.stem.replace("_", " "),
                        "blade": blade,
                        "playtime_mins": 0,
                        "last_played": 0,
                        "art": "",
                        "quote": f"{blade} ({cur.name} • {entry.suffix.upper()})",
                        "cmd": find_emulator_cmd(blade, cur.name, pstr),
                    })
                elif entry.is_dir() and depth < 2 and not entry.name.startswith("."):
                    q.append((entry, depth + 1))
    return games

def scan_umu_prefixes(target_blade: str = ""):
    games = []
    for root in [HOME / ".local/share/blades-launcher/prefixes", GAMES_MNT / "prefixes"]:
        for blade, sub in [("EA", "ea"), ("Ubisoft", "ubisoft")]:
            if target_blade and target_blade != blade:
                continue
            p = root / sub
            if p.exists():
                games.append({
                    "id": f"{sub}_client",
                    "title": f"Launch {blade} Prefix",
                    "blade": blade,
                    "installed": True,
                    "playtime_mins": 0,
                    "last_played": 0,
                    "art": "",
                    "quote": f"Isolated umu-run Proton prefix for {blade}",
                    "cmd": ["umu-run", "explorer.exe"],
                })
    return games

def merge_owned_store_games(blade: str, installed: list):
    cfg_dir = HOME / ".config/blades-launcher"
    cache_map = {"Epic Games": cfg_dir / "owned_epic.json", "GOG": cfg_dir / "owned_gog.json"}
    out = list(installed)
    for g in out:
        g["installed"] = True
    cfile = cache_map.get(blade)
    if not cfile or not cfile.exists():
        return out
    try:
        owned = json.loads(cfile.read_text(encoding="utf-8"))
        inst_keys = {g.get("title", "").lower() for g in out}
        inst_keys.update(g.get("app_name", "").lower() for g in out if g.get("app_name"))
        inst_keys.update(str(g.get("gog_id", "")) for g in out if g.get("gog_id"))
        for item in owned:
            tlow = item.get("title", "").lower()
            aname = item.get("app_name", "").lower()
            gid = str(item.get("gog_id", ""))
            if tlow in inst_keys or (aname and aname in inst_keys) or (gid and gid in inst_keys):
                continue
            item["installed"] = False
            if blade == "Epic Games":
                item["install_cmd"] = ["legendary", "install", item.get("app_name", ""), "--base-path", str(GAMES_MNT / "Epic" if GAMES_MNT.exists() else HOME / "Games/Epic")]
            elif blade == "GOG":
                item["install_cmd"] = ["xdg-open", "https://www.gog.com/en/account"]
            out.append(item)
    except Exception:
        pass
    return out

def get_store_status():
    try:
        import store_auth
        return store_auth.get_status()
    except Exception:
        return {"Epic Games": False, "GOG": False, "Ubisoft": False, "EA": False}

def scan_ubisoft_prefix():
    games = []
    for root in [HOME / ".local/share/blades-launcher/prefixes/ubisoft", GAMES_MNT / "prefixes/ubisoft"]:
        reg = root / "user.reg"
        if reg.exists():
            txt = reg.read_text(encoding="utf-8", errors="ignore")
            for m in re.finditer(r'Ubisoft\\\\Launcher\\\\Installs\\\\(\d+)\].*?"InstallDir"="([^"]+)"', txt, re.S):
                uid, idir = m.group(1), m.group(2)
                title = Path(idir.replace("\\\\", "/")).name or f"Ubisoft Game {uid}"
                games.append({
                    "id": f"ubi_{uid}",
                    "title": title,
                    "blade": "Ubisoft",
                    "installed": True,
                    "playtime_mins": 0,
                    "last_played": 0,
                    "art": "",
                    "quote": f"Installed in Ubisoft prefix (ID {uid})",
                    "cmd": ["umu-run", f"uplay://launch/{uid}/0"],
                })
    ubi_dir = GAMES_MNT / "Ubisoft"
    if ubi_dir.exists():
        for d in ubi_dir.iterdir():
            if d.is_dir() and d.name.lower() != "cache":
                games.append({
                    "id": f"ubi_dir_{d.name}",
                    "title": d.name,
                    "blade": "Ubisoft",
                    "installed": True,
                    "playtime_mins": 0,
                    "last_played": 0,
                    "art": "",
                    "quote": f"Installed in {d}",
                    "cmd": ["umu-run", "explorer.exe"],
                })
    return games or scan_umu_prefixes("Ubisoft")

def scan_ea_prefix():
    games = []
    for root in [HOME / ".local/share/blades-launcher/prefixes/ea", GAMES_MNT / "prefixes/ea"]:
        pd = root / "drive_c/ProgramData/EA Desktop"
        if pd.exists():
            for xml in pd.rglob("installerdata.xml"):
                try:
                    txt = xml.read_text(encoding="utf-8", errors="ignore")
                    m = re.search(r'<gameTitle[^>]*>([^<]+)</gameTitle>', txt)
                    title = m.group(1).strip() if m else xml.parent.parent.name
                    games.append({
                        "id": f"ea_{title}",
                        "title": title,
                        "blade": "EA",
                        "installed": True,
                        "playtime_mins": 0,
                        "last_played": 0,
                        "art": "",
                        "quote": "Installed in EA App prefix",
                        "cmd": ["umu-run", "explorer.exe"],
                    })
                except Exception:
                    pass
    ea_dir = GAMES_MNT / "EA"
    if ea_dir.exists():
        for d in ea_dir.iterdir():
            if d.is_dir():
                games.append({
                    "id": f"ea_dir_{d.name}",
                    "title": d.name,
                    "blade": "EA",
                    "installed": True,
                    "playtime_mins": 0,
                    "last_played": 0,
                    "art": "",
                    "quote": f"Installed in {d}",
                    "cmd": ["umu-run", "explorer.exe"],
                })
    return games or scan_umu_prefixes("EA")

def gather_system_specs(ra_info):
    specs = {}
    os_name = "Bazzite Linux"
    for p in (Path("/run/host/etc/os-release"), Path("/etc/os-release")):
        if p.exists():
            txt = p.read_text(encoding="utf-8", errors="ignore")
            m = re.search(r'PRETTY_NAME="([^"]+)"', txt)
            if m:
                os_name = m.group(1)
                break
    specs["os"] = os_name
    specs["kernel"] = platform.release()
    specs["hostname"] = socket.gethostname()
    specs["session"] = os.environ.get("XDG_CURRENT_DESKTOP", "Wayland") + (" (Gamescope)" if os.environ.get("GAMESCOPE_WAYLAND_DISPLAY") else "")

    cpu_model = platform.processor() or "x86_64 CPU"
    cpuinfo = Path("/proc/cpuinfo")
    if cpuinfo.exists():
        for line in cpuinfo.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.startswith("model name"):
                cpu_model = line.split(":", 1)[1].strip()
                break
    specs["cpu"] = f"{cpu_model} ({os.cpu_count() or 0} threads)"

    gpu_str = ""
    try:
        out = subprocess.check_output(
            host_cmd(["nvidia-smi", "--query-gpu=name,driver_version,memory.total", "--format=csv,noheader"]),
            text=True, timeout=2, stderr=subprocess.DEVNULL
        ).strip()
        if out:
            parts = [x.strip() for x in out.split(",")]
            if len(parts) >= 3:
                gpu_str = f"{parts[0]} ({parts[2]} VRAM • Driver {parts[1]})"
            else:
                gpu_str = out
    except Exception:
        pass
    specs["gpu"] = gpu_str

    meminfo = Path("/proc/meminfo")
    if meminfo.exists():
        mt = 0
        for line in meminfo.read_text().splitlines():
            if line.startswith("MemTotal:"):
                mt = int(line.split()[1])
                break
        specs["ram"] = f"{mt / 1048576.0:.1f} GB"
    else:
        specs["ram"] = "Unknown"

    disks = []
    for label, path in [("System /", Path("/")), ("Games (/var/mnt/games)", GAMES_MNT), ("Home", HOME)]:
        if path.exists():
            try:
                du = shutil.disk_usage(path)
                disks.append(f"{label}: {du.free // (1024**3)} GB free / {du.total // (1024**3)} GB total")
            except Exception:
                pass
    specs["storage"] = disks
    specs["retroarch"] = f"{ra_info['mode']} • {ra_info['cores_count']} cores • {ra_info['playlists_count']} playlists" if ra_info["installed"] else "Not Installed (flatpak install org.libretro.RetroArch)"
    return specs

def scan_blade(blade: str):
    if blade == "Steam":
        return scan_steam()
    if blade == "RetroArch":
        ra_games, _ = scan_retroarch()
        return ra_games
    if blade == "Epic Games":
        return merge_owned_store_games("Epic Games", scan_legendary())
    if blade == "GOG":
        return merge_owned_store_games("GOG", scan_gog_in_dir(GAMES_MNT) + scan_gog_in_dir(HOME / "Games"))
    if blade in ("PlayStation", "Nintendo", "Xbox"):
        return scan_console_blade(blade)
    if blade == "Ubisoft":
        return scan_ubisoft_prefix()
    if blade == "EA":
        return scan_ea_prefix()
    return []

def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--scan-blade":
        target = sys.argv[2]
        games = scan_blade(target)
        print(json.dumps({"blade": target, "games": games, "store_status": get_store_status()}))
        return

    if len(sys.argv) > 1 and sys.argv[1] == "--scan":
        ra_games, ra_info = scan_retroarch()
        all_games = (
            scan_steam()
            + ra_games
            + merge_owned_store_games("Epic Games", scan_legendary())
            + merge_owned_store_games("GOG", scan_gog_in_dir(GAMES_MNT) + scan_gog_in_dir(HOME / "Games"))
            + scan_console_blade("PlayStation")
            + scan_console_blade("Nintendo")
            + scan_console_blade("Xbox")
            + scan_ubisoft_prefix()
            + scan_ea_prefix()
        )
        specs = gather_system_specs(ra_info)
        print(json.dumps({"games": all_games, "specs": specs, "store_status": get_store_status()}))

if __name__ == "__main__":
    main()
