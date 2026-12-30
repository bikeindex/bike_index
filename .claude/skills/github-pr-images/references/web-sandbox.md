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

**Probe through `commit_images.sh`, whose URLs are the shape the captures get.** The
rewrite keys on a raw URL's length — past ~155 characters (#5002) — which is why on #4935 a
short tag pointing at `bikebook.png` or an empty `tmp/pr_screenshots/` path posted intact
while every long capture URL was rewritten. The script hosts each file under a short
content-hash name, so its probe URL is as long as a capture's.

1. Make sure the `## Screenshots` comment exists — when it doesn't, create it with
   `add_issue_comment` and a body of just `## Screenshots`. Host
   `app/assets/images/logos/bikebook.png` with `commit_images.sh`, and **update** the comment with
   `update_issue_comment` to `## Screenshots` plus the `<img>` it printed, with
   `width="40"`.
2. Read it back with `get_comments`. It posted if the body still holds a literal
   `<img ` and no backtick sits beside the URL. It was rewritten if it holds `&lt;img`
   or a backtick before `https://`.
3. **Rewritten: stop.** Don't host or retry — every retry stacks another
   rewrite. Update the comment to a body with no URLs: `## Screenshots` and a line
   saying the screenshots couldn't be posted from this session (that goes through).
   Report to your caller that the sandbox's comment tools rewrite URLs, and skip the
   rest of this file.
4. **Posted: carry on.** The probe is the comment you edit in place with the real body.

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

Match each tag to its capture by `alt`, the file's own name; the `src` is named by
content hash. The blob stays reachable through the branch's history, so those URLs keep serving
after the deletion while the PR's **Files changed** stays empty.

**Post the tags verbatim — never rewrap them as `![](url)`.** Widths belong to the caller —
the `pr` skill's table wants `width="500"` desktop, `"250"` mobile. Post them with
`update_issue_comment` onto the probe's comment, and read it back.

**Call it once more after the probe, after every capture including the base branch's.** Each call costs
two commits and a push, and it refuses on a detached HEAD, so it can't run mid-checkout
anyway.

It also refuses outside the sandbox, on `main`, and on a **dirty index** (staged changes
ride into the screenshot commit and survive the cleanup). It stages blobs directly, so the
working tree is untouched.

## What it costs

The images live only in that branch's history. This repo squash-merges, so they
never reach `main` and no clone pays for them — but a deleted branch leaves them
unreachable and eventually collectable. **Good for review, not an archive**: for
permanence use a release asset uploaded by a workflow — the GitHub MCP tools this
session goes through can't upload one. Say in your summary that the screenshots
aren't archival.

## Posting, without `gh`

Where the session has no GitHub MCP tools but `gh api` answers REST, post with SKILL.md step 3's `gh api` commands instead of the table below — the GraphQL refusal doesn't reach them, and #5038's probe and post went through that way.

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
