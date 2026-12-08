#!/bin/bash
# Host images for a PR comment from the Claude Code web sandbox, when SKILL.md's
# upload is out of reach there.
#
#   bash .claude/skills/github-pr-images/assets/commit_images.sh tmp/pr_screenshots/*.png
#
# Commits each file to the current branch as tmp/h/<content hash>.<ext>, deletes
# them in a second commit, and prints <img> tags - alt is the file's own name -
# whose src is pinned to the FIRST commit's sha. Those keep serving after the
# deletion - the blob stays reachable through the branch's history - so the PR's
# Files changed stays empty while the images render.
#
# The images live only in the branch's history. This repo squash-merges, so they
# never reach main; once the branch is deleted they become unreachable, and the
# URLs last until GitHub garbage-collects them. Good enough for review, not an
# archive - see references/web-sandbox.md.
set -euo pipefail

[ "$#" -gt 0 ] || { echo "usage: $0 <image>..." >&2; exit 2; }

[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] ||
  { echo "not the web sandbox - upload with SKILL.md's endpoint" >&2; exit 1; }

BRANCH=$(git symbolic-ref --quiet --short HEAD) ||
  { echo "detached HEAD - check out the PR's branch first" >&2; exit 1; }
[ "$BRANCH" != "main" ] || { echo "refusing to commit images to main" >&2; exit 1; }

# Anything already staged would ride into the screenshot commit, which the
# cleanup commit then doesn't remove.
git diff --cached --quiet ||
  { echo "the index has staged changes - commit or reset them first" >&2; exit 1; }

# The sandbox's comment tools rewrite a raw.githubusercontent.com URL past ~155
# characters (#5002), which frontend-screenshots' names always reach.
CACHEINFO=() HOSTED=() NAMES=()
for image in "$@"; do
  [ -f "$image" ] || { echo "no such file: $image" >&2; exit 1; }
  blob=$(git hash-object -w -- "$image")
  NAMES+=("${image##*/}")
  ext=${NAMES[-1]##*.}
  [[ $ext != "${NAMES[-1]}" && $ext =~ ^[[:alnum:]]+$ ]] || ext=png
  HOSTED+=("tmp/h/${blob:0:12}.$ext")
  CACHEINFO+=(--cacheinfo "100644,$blob,${HOSTED[-1]}")
done
cd "$(git rev-parse --show-toplevel)"

git update-index --add "${CACHEINFO[@]}"
git commit -q -m "Add PR screenshots

Deleted in the next commit; the URLs in the screenshots comment are pinned
to this commit's sha, so they keep resolving."
SHA=$(git rev-parse HEAD)

git rm -q --cached -- "${HOSTED[@]}"
git commit -q -m "Remove PR screenshots

Keeps the PR's Files changed empty; the blobs stay reachable at ${SHA:0:12}."

git push -q origin "$BRANCH"

REPO=$(git remote get-url origin | sed -E 's#^.*github\.com[:/]##; s#\.git$##')
echo "hosted at $SHA (branch $BRANCH)"
# HTML rather than `![](url)`: the GitHub MCP server neutralizes a markdown image
# by backticking its URL, which posts an <img> with no src. Links and <img> survive.
python3 - "$REPO" "$SHA" "${NAMES[@]}" "${HOSTED[@]}" <<'ENCODE'
import html, sys
repo, sha, *rest = sys.argv[1:]
for name, hosted in zip(rest[: len(rest) // 2], rest[len(rest) // 2 :]):
    src = f"https://raw.githubusercontent.com/{repo}/{sha}/{hosted}"
    print(f'<img alt="{html.escape(name, quote=True)}" src="{src}" />')
ENCODE
