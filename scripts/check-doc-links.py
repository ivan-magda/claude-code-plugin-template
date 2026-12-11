#!/usr/bin/env python3
"""Check docs links in Markdown files against the local docs mirror.

Usage: scripts/check-doc-links.py <docs_dir> <file-or-dir>...

Errors (exit 1):
  BAD-ANCHOR     https://code.claude.com/docs/en/<page>#<anchor> names a heading the mirrored page doesn't have
  BAD-RELATIVE   a relative Markdown link points at a file that doesn't exist (skipped under templates/)
  OLD-DOCS-LINK  a docs.claude.com or docs.anthropic.com link
Warnings:
  NOT-MIRRORED   the linked page isn't in docs/, so its anchor can't be checked

Mirror file names follow scripts/docs-pages.txt (three legacy names map to newer URLs).
"""
import os
import re
import sys
import difflib

LEGACY = {
    "plugins/overview": "plugins.md",
    "plugins/manifest-reference": "plugins-reference.md",
    "plugins/create-marketplace": "plugin-marketplaces.md",
}
URL_RE = re.compile(r"https://code\.claude\.com/docs/en/([A-Za-z0-9_\-/]+?)(?:\.md)?(?:#([A-Za-z0-9_\-]+))?(?=[\s)\]>`'\",|]|$)")
REL_RE = re.compile(r"\]\((?!https?://|#|mailto:)([^)\s]+)\)")


def slug(text):
    t = text.strip().lower()
    t = re.sub(r"<[^>]+>", "", t)
    t = t.replace("`", "")
    t = re.sub(r"[^\w\s-]", "", t)
    t = re.sub(r"\s+", "-", t)
    return t.strip("-")


def anchors_for(path, cache={}):
    if path in cache:
        return cache[path]
    out = set()
    in_code = False
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if line.lstrip().startswith("```"):
                in_code = not in_code
                continue
            if in_code:
                continue
            m = re.match(r"^(#{1,6})\s+(.*?)\s*#*\s*$", line)
            if m:
                s = slug(m.group(2))
                out.add(s)
                out.add(re.sub(r"-+", "-", s))
    cache[path] = out
    return out


def page_file(docs, p):
    p = p.rstrip("/")
    if p in LEGACY:
        return os.path.join(docs, LEGACY[p])
    return os.path.join(docs, p + ".md")


def main():
    docs = sys.argv[1]
    bad = 0
    warn = 0
    files = []
    for arg in sys.argv[2:]:
        if os.path.isdir(arg):
            for r, _, fs in os.walk(arg):
                files += [os.path.join(r, x) for x in fs if x.endswith(".md")]
        else:
            files.append(arg)
    for f in sorted(files):
        in_templates = "/templates/" in f.replace(os.sep, "/")
        text = open(f, encoding="utf-8").read()
        for ln, line in enumerate(text.splitlines(), 1):
            for m in URL_RE.finditer(line):
                p, a = m.group(1), m.group(2)
                pf = page_file(docs, p)
                if not os.path.exists(pf):
                    print(f"{f}:{ln}: warning NOT-MIRRORED {p}")
                    warn += 1
                    continue
                if a:
                    anc = anchors_for(pf)
                    if a not in anc:
                        sug = difflib.get_close_matches(a, list(anc), n=2, cutoff=0.5)
                        print(f"{f}:{ln}: BAD-ANCHOR {p}#{a}  -> maybe {sug}")
                        bad += 1
            for m in ([] if in_templates else REL_RE.finditer(line)):
                target = m.group(1).split("#")[0]
                if not target:
                    continue
                tp = os.path.normpath(os.path.join(os.path.dirname(f), target))
                if not os.path.exists(tp):
                    print(f"{f}:{ln}: BAD-RELATIVE {target}")
                    bad += 1
            for m in re.finditer(r"https?://docs\.(claude|anthropic)\.com\S*", line):
                print(f"{f}:{ln}: OLD-DOCS-LINK {m.group(0)}")
                bad += 1
    print(f"-- {bad} error(s), {warn} warning(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
