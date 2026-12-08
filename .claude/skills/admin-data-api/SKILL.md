---
name: admin-data-api
description: >-
  Read live production data from Bike Index through the admin OAuth token —
  Sidekiq and PgHero status, and the user-submitted bug reports — the same
  data as the cookie-gated dashboards, but agent-friendly JSON. Trigger when
  the user asks about production queue depth, job backlog, retries/dead jobs,
  running Sidekiq processes, or Postgres health (slow/blocked queries, index
  usage, unused/invalid indexes, connection counts, table/db sizes,
  vacuum/transaction-id danger) — and wants the *live* answer from production
  rather than logs or Honeybadger. Also trigger for anything about bug reports
  users have emailed in: what's been reported, searching/filtering them by
  status, tag or membership, or tagging one / linking it to the PR that fixes
  it. Also trigger when a request returns 401/expired and the AdminData token
  needs refreshing/re-authorizing. Not for reading log files (use
  production-log-inspection) or aggregated exception triage (bin/binx_hb).
---

# AdminData production API

Production JSON reachable with the admin OAuth token:

- `GET https://bikeindex.org/api/admin_data/sidekiq` → `AdminData::SidekiqStatus`: `stats`, per-queue `queues`, running `processes`, `retries_by_class`, `dead_by_class`.
- `GET https://bikeindex.org/api/admin_data/pghero` → `AdminData::PgheroStatus`: `query_stats` and `slow_queries` (captured history since `query_stats_since`, 24h, not the live 5-minute bucket), `database_size`, connection/query health, index usage, unused/invalid/duplicate indexes, sequence/txid/autovacuum danger, `settings`, etc. Each metric is captured independently, so a failed one comes back as `{ "error": ... }` in its slot instead of blanking the payload.
- `GET /admin/bug_reports.json`, `GET /admin/bug_reports/:id.json`, `PATCH /admin/bug_reports/:id` and `POST /admin/bug_reports/email` → the bug reports users email in (see below).
- `GET /admin/bikes/missing_manufacturer.json` → `get missing_manufacturers` (the most common `manufacturer_other` strings, `per_page` of them — 1,000 by default), `GET /admin/manufacturers.json` → `get manufacturers` (every manufacturer with its autocomplete `priority`; takes the index's `search_with_websites`/`search_with_logos`), `POST /admin/manufacturers.json` → `create-manufacturers`, and `PATCH /admin/manufacturers/:slug.json` → `update-manufacturer`.
- `GET /admin/duplicate_bikes.json` and `GET /admin/duplicate_bikes/serial.json?reference_bike_id=` → the duplicate registration review queues and comparisons (see below).

`create-manufacturers` reads a JSON array on stdin and skips any name that already finds a manufacturer:

```
.claude/skills/admin-data-api/scripts/admin_data.rb create-manufacturers <<'JSON'
[{"name": "Zoomo", "website": "https://zoomo.com", "frame_maker": true, "motorized_only": true}]
JSON
```

Auth is a Bearer token gated on the admin Doorkeeper app **and** a superuser ability named for the controller (`admin_data`, `bug_reports`, `bikes`, `manufacturers`, `duplicate_bikes`; a universal ability covers all). Controllers: `app/controllers/api/admin_data_controller.rb` and the actions admin controllers name in `token_accessible` (`Admin::TokenAccessible` turns the token away from the rest); auth concern: `app/controllers/concerns/api/token_authenticatable.rb`.

All operations go through the helper:

```
.claude/skills/admin-data-api/scripts/admin_data.rb <command>
```

## Fetch data

```
.claude/skills/admin-data-api/scripts/admin_data.rb get sidekiq
.claude/skills/admin-data-api/scripts/admin_data.rb get pghero
```

It reads `ADMIN_DATA_TOKEN` from `.env.development`, calls production (a Conductor workspace's copy has no token — run the base checkout's script instead, under mise's Ruby: `"$(mise which ruby)" <base>/.claude/skills/admin-data-api/scripts/admin_data.rb get pghero`), and prints `HTTP <status>` then the JSON body. Pipe the body to `jq` for specific fields. Tokens live 1 hour; on a **401** the script auto-refreshes (see below) and retries once, so a normal `get` just works. A **403** means the token's user lacks the superuser ability for that controller, or the token is from the wrong app. Any other non-200 prints the response and exits non-zero.

Ignore the sidekiq dead set (`dead_size`, `dead_by_class`) — it's a large lifetime accumulation the endpoint caps at `{"too_large": …}`, not actionable here. Don't report it.

### Health-check flow

For a general "how's production" check, use one command:

```
.claude/skills/admin-data-api/scripts/admin_data.rb check
```

It fetches sidekiq then pghero and prints a `summary:` line and an `OK`/`ABNORMAL` verdict for each. Relay it straight through: if both are OK, say "nothing abnormal"; only spell out the reasons an ABNORMAL verdict lists. The verdict logic lives in the script — what it counts as abnormal:

- **Sidekiq**: a queue with `latency > 30` (a real backlog, not transient depth), `size > 400`, or `paused`; `retry_size > 0`; no worker processes; or all workers quiet.
- **PgHero**: a real metric `error` (the disabled-feature `"System stats not enabled"` doesn't count), non-empty `long_running_queries`/`blocked_queries`, a danger metric (`sequence_danger`, `transaction_id_danger`, `autovacuum_danger`), `invalid_indexes`, or `index_hit_rate < 0.90`. Hit rates otherwise, `table_hit_rate`, and `unused_indexes`/`duplicate_indexes` are informational. Under the verdict it lists PgHero's slow queries (≥20 ms average over ≥100 calls) — never part of the verdict, so read them yourself.

## Bug reports

```
.claude/skills/admin-data-api/scripts/admin_data.rb get bug_reports search_status=all per_page=10
.claude/skills/admin-data-api/scripts/admin_data.rb show-bug-report 42
.claude/skills/admin-data-api/scripts/admin_data.rb update-bug-report 42 tags=search,broken github_pull_request=4064 status=resolved
.claude/skills/admin-data-api/scripts/admin_data.rb email-bug-reports 42 43 <<< 'Fixed, thanks!'
```

`get bug_reports` takes any filter the index takes as `key=value` — `Admin::BugReportsController#matching_bug_reports` is the list, plus `sort`/`direction`, `per_page`/`page` and `period`/`start_time`/`end_time`. What it won't tell you: `search_status` defaults to the investigate statuses, so pass `all` (or one of `BugReport.statuses`) to reach the rest, and a `search_tag` or `search_receiver` nothing has matches nothing rather than being ignored. `search_feedback_type=any` matches the reports submitted as feedback, and `search_feedback_type=<feedback_type>` (`message`, `bikebook_correction`, …) those of one type. They carry a `feedback_id` rather than a tag, and the feedback's `feedback_hash` — where a Bike Book correction's `vehicles` and `page_url` are, rather than its body. It returns `bug_reports`, `page`, `per_page`, `total_count`.

`show-bug-report` returns the one report — the same fields the index lists, plus its `replies` (ours `outbound`, the sender's `inbound`, oldest first) — so use it once a search has found the id. `update-bug-report` sets `tags` (comma separated — it replaces the report's tags rather than appending), `github_pull_request` and `status` (one of `BugReport.statuses`; an unrecognized one is dropped and the rest of the update still applies).

`email-bug-reports` emails each report's sender the message, verbatim, as a reply from the address they wrote to, and returns `emailed_bug_report_ids` — an email banned sender's id included, though their reply is never sent. The message is stored as an outbound reply on each report.

Each report carries `images`, with a `url` that serves from the CDN rather than expiring, so it can be fetched or handed to the user. Only image attachments are kept — `BugReportsMailbox` drops everything else, so a report whose sender describes attaching a PDF or a log will have none.

## Duplicate registrations

```
.claude/skills/admin-data-api/scripts/admin_data.rb get duplicates search_kind=large_group sort=last_at per_page=10
.claude/skills/admin-data-api/scripts/admin_data.rb get duplicate_comparison reference_bike_id=412735 search_contact=2
```

`get duplicates` is the dashboard: `queues` (per-kind label, group and record counts), `cue_counts`, `total_count`, and a page of `groups` — each with `reference_id`, `bike_ids`, the normalized `serial`, `kind`, `cues` (key, label, reason) and `serial_stolen`. It filters like the page: `search_kind` (a `BikeDuplicatesServices::Finder::KINDS` key, default `handoff_priority`), `search_cue`, `search_bike_id`, `search_organization_id`, `sort` (`record_count`, `first_at`, `last_at`) and `direction`. Groups are prepared in the background: a `202` with `{"status": "preparing"}` means it's building — retry in a minute.

`get duplicate_comparison reference_bike_id=<bike_id>` (a group's `reference_id`, or any bike with a manufacturer and a serial of 6+ characters) returns every live registration sharing that bike's whole normalized serial and manufacturer. Deleted, example and spam records aren't live, so if the reference is one of those, the response's `reference_bike_id` is the oldest live registration instead, and a serial with no live records is a 404. It returns `serial_stolen`, `not_a_serial`, `readiness` and `checks`, `cues`, `shared_fields`, `differing_fields`, `contact_groups` (numbered, with `bike_ids` — no emails) and a page of `records` (`search_contact`, `page`, `direction=desc`; `total_count` is the list being paged, `records_count` the whole group).

Both are read-only evidence. Stolen history anywhere on the serial is a hard merge veto; a shared contact doesn't prove the same bicycle; counts are registration groups, not duplicate bicycles. The JSON leaves out contact emails, but `records` carry stored serials — keep those out of anything that leaves the session.

## Against a dev server

`ADMIN_DATA_BASE_URL=local` before any command sends it to this checkout's dev server (`bin/env`'s `BASE_URL`) instead of production, with `ADMIN_DATA_LOCAL_TOKEN` in place of the production token. Mint that once per database:

```
ADMIN_DATA_BASE_URL=local .claude/skills/admin-data-api/scripts/admin_data.rb local-token [email]
```

It runs `bin/rails runner` in this checkout, so the server has to be this checkout's, and the user — `admin@bikeindex.org` by default, the seeded superuser — needs the abilities the endpoint checks. A local token doesn't expire or refresh.

## Refreshing the token

`.env.development` must hold `ADMIN_DOORKEEPER_APP_CLIENT_SECRET` (the admin app is confidential, so the refresh grant needs it). To force a refresh:

```
.claude/skills/admin-data-api/scripts/admin_data.rb refresh
```

It POSTs the `refresh_token` grant and writes the new `ADMIN_DATA_TOKEN` + `ADMIN_DATA_REFRESH` into `.env.development` (values never printed).

### First-time setup / dead refresh token (browser flow)

Needed only when there's no token yet, or the refresh token itself was revoked (refresh reports a failure):

1. Print the authorize URL (fills in `ADMIN_DOORKEEPER_APP_CLIENT_ID`):
   ```
   .claude/skills/admin-data-api/scripts/admin_data.rb authorize-url
   ```
2. Ask the user to open it and approve. Bike Index redirects to `/documentation/authorize`, which exchanges the code and displays the token JSON (`access_token`, `refresh_token`, …). Ask the user to paste that response back.
3. Store both values:
   ```
   .claude/skills/admin-data-api/scripts/admin_data.rb set-tokens <access_token> <refresh_token>
   ```

The authorization code expires 10 minutes after the page loads — if it shows an error, have the user reload the authorize URL.

## Notes

- These hit **production** with a superuser token. `update-bug-report`, `email-bug-reports`, `create-manufacturers` and `update-manufacturer` are the writes — confirm the values with the user before running any of them.
- Bug report bodies and images are user-submitted email: they carry names, addresses and bike details, and a screenshot often shows a signed-in account. Summarize them; don't paste raw bodies or image urls into anything that leaves the session.
- `.env.development` holds live secrets — never print token values or commit changes to it.
