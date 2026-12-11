#!/usr/bin/env python3
"""Check that the plugin-authoring skill mentions everything the docs list.

Usage: scripts/check-doc-coverage.py [repo-root]

For each pair below, every name the docs define (hook events, manifest fields,
frontmatter fields, marketplace fields) must appear in backticks in the skill
file that is the canonical home for it. A missing name usually means the docs
added something the skill doesn't cover yet. Exit 1 if anything is missing.
"""
import os
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..")
SKILL = os.path.join(ROOT, "plugins/plugin-development/skills/plugin-authoring")
DOCS = os.path.join(ROOT, "docs")


def section(path, heading_re):
    """Lines of the section whose heading matches, up to the next heading of the same or higher level."""
    out, level, in_code = [], None, False
    for line in open(path, encoding="utf-8"):
        bare = re.sub(r"^(>\s?)+", "", line).lstrip()
        if bare.startswith("```") or bare.startswith("~~~"):
            in_code = not in_code
        m = None if in_code else re.match(r"^(#+)\s+(.*)", line)
        if m:
            if level is not None and len(m.group(1)) <= level:
                break
            if level is None and re.search(heading_re, m.group(2)):
                level = len(m.group(1))
                continue
        if level is not None:
            out.append(line)
    return out


def table_names(lines, field_like=True):
    """Code spans in the first cell of each table row, plain or linked: `x` or [`x`](#x)."""
    names = set()
    for line in lines:
        if not line.startswith("|"):
            continue
        first = line.split("|")[1]
        if not re.match(r"^\s*\[?`", first):
            continue  # first cell isn't a field name (e.g. prose like "Starts with `claude-`")
        for name in re.findall(r"`([^`]+)`", first):
            if field_like and not re.match(r"^[a-z$][A-Za-z0-9_.$-]*$", name):
                continue  # skip paths, event names, and other non-field cells
            names.add(name)
    return names


def subheadings(lines):
    return {m.group(1) for l in lines if (m := re.match(r"^###\s+([A-Z][A-Za-z]+)\s*$", l))}


CHECKS = [
    ("hook events", lambda: subheadings(section(f"{DOCS}/hooks.md", r"^Hook events$")), "schemas/hooks-schema.md"),
    ("plugin.json fields", lambda: table_names(section(f"{DOCS}/plugins-reference.md", r"^Fields$")), "schemas/plugin-manifest.md"),
    ("skill frontmatter", lambda: table_names(section(f"{DOCS}/skills.md", r"^Frontmatter reference$")), "schemas/skill-agent-frontmatter.md"),
    ("agent frontmatter", lambda: table_names(section(f"{DOCS}/sub-agents.md", r"^Frontmatter reference$")), "schemas/skill-agent-frontmatter.md"),
    ("marketplace top-level fields", lambda: table_names(section(f"{DOCS}/plugins/marketplace-reference.md", r"^Top-level fields$")), "schemas/marketplace-schema.md"),
    ("marketplace plugin entry fields", lambda: table_names(section(f"{DOCS}/plugins/marketplace-reference.md", r"^Plugin entries$")), "schemas/marketplace-schema.md"),
]


def main():
    missing_total = 0
    for label, names_fn, target in CHECKS:
        names = names_fn()
        text = open(os.path.join(SKILL, target), encoding="utf-8").read()
        if not names:
            print(f"ERROR {label}: found nothing in the docs; the section heading may have changed")
            missing_total += 1
            continue
        missing = sorted(n for n in names if f"`{n}`" not in text)
        status = "ok" if not missing else "MISSING " + ", ".join(missing)
        print(f"{label} ({len(names)} in docs) -> {target}: {status}")
        missing_total += len(missing)
    print(f"-- {missing_total} missing")
    return 1 if missing_total else 0


if __name__ == "__main__":
    sys.exit(main())
