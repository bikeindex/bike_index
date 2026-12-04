#!/bin/bash
# Host images for a PR comment from the Claude Code web sandbox, when SKILL.md's
# upload is out of reach there.
#
#   bash .claude/skills/github-pr-images/assets/commit_images.sh tmp/pr_screenshots/*.png
#
# Commits the files to the current branch, then deletes them in a second commit,
# and prints <img> tags whose src is pinned to the FIRST commit's sha. Those keep
# serving after the deletion - the blob stays reachable through the branch's
# history - so the PR's Files changed stays empty while the images render.
#
# The images live only in the branch's history. This repo squash-merges, so they
# never reach main; once the branch is deleted they become unreachable, and the
# URLs last until GitHub garbage-collects them. Good enough for review, not an
# archive - see references/web-sandbox.md.
set -euo pipefail

[ "$#" -gt 0 ] || { echo "usage: $0 <image>..." >&2; exit 2; }

[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] ||
  { echo "not the web sandbox - upload with SKILL.md's endpoint" >&2; exit 1; }

ROOT=$(git rev-parse --show-toplevel)
BRANCH=$(git symbolic-ref --quiet --short HEAD) ||
  { echo "detached HEAD - check out the PR's branch first" >&2; exit 1; }
[ "$BRANCH" != "main" ] || { echo "refusing to commit images to main" >&2; exit 1; }

# Resolve each argument against the CURRENT directory before moving to the root,
# and carry it as a root-relative path: that is what the raw URL needs, so an
# absolute path would otherwise produce `…/<sha>//home/user/…` and 404.
for image in "$@"; do
  [ -f "$image" ] || { echo "no such file: $image" >&2; exit 1; }
done
mapfile -t PATHS < <(realpath --relative-to="$ROOT" -- "$@")
for relative in "${PATHS[@]}"; do
  case "$relative" in
    ../*) echo "outside the repository: $relative" >&2; exit 1 ;;
  esac
done
cd "$ROOT"

# A tracked path would be left deleted by the cleanup commit, not restored
TRACKED=$(git ls-files -- "${PATHS[@]}")
[ -z "$TRACKED" ] ||
  { echo "already tracked - pass throwaway copies under tmp/ instead: $TRACKED" >&2; exit 1; }

# Anything already staged would ride into the screenshot commit, which the
# cleanup commit then doesn't remove. A pathspec on the commits would scope them,
# but `git commit -- <paths>` re-reads the working tree and so commits nothing
# after `git rm --cached` below - a clean index is what keeps both honest.
git diff --cached --quiet ||
  { echo "the index has staged changes - commit or reset them first" >&2; exit 1; }

# The sandbox's comment tools rewrite a raw.githubusercontent.com URL past ~155
# characters (#5002), and frontend-screenshots' names - branch, page, timestamp -
# always run past it. So each file is hosted as a copy named by its content hash,
# and the <img> alt below keeps the original name for the caller to match on.
HOSTED=()
for relative in "${PATHS[@]}"; do
  hosted="tmp/h/$(sha256sum -- "$relative" | cut -c1-12).${relative##*.}"
  mkdir -p tmp/h
  cp -- "$relative" "$hosted"
  HOSTED+=("$hosted")
done

git add -f -- "${HOSTED[@]}"
git commit -q -m "Add PR screenshots

Deleted in the next commit; the URLs in the screenshots comment are pinned
to this commit's sha, so they keep resolving."
SHA=$(git rev-parse HEAD)

# The originals stay on disk, so a caller mid-sequence (a base-branch recapture)
# still has them; only the hosted copies go.
git rm -q --cached -- "${HOSTED[@]}"
rm -f -- "${HOSTED[@]}"
git commit -q -m "Remove PR screenshots

Keeps the PR's Files changed empty; the blobs stay reachable at ${SHA:0:12}."

git push -q origin "$BRANCH"

REPO=$(git remote get-url origin | sed -E 's#^.*github\.com[:/]##; s#\.git$##')
echo "hosted at $SHA (branch $BRANCH)"
# HTML rather than `![](url)`: the GitHub MCP server neutralizes a markdown image
# by backticking its URL, which posts an <img> with no src. Links and <img> survive.
# Encoding matters here too - a space or `#` in a filename truncates an unescaped src.
python3 - "$REPO" "$SHA" "${#PATHS[@]}" "${PATHS[@]}" "${HOSTED[@]}" <<'ENCODE'
import html, sys, urllib.parse
repo, sha, count, *rest = sys.argv[1:]
paths, hosted = rest[: int(count)], rest[int(count) :]
for path, copy in zip(paths, hosted):
    src = f"https://raw.githubusercontent.com/{repo}/{sha}/{urllib.parse.quote(copy)}"
    print(f'<img alt="{html.escape(path.rsplit("/", 1)[-1], quote=True)}" src="{src}" />')
ENCODE
