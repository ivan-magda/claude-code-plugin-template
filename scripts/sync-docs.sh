#!/usr/bin/env bash
# sync-docs.sh: refresh the docs/ mirror from https://code.claude.com/docs/en/
#
# Usage: scripts/sync-docs.sh [report-file]
#
# - Downloads every page listed in scripts/docs-pages.txt as Markdown (<url>.md).
# - Overwrites a file only when its text changed in substance: image CDN URLs,
#   whose hashes change on every docs deploy, are ignored when comparing.
# - Keeps scripts/docs-pages.txt honest by reporting:
#     * pages that failed to download (removed upstream),
#     * pages whose URL now redirects elsewhere (moved, renamed, or merged),
#     * mirrored pages that dropped out of https://code.claude.com/docs/llms.txt,
#     * relevant pages in llms.txt that are neither mirrored nor listed as "skip".
# - Writes a Markdown report to the given file (default: stdout) and, under
#   GitHub Actions, sets the step outputs changed=true|false (anything to report)
#   and attention=true|false (the manifest needs a human: failed, moved, unlisted,
#   or new pages; these don't change docs/, so they can't open a pull request).

set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
DOCS="$ROOT/docs"
MANIFEST="${DOCS_MANIFEST:-$ROOT/scripts/docs-pages.txt}"
BASE="https://code.claude.com/docs/en"
REPORT="${1:-/dev/stdout}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Pages that count as "relevant" when looking for new ones in llms.txt.
RELEVANT='^(plugins/|plugin-|hooks|skills|sub-agents|mcp|settings|permission|commands|workflows|output-styles|statusline|channels|env-vars|tools-reference|claude-directory|agent-sdk/plugins)'

normalize() {
  # Drop the per-deploy hash segment and query string of image URLs.
  sed -E 's#(mintcdn\.com/claude-code/)[^/]+/#\1_/#g; s#(\.(svg|png|jpg|jpeg|gif|webp))\?[^) ]*#\1#g' "$1"
}

checked=0
changed=()
added=()
failed=()
moved=()

while read -r file path _; do
  case "$file" in ''|'#'*|skip) continue ;; esac
  checked=$((checked + 1))
  out="$TMP/page.md"
  if ! final=$(curl -fsSL --retry 3 --max-time 60 -o "$out" -w '%{url_effective}' "$BASE/$path.md"); then
    failed+=("$file ($BASE/$path)")
    continue
  fi
  if [ "$final" != "$BASE/$path.md" ]; then
    # Legacy names in the manifest point at the current URL, so any redirect here is news.
    moved+=("$file: $BASE/$path now redirects to ${final%.md}")
    continue
  fi
  if ! grep -q '^# ' "$out"; then
    failed+=("$file ($BASE/$path): response has no page title")
    continue
  fi
  dest="$DOCS/$file"
  if [ ! -f "$dest" ]; then
    mkdir -p "$(dirname "$dest")"
    cp "$out" "$dest"
    added+=("$file")
  elif ! cmp -s <(normalize "$dest") <(normalize "$out"); then
    cp "$out" "$dest"
    changed+=("$file")
  fi
done < "$MANIFEST"

# Compare the manifest with the official page index in both directions.
known=$(awk '!/^#/ && NF { print $2 }' "$MANIFEST")
mirrored=$(awk '!/^#/ && NF && $1 != "skip" { print $2 }' "$MANIFEST")
new_pages=()
unlisted=()
if curl -fsSL --retry 3 --max-time 60 -o "$TMP/llms.txt" "https://code.claude.com/docs/llms.txt"; then
  index=$(grep -oE "$BASE/[A-Za-z0-9_/-]+\.md" "$TMP/llms.txt" | sed "s#^$BASE/##; s#\.md\$##" | sort -u)
  while read -r p; do
    grep -qxF "$p" <<<"$known" || new_pages+=("$p")
  done < <(grep -E "$RELEVANT" <<<"$index")
  while read -r p; do
    grep -qxF "$p" <<<"$index" || unlisted+=("$p")
  done <<<"$mirrored"
else
  failed+=("llms.txt (could not check for new pages)")
fi

today=$(date -u +%Y-%m-%d)
if [ ${#changed[@]} -gt 0 ] || [ ${#added[@]} -gt 0 ]; then
  sed -i.bak -E "s/on \*\*[0-9]{4}-[0-9]{2}-[0-9]{2}\*\*/on **$today**/" "$DOCS/README.md" && rm -f "$DOCS/README.md.bak"
fi

list() { if [ $# -eq 0 ]; then echo "- none"; else printf -- '- `%s`\n' "$@"; fi; }
{
  echo "## Docs sync $today"
  echo
  echo "Checked $checked pages from scripts/docs-pages.txt against https://code.claude.com/docs/en/."
  echo
  echo "### Pages changed (${#changed[@]})"
  list ${changed[@]+"${changed[@]}"}
  echo
  echo "### Pages added (${#added[@]})"
  list ${added[@]+"${added[@]}"}
  echo
  echo "### Pages that failed to download (${#failed[@]})"
  echo "A failure usually means the page was removed or renamed upstream: update scripts/docs-pages.txt."
  list ${failed[@]+"${failed[@]}"}
  echo
  echo "### Pages that moved (${#moved[@]})"
  echo "The old URL redirects elsewhere: point the manifest line at the new path, or remove it if the page was merged into one already mirrored. The local file was left unchanged."
  list ${moved[@]+"${moved[@]}"}
  echo
  echo "### Mirrored pages missing from llms.txt (${#unlisted[@]})"
  echo "The page may have been retired even if its URL still answers: check it and update the manifest."
  list ${unlisted[@]+"${unlisted[@]}"}
  echo
  echo "### New relevant pages not mirrored (${#new_pages[@]})"
  echo "Add each to scripts/docs-pages.txt to mirror it, or as \`skip <path>\` to silence it."
  list ${new_pages[@]+"${new_pages[@]}"}
} > "$REPORT"

if [ -n "${GITHUB_OUTPUT:-}" ]; then
  if [ ${#changed[@]} -gt 0 ] || [ ${#added[@]} -gt 0 ] || [ ${#failed[@]} -gt 0 ] || [ ${#moved[@]} -gt 0 ] || [ ${#unlisted[@]} -gt 0 ] || [ ${#new_pages[@]} -gt 0 ]; then
    echo "changed=true" >> "$GITHUB_OUTPUT"
  else
    echo "changed=false" >> "$GITHUB_OUTPUT"
  fi
  if [ ${#failed[@]} -gt 0 ] || [ ${#moved[@]} -gt 0 ] || [ ${#unlisted[@]} -gt 0 ] || [ ${#new_pages[@]} -gt 0 ]; then
    echo "attention=true" >> "$GITHUB_OUTPUT"
  else
    echo "attention=false" >> "$GITHUB_OUTPUT"
  fi
fi
exit 0
