# Hosting images from the Claude Code web sandbox

SKILL.md's preflight sends you here when its upload is out of reach: no `gh`, or the
endpoint refused. This route commits the images to the PR's branch instead, and posts
through the GitHub MCP tools. It stands in for **all** of SKILL.md: step 1's PR lookup
and step 3's posting are the MCP calls below, the upload is one script, step 4 is
`curl`. The script hands back URLs before anything is posted, so the body is composed
with them rather than with local paths.

## Probe the posting before capturing

Posting is the last step and the only one a capture round can't recover from. In some
sessions (#4792) the comment tools rewrite every URL in a body: each wrapped in
backticks, `<img` escaped to `&lt;img`, plain and reference-style links alike, and
the footer appended. No retry or body form got past it, and nothing here deletes a
comment — so find out first, before any capture.

**Probe with `update_issue_comment`, the call the real post ends in.** On #4821
`add_issue_comment` left an `<img>` alone and `update_issue_comment` rewrote the same
kind of tag, so a probe created with `add_issue_comment` passed and the real post
failed after the whole capture round — leaving a comment that can never hold images.

**Probe with an image this session hosted, not one already in the repo.** On #4935 a
tag pointing at `bikebook.png` posted intact, at `main` or at any commit sha, and so did
one pointing at a `tmp/pr_screenshots/` path that held nothing — while every tag naming
a capture `commit_images.sh` had pushed was rewritten, through `update_issue_comment`
and `gh api -X PATCH` alike.

1. Make sure the `## Screenshots` comment exists — when it doesn't, create it with
   `add_issue_comment` and a body of just `## Screenshots`. Host a throwaway copy
   (`cp app/assets/images/logos/bikebook.png tmp/pr_screenshots/probe.png`, then
   `commit_images.sh` on that file alone, then `rm` it so the real call's
   `tmp/pr_screenshots/*.png` doesn't host it again), and **update** the comment with
   `update_issue_comment` to `## Screenshots` plus the `<img>` it printed, with
   `width="40"`.
2. Read it back with `get_comments`. It posted if the body still holds a literal
   `<img ` and no backtick sits beside the URL. It was rewritten if it holds `&lt;img`
   or a backtick before `https://`.
3. **Rewritten: stop.** Don't capture, host or retry — every retry stacks another
   rewrite. Update the comment to a body with no URLs: `## Screenshots` and a line
   saying the screenshots couldn't be posted from this session (that goes through).
   Then tell the user the sandbox's comment tools
   rewrite URLs, so the screenshots have to be attached by hand — once captured, send them the
   PNGs and the composed body — and skip the rest of this file.
4. **Posted: carry on.** The probe is the comment you edit in place with the real body.

**The rewrite keys on the URL's length.** On #5002 a hosted URL whose filename ran to 40
characters posted and one at 43 was rewritten, whatever the name said or the image held, and
`frontend-screenshots`' names (branch, page, timestamp) always run past it. That's why a short
probe passed and the captures didn't. `commit_images.sh` now hosts every file as
`tmp/h/<content hash>.<ext>`, with the original name in the `alt`, so a capture's URL is as short
as the probe's.

## Hosting

```bash
bash .claude/skills/github-pr-images/assets/commit_images.sh tmp/pr_screenshots/*.png
```

It commits the images, deletes them in a second commit, pushes once, and prints one
`<img>` per file pinned to the **first** commit's sha:

```
hosted at 9223ff3fa4… (branch claude/…)
<img alt="homepage-desktop.png" src="https://raw.githubusercontent.com/…/9223ff3fa4…/tmp/h/3f2a9c81d0e4.png" />
```

Match each tag to its capture by `alt`, the file's own name; the `src` is a hashed copy.
The blob stays reachable through the branch's history, so those URLs keep serving
after the deletion while the PR's **Files changed** stays empty.

**Post the tags verbatim — never rewrap them as `![](url)`.** Widths belong to the caller —
the `pr` skill's table wants `width="500"` desktop, `"250"` mobile. Post them with
`update_issue_comment` onto the probe's comment, and read it back.

**Call it once more after the probe, after every capture including the base branch's.** Each call costs
two commits and a push, and it refuses on a detached HEAD, so it can't run mid-checkout
anyway.

It also refuses outside the sandbox, on `main`, on a **tracked** path (the cleanup
commit would leave that deleted), and on a **dirty index** (staged changes ride into
the screenshot commit and survive the cleanup). `git rm --cached` keeps the files on
disk for a later recapture.

## What it costs

The images live only in that branch's history. This repo squash-merges, so they
never reach `main` and no clone pays for them — but a deleted branch leaves them
unreachable and eventually collectable. **Good for review, not an archive**: for
permanence use a release asset uploaded by a workflow — the GitHub MCP tools this
session goes through can't upload one. Say in your summary that the screenshots
aren't archival.

## Posting, without `gh`

Same rules as SKILL.md step 3 — one `## Screenshots` comment per PR, edited in place.
Find it the same way, by a body starting `## Screenshots` whoever posted it, paging
through `get_comments` since on a busy PR it won't be on the first page.

| SKILL.md | here |
| --- | --- |
| `gh pr view --json number` | `list_pull_requests`, `head: "bikeindex:<branch>"`, `state: "open"` |
| `gh api …/issues/N/comments` | `issue_read`, `method: "get_comments"` |
| `gh api …/issues/N/comments -F body=@…` | `add_issue_comment` |
| `gh api -X PATCH …/comments/ID` | `update_issue_comment` |

`add_issue_comment` appends a Claude Code attribution footer the `pr` skill forbids —
the tell is the session id in its link — and can backtick the URL inside an `<img src>`
too (#4474), leaving an image with no `src`. `update_issue_comment` can rewrite URLs
too (#4821), and in some sessions it and `gh api -X PATCH` append the footer as well
(#4935), which nothing here can strip — so create the comment with `## Screenshots`
alone, put the body in with an update once the probe has passed, then read it back.

## Verifying

Unlike `user-attachments` URLs these are plain public files, so `curl` settles it:

```bash
curl -sI "<url>" -o /dev/null -w '%{http_code} %{content_type}\n'   # want: 200 image/png
```

A `404` means the push didn't land, or the URL names a branch rather than the sha —
a branch ref stops resolving the moment the cleanup commit lands.
