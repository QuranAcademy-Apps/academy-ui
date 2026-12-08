#!/usr/bin/env python3
"""Add the crawled second timetables to the tables file as «Name 1» places.

    python3 -I tool/prayer_tables/add_variants.py <dir with cities/*.json>

Replaces every earlier «-1» variant, so it can be re-run. Not added: a table
within a minute of the main one on at least 95% of days, and one whose sunrise
or sunset is far from the main table (wrong town or wrong time zone). Then run check_tables.py and
build_app_tables.py.
"""
import datetime
import hashlib
import json
import statistics
import sys
from pathlib import Path

TOOL = Path(__file__).resolve().parent
SOURCE = TOOL / "sources/namaz-times-cities-2026.json"
PROVENANCE = TOOL / "logs/provenance-internal.json"
# Not crawled itself: the site places it at the other town's coordinates and the
# December 2026 pages of both were identical (checked 2026-12-06).
BORROWED = {"магас": "ingushetia-nazran"}
SAME_MINUTES, SAME_SHARE, SANE_MINUTES = 1, 0.95, 20


def minutes(text):
    return int(text[:2]) * 60 + int(text[3:])


def days_of(crawl, year):
    days = []
    for month in range(1, 13):
        for day, times in crawl["months"].get(str(month)) or []:
            days.append({"date": datetime.date(year, month, day).isoformat(), "times": times})
    expected = (datetime.date(year + 1, 1, 1) - datetime.date(year, 1, 1)).days
    return days if len({d["date"] for d in days}) == len(days) == expected else None


def main(directory):
    doc = json.load(open(SOURCE, encoding="utf-8"))
    provenance = json.load(open(PROVENANCE, encoding="utf-8"))
    cities = [c for c in doc["cities"] if "variantOf" not in c]
    provenance = {k: v for k, v in provenance.items() if not k.endswith("-1")}
    variants, same, incomplete, missing, wrong = [], [], [], [], []
    for city in cities:
        if city["dataKind"] == "calculated":
            continue
        borrowed = BORROWED.get(city["id"])
        path = directory / "cities" / f"{borrowed or city['id']}.json"
        if not path.exists():
            missing.append(city["name"])
            continue
        crawl = json.load(open(path, encoding="utf-8"))
        days = days_of(crawl, doc["year"])
        if days is None:
            incomplete.append(city["name"])
            continue
        main_days = {d["date"]: d["times"] for d in city["days"]}
        diffs = [[minutes(a) - minutes(b) for a, b in zip(d["times"], main_days[d["date"]])]
                 for d in days if d["date"] in main_days]
        # Sunrise and Maghrib follow the sun: every table agrees roughly.
        if max(abs(statistics.median(row[i] for row in diffs)) for i in (1, 4)) > SANE_MINUTES:
            wrong.append(city["name"])
            continue
        close = sum(max(map(abs, row)) <= SAME_MINUTES for row in diffs)
        if close >= SAME_SHARE * len(diffs):
            same.append(city["name"])
            continue
        method = crawl.get("method") or ""
        label = "местный метод" if method != "ДУМ РФ" else "метод ДУМ РФ"
        digest = hashlib.sha256(json.dumps(days).encode()).hexdigest()
        ident = f"{city['id']}-1"
        variants.append({
            "id": ident,
            "name": f"{city['name']} 1",
            "variantOf": city["id"],
            "timeZone": city["timeZone"],
            "coverageStatus": "complete",
            "coverageStart": days[0]["date"],
            "coverageEnd": days[-1]["date"],
            "releaseStatus": "ownerApproved",
            "dataKind": "calculated",
            "source": {"name": f"Расчётная таблица ({label})", "url": None, "sha256": digest},
            "days": days,
        })
        provenance[ident] = {
            "name": f"{city['name']} 1",
            "original": {"name": f"sajda.com (метод: {method})",
                         "url": "https://sajda.com" + crawl["url"], "sha256": digest},
            "dataKind": "calculated",
            "basis": f"second-timetable, copied from {borrowed}" if borrowed else "second-timetable",
        }
    doc["cities"] = cities + variants
    doc["cityCount"] = len(doc["cities"])
    doc["completeCityCount"] = sum(c["coverageStatus"] == "complete" for c in doc["cities"])
    doc["partialCityCount"] = doc["cityCount"] - doc["completeCityCount"]
    SOURCE.write_text(json.dumps(doc, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    PROVENANCE.write_text(json.dumps(provenance, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"added {len(variants)} variants")
    for title, names in (("same as main", same), ("incomplete", incomplete), ("rejected as wrong", wrong), ("not found", missing)):
        print(f"{title} ({len(names)}): {', '.join(names)}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
