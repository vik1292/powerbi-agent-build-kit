#!/usr/bin/env python3
"""Makes the invented pilot data and the answers it should give. No real people, clinics or visits.

python3 pilot/make_data.py          write the files
python3 pilot/make_data.py --check  change nothing; exit 1 if a file differs
"""
import random
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
MINIMUM = 11  # made up for the pilot
CLINICS = [  # key, name, region, people, share of visits missed
    (1, "Alder", "North", 150, 0.20),
    (2, "Birch", "North", 130, 0.12),
    (3, "Cedar", "South", 140, 0.16),
    (4, "Dogwood", "South", 24, 0.10),  # small on purpose: too few people for a clinic cut
]


def make_visits():
    rnd = random.Random(2026)
    visits = []
    for month in range(1, 7):
        for key, _, _, people, missed in CLINICS:
            for i in range(people):
                if rnd.random() > 0.55:
                    continue
                day = 1 + int(rnd.random() * 28)
                roll = rnd.random()
                status = "NoShow" if roll < missed else "Cancelled" if roll < missed + 0.10 else "Completed"
                cancelled = ""
                if status == "Cancelled":
                    # The same day or up to six days before, never before the 1st of the month
                    cancelled = f"2026-{month:02d}-{max(1, day - int(rnd.random() * 7)):02d} 09:00:00"
                visits.append([key * 1000 + i, key, f"2026-{month:02d}-{day:02d}", status, cancelled])
    visits.sort(key=lambda v: (v[2], v[1], v[0]))
    return [[n, *v] for n, v in enumerate(visits, 1)]


def answers(visits):
    """For each metric: cut, group, value, cell_n. A cut with a small group is left out."""
    clinic = {c[0]: c for c in CLINICS}
    cuts = {
        "total": lambda v: "all",
        "month": lambda v: v[3][:7],
        "clinic": lambda v: clinic[v[2]][1],
        "region": lambda v: clinic[v[2]][2],
    }
    out = {"no-shows": [], "completed-visits": [], "no-show-rate": []}
    for cut, group_of in cuts.items():
        seen = defaultdict(lambda: {"NoShow": [], "Completed": []})
        for v in visits:
            if v[4] in ("NoShow", "Completed"):
                seen[group_of(v)][v[4]].append(v[1])
        rows = {name: [] for name in out}
        for group, s in sorted(seen.items()):
            missed, done = s["NoShow"], s["Completed"]
            rows["no-shows"].append([cut, group, len(missed), len(set(missed))])
            rows["completed-visits"].append([cut, group, len(done), len(set(done))])
            rate = f"{len(missed) / (len(missed) + len(done)):.4f}"
            rows["no-show-rate"].append([cut, group, rate, min(len(set(missed)), len(set(done)))])
        for name, found in rows.items():
            if min(r[3] for r in found) >= MINIMUM:
                out[name] += found
    return out


def csv(header, rows):
    return "\n".join([header] + [",".join(str(c) for c in r) for r in rows]) + "\n"


def main():
    if sys.argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    visits = make_visits()
    files = {
        "project/data/visit.csv": csv("visit_key,person_key,clinic_key,visit_date,status,cancelled_at", visits),
        "project/data/clinic.csv": csv("clinic_key,clinic_name,region", [c[:3] for c in CLINICS]),
    }
    for name, rows in answers(visits).items():
        files[f"expected/{name}_sql.csv"] = csv("cut,group,value,cell_n", rows)
    stale = [n for n, text in files.items() if not (HERE / n).exists() or (HERE / n).read_text(encoding="utf-8") != text]
    if sys.argv[1:]:
        print("Out of date: " + ", ".join(stale) if stale else "Pilot data is up to date.")
        sys.exit(bool(stale))
    for name in stale:
        (HERE / name).parent.mkdir(parents=True, exist_ok=True)
        (HERE / name).write_text(files[name], encoding="utf-8", newline="\n")
    print(f"{len(visits)} visits. Wrote {len(stale)} files.")


if __name__ == "__main__":
    main()
