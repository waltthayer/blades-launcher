#!/usr/bin/env python3
import html
import json
import re
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

CACHE_FILE = Path.home() / ".cache/blades-launcher/free_games.json"

GAMERPOWER_RSS = "https://www.gamerpower.com/feeds/giveaways"
EPIC_FREE_API = "https://store-site-backend-static-ipv4.ak.epicgames.com/freeGamesPromotions?locale=en-US&country=US&allowCountries=US"

def map_blade(platform_txt: str, link: str = "") -> str:
    low = (platform_txt + " " + link).lower()
    if "epic" in low:
        return "Epic Games"
    if "steam" in low:
        return "Steam"
    if "gog" in low:
        return "GOG"
    if "ubisoft" in low or "uplay" in low:
        return "Ubisoft"
    if "origin" in low or "ea app" in low or "ea.com" in low:
        return "EA"
    if "playstation" in low or "ps4" in low or "ps5" in low:
        return "PlayStation"
    if "xbox" in low:
        return "Xbox"
    if "nintendo" in low or "switch" in low:
        return "Nintendo"
    return "PC / Other"

def clean_html(raw: str) -> str:
    txt = re.sub(r"<[^>]+>", " ", raw or "")
    return re.sub(r"\s+", " ", html.unescape(txt)).strip()

def fetch_epic_free():
    items = []
    try:
        req = urllib.request.Request(EPIC_FREE_API, headers={"User-Agent": "BladesLauncher/1.0"})
        with urllib.request.urlopen(req, timeout=10) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        elems = data.get("data", {}).get("Catalog", {}).get("searchStore", {}).get("elements", [])
        for el in elems:
            promos = el.get("promotions") or {}
            active = promos.get("promotionalOffers") or []
            if not active:
                continue
            price_info = el.get("price", {}).get("totalPrice", {})
            if int(price_info.get("discountPrice", 1)) != 0:
                continue
            title = el.get("title", "Epic Free Game")
            slug = el.get("productSlug") or el.get("urlSlug") or ""
            for m in el.get("catalogNs", {}).get("mappings", []) or []:
                if m.get("pageSlug"):
                    slug = m["pageSlug"]
                    break
            url = f"https://store.epicgames.com/en-US/p/{slug}" if slug else "https://store.epicgames.com/en-US/free-games"
            art_url = ""
            for img in el.get("keyImages", []):
                if img.get("type") in ("OfferImageWide", "Thumbnail", "DieselStoreFrontWide"):
                    art_url = img.get("url", "")
                    break
            items.append({
                "id": f"free_epic_{el.get('id', title)}",
                "title": f"[FREE] {title}",
                "blade": "Epic Games",
                "source": "Epic Games Store",
                "quote": clean_html(el.get("description", "Free this week on Epic Games Store")),
                "url": url,
                "art_url": art_url,
            })
    except Exception:
        pass
    return items

def fetch_gamerpower_rss():
    items = []
    try:
        req = urllib.request.Request(GAMERPOWER_RSS, headers={"User-Agent": "BladesLauncher/1.0"})
        with urllib.request.urlopen(req, timeout=12) as resp:
            xml_bytes = resp.read()
        root = ET.fromstring(xml_bytes)
        for node in root.findall("./channel/item"):
            title = (node.findtext("title") or "").strip()
            link = (node.findtext("link") or "").strip()
            desc = clean_html(node.findtext("description") or "")
            cats = " ".join((c.text or "") for c in node.findall("category"))
            blade = map_blade(title + " " + cats, link)
            art_url = ""
            enc = node.find("enclosure")
            if enc is not None:
                art_url = enc.attrib.get("url", "")
            if not title:
                continue
            items.append({
                "id": f"free_rss_{len(items)}",
                "title": title,
                "blade": blade,
                "source": cats or "RSS Giveaway Feed",
                "quote": desc[:240],
                "url": link,
                "art_url": art_url,
            })
    except Exception:
        pass
    return items

def get_feed(force: bool = False):
    if not force and CACHE_FILE.exists():
        try:
            cached = json.loads(CACHE_FILE.read_text(encoding="utf-8"))
            if time.time() - cached.get("fetched_at", 0) < 900 and cached.get("items"):
                return cached["items"]
        except Exception:
            pass

    epic_items = fetch_epic_free()
    rss_items = fetch_gamerpower_rss()
    seen = {x["title"].lower().replace("[free] ", "") for x in epic_items}
    merged = list(epic_items)
    for r in rss_items:
        norm = r["title"].lower()
        if not any(s in norm for s in seen if len(s) > 4):
            merged.append(r)

    CACHE_FILE.parent.mkdir(parents=True, exist_ok=True)
    CACHE_FILE.write_text(json.dumps({"fetched_at": int(time.time()), "items": merged}, indent=2), encoding="utf-8")
    return merged

def main():
    force = "--force" in sys.argv
    items = get_feed(force=force)
    print(json.dumps({"items": items}))

if __name__ == "__main__":
    main()
