---
name: suspicious-duplicates
description: >-
  Find suspicious duplicate registrations in Bike Index production — a bike
  reported stolen or impounded, and another registration of the same
  manufacturer and serial under a different account that isn't — and hand an
  admin the URL to confirm each one. Trigger on "find suspicious duplicates",
  "suspicious dupes", "re-registered stolen bike", "someone registered my
  stolen bike", or a report that a stolen bike shows up registered to someone
  else. Read-only: it never confirms, hides or emails; an admin does that on
  the confirm page.
---

# Suspicious duplicates

A suspicious duplicate is a pair: a registration with stolen or impounded history, and a registration of the same manufacturer and whole serial, under another account, with none. Either can be the older one — a thief can register a bike before its owner reports it stolen.

Finding them is read-only. Confirming is a human step on `/admin/suspicious_duplicates/new?bike_id=<suspicious>&stolen_bike_id=<stolen>`: it hides the suspicious registration from search, keeps it and its owner's account from being deleted, and emails its owner that the bike might belong to someone else. Admins see and undo confirmed pairs at `/admin/suspicious_duplicates`.

## Find candidates

Both calls go through the `admin-data-api` skill's helper (read that skill for the token):

1. The stolen-history queue, every page of it:

   ```
   .claude/skills/admin-data-api/scripts/admin_data.rb get duplicates search_kind=stolen_history per_page=100 page=1
   ```

   A `202` means the queues are being prepared — retry in a minute.

2. Each group's comparison, by its `reference_id`:

   ```
   .claude/skills/admin-data-api/scripts/admin_data.rb get duplicate_comparison reference_bike_id=<reference_id>
   ```

   It pages at 25 records: pass `per_page=500` (a review's limit) so every record is in one response. In its `records`, a stolen record has `status` `status_stolen` or `status_impounded`, or a `stolen_record_count` above 0. A candidate is a record with `status_with_owner`, a `stolen_record_count` of 0, a `current_account_id` (or, without one, an initial `contact_group`) unlike every stolen record's, and `test` false. Records with the same account or contact are one person's, not a suspicious duplicate.

Impounded registrations with no theft report aren't in the stolen-history queue, and the JSON doesn't show impound history, so this finds stolen pairs. For an impounded bike someone reports, open the confirm URL with the two bike IDs directly. `current_account_id` is who has each record now; `contact_group` is who registered it first.

A group can hold several of each; list each candidate once, against the stolen record it's most likely the bike of (the most recently reported one).

## Report

For each candidate, give the two bike IDs, which is stolen or impounded, when each was registered, and the confirm URL:

```
https://bikeindex.org/admin/suspicious_duplicates/new?bike_id=<candidate id>&stolen_bike_id=<stolen id>
```

Keep serials, emails and names out of the report: bike IDs and dates are enough to review from. A confirm page that says it can't be confirmed (already confirmed, not the same serial, or stolen or impounded too — it also counts past impounds the JSON doesn't show) needs no more from you.
