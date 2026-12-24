#!/usr/bin/env python3
"""Generates project-template/ and powerbi-agent-build.skill from the skill's source files.

python3 build.py          rebuild both
python3 build.py --check  change nothing; exit 1 if either is out of date
"""
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
NAME = "powerbi-agent-build"
ASSETS = ROOT / "assets" / "project"
GUIDES = ROOT / "references"
TEMPLATE = ROOT / "project-template"
PACKAGE = ROOT / f"{NAME}.skill"
JUNK = {".DS_Store", "Thumbs.db"}


def files_in(folder):
    return sorted(p for p in folder.rglob("*") if p.is_file() and p.name not in JUNK)


def template_name(rel):
    """Same renames as scripts/scaffold.ps1."""
    if rel in ("gitignore.txt", "gitattributes.txt"):
        return "." + rel[:-4]
    return "." + rel if rel.startswith(("claude/", "githooks/")) else rel


def is_script(name):
    """Git on a Mac only runs a hook that is marked executable."""
    return name.endswith("githooks/pre-commit")


def wanted_template():
    files = {template_name(p.relative_to(ASSETS).as_posix()): p.read_bytes() for p in files_in(ASSETS)}
    files.update({f"docs/guide/{p.name}": p.read_bytes() for p in sorted(GUIDES.glob("*.md"))})
    return files


def wanted_package():
    sources = [ROOT / "SKILL.md"]
    for folder in ("references", "scripts", "assets"):
        sources += files_in(ROOT / folder)
    return {f"{NAME}/{p.relative_to(ROOT).as_posix()}": p.read_bytes() for p in sources}


def current_template():
    return {p.relative_to(TEMPLATE).as_posix(): p.read_bytes() for p in files_in(TEMPLATE)}


def current_package():
    if not PACKAGE.exists():
        return {}
    with zipfile.ZipFile(PACKAGE) as z:
        return {n: z.read(n) for n in z.namelist() if not n.endswith("/")}


def differences(want, have):
    return sorted(n for n in want.keys() | have.keys() if want.get(n) != have.get(n))


def main():
    if sys.argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    template, package = wanted_template(), wanted_package()
    old_template = current_template()
    stale = [f"{TEMPLATE.name}/{n}" for n in differences(template, old_template)]
    stale_package = differences(package, current_package())
    stale += [f"{PACKAGE.name}: {n}" for n in stale_package]

    if sys.argv[1:]:
        if stale:
            print("Out of date. Run: python3 build.py", *stale, sep="\n  ")
            sys.exit(1)
        print("Up to date.")
        return

    # Files that no longer exist in the source are reported, not deleted.
    extra = sorted(old_template.keys() - template.keys())
    for name, data in template.items():
        if old_template.get(name) != data:
            path = TEMPLATE / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            if is_script(name):
                path.chmod(0o755)
    if stale_package:
        with zipfile.ZipFile(PACKAGE, "w") as z:
            for name, data in package.items():
                info = zipfile.ZipInfo(name)  # fixed date, so rebuilds don't differ
                info.compress_type = zipfile.ZIP_DEFLATED
                info.external_attr = (0o755 if is_script(name) else 0o644) << 16
                z.writestr(info, data)
    print(f"Template: {len(template)} files. Package: {len(package)} files. Updated: {len(stale) - len(extra)}.")
    if extra:
        print("Not in assets/project/ or references/. Move them there or delete them:", *extra, sep="\n  ")
        sys.exit(1)


if __name__ == "__main__":
    main()
