# TODO — harbour-timerecord

Ordered task list. Check items off as they land. Keep one "Now" section at the top.
New tasks go in the phase they belong to.

## Now

- [x] P5 — the device checklist passed on a Jolla Phone (2026), Sailfish OS 5.2.0.22: on
      2026-11-29, and the File Browser install on 2026-12-05 (0.11.0-0.test1)

## P1 — Core

- [x] Project skeleton, `docker compose` services, pinned images and requirements (D-004)
- [x] SQLite schema + migrations (D-003)
- [x] Check in/out with task, switch task while checked in
- [x] Lines: add, tap to edit, hold to delete with remorse
- [x] Undo/redo of every change, persisted, depth setting (D-006)
- [x] Day notes with day types
- [x] Break rules: show line / deduct (D-007, D-009, D-010)
- [x] Punch rounding (D-012)
- [x] Settings pages: targets, break rules, rounding, backup & general
- [x] JSON backup/restore, automatic backups (D-020)
- [x] Day page with swipe between days, date picker, summary
- [x] Cover basics
- [x] RPM build in the SDK container (D-005)
- [x] Desktop preview + headless smoke run (D-017)

## P1b — Changes after the first review

- [x] Break mode *check out & in*, default (D-007)
- [x] Exact break time per rule (D-008)
- [x] Double-tap guard (D-012)
- [x] Undo button and Week/Month in a bottom bar

## P2 — Views & balances

- [x] Week page (swipe weeks, tap a day)
- [x] Month page (calendar grid, totals, holidays, per-task totals)
- [x] Flexitime from the first recorded day, opening balance (D-013)
- [x] Holiday entitlement, carryover, taken/planned/remaining
- [x] Editable/archivable day types (D-018)
- [x] Day templates: save, apply, rename, delete
- [x] Schema v2 migration (`note_types.archived`)

## P3 — Reminders & cover

- [x] Reminders: still checked in, target reached, break starts, not checked in (D-014)
- [x] Planned breaks while checked in (D-011)
- [x] Reminders settings page (interval and every reminder editable)
- [x] Full cover: state, task, progress, day ±, flexitime, next break; next-task action
- [x] Notification tap opens the app; D-Bus service file; `Notifications` permission (D-015)
- [x] Preview: pulley gesture, swipe back / dialog accept-cancel, QML tests

## P3b — Platform tokens

- [x] UI uses Silica components and `Theme.*` only (D-016)
- [x] `Notices` instead of the custom banner, `ColorPickerDialog` instead of the palette
- [x] Token rule test (`tests/test_qml_tokens.py`)

## P3c — Docs

- [x] `docs/` in the harbour-dollfin layout (plan, platform, decisions, todo, build, publish)
- [x] Working instructions in `AGENTS.md`; `CLAUDE.md` imports it (D-024)

## P4 — Android import

- [x] Get a sample *Time Recording* backup (Q1)
- [x] Parser for its database (tasks, check-in/out events, day notes, templates, settings)
- [x] Preview: counts, period, days/notes kept, settings, what is not imported
- [x] Import as one undo step; backup before; settings optional
- [x] Per-task rules (schema v3): counts as work, no target, uses holiday (D-025)
- [x] `break.since`: history keeps its totals
- [x] Tests against a made-up database in the same format; balances checked against the real one

## P4b — Vacation

- [x] "Vacation" in the UI, "Public holiday" stays for statutory days (D-026)
- [x] Vacation page in the day pulley: years with days, carryover, taken, planned, left
- [x] Add past years; days and carryover per year; days taken per year
- [x] Schema v4 (`vacation_years`), migration and old backups convert the settings
- [x] Android import writes vacation years (one undo step)

## P4c — Several days, today

- [x] Edit several days: range with « », tick days, set/clear day notes, apply a template (one undo step)
- [x] Day page jumps to today when the app comes to the front
- [x] Past midnight, the day page follows to the new day when unused since the last check-out
- [x] Push-up menu on the day page: Edit several days, Vacation (preview stand-in + QML test)
- [x] Menus at most four items, no bottom bar: Undo/Redo inline above the lines, Week/Month/
      Templates/Edit several days in the push-up, Flexitime/Vacation/CSV export on the month page (D-032)
- [x] Check in/out at a chosen time (pulley, today only; exact, no rounding)
- [x] Quick day type page from the pulley; Flexitime in the push-up menu, balance in its header
- [x] Edit line: time section (date, in | out side by side, duration), details (break, task, comment)

## P4d — CSV export

- [x] CSV (`datum;typ;von;bis`) per month or several months, push-up menu (D-028)
- [x] Type for work, breaks and per task in the export page settings
- [x] Day notes: business trip with fixed times, on-call standby up to the next day (D-029)
- [x] Named *CSV export* everywhere: UI, code, file name, settings keys (schema v5, D-034)
- [x] CSV export also in Settings (this month), besides the month page pulley (D-032)

## P5 — Device test

- [x] Install via File Browser and via `pkcon` (`BUILD.md`; 0.11.0-0.test1, 2026-12-05)
- [x] App starts from the launcher; data dir created under `org.timerecord/` (2026-11-29)
- [x] Check in/out from page and cover; double tap is ignored (2026-11-29). The cover's next task
      switched at once with no hint (zero-minute lines): now preview, then switch (D-038); a
      pause right after a switch was swallowed by the guard (switches counted as presses):
      fixed in test12, where a check-out 1 s after a switch went through
- [x] Edit/delete a line, remorse, undo/redo
- [x] While checked in: hold a line, menu stays open; delete and change check-in/out from it (2026-11-29)
- [x] Long day: check-out splits at the break; undo restores one line (2026-11-29)
- [x] Swipe days; week/month navigation; swipe back from a line (2026-11-29)
- [x] Edit several days: vacation on a week sets Mon–Fri only; undo removes all of them
      (2026-11-29: Vacation on Mon 7 – Fri 11 Dec as one step, undone)
- [x] Bring the app to the front from the launcher/cover: day page shows today (2026-11-29)
- [x] Forgot to check in: *Check in at…* 07:50, later check out normally (2026-11-29)
- [x] Change a break rule and see totals update
- [x] Reminder arrives with the display off (app on the cover)
- [x] Tapping a notification opens the app; with the app closed, it starts it (D-015; with the
      add-on, 0.9.1-0.test9: the tap started the app through the D-Bus service file)
- [x] Backup lands in `~/Documents`; restore works
- [x] Import `timerec.db.gz` from `~/Documents`; balance and vacation match Android
- [x] Colours follow a light and a dark ambience (D-016; 2026-11-29)
- [x] About: tapping the source link opens the browser from the sandbox; *Copy link* works (D-035)
## P6 — Polish

- [x] Select several lines and delete them with one countdown and one undo step (D-039)
- [x] German translation (`translations/harbour-timerecord-de.ts`, D-031; *du*, Einstempeln / Ausstempeln)
- [ ] UI Definition of Done pass
- [x] Screenshots from the phone, with demo data (`docs/images/screenshots/`, README; 2026-12-05)
- [x] Backups and CSV exports in their own folder, `~/Documents/timerecord`; old files move (D-044)
- [x] Changelog (`%changelog` in both specs, from the release notes)
- [x] About page in Settings: version, license, source code link (D-035)

## P8 — Reminders with the app closed (optional add-on, D-037)

- [x] Reminders page: what the add-on is for, that it is optional, whether it is installed
- [x] Phone checks: programs the sandbox allows, `systemctl-user`, the session target
- [x] `harbour-timerecord-background`: windowless QQmlEngine (`QT_QPA_PLATFORM=minimal`)
- [x] `Background.qml`: reminder loop (Nemo.KeepAlive), notifications, bus-name handover
- [x] App: ask the stand-in to release the bus name at start, then take it
- [x] Packaging: own `aarch64` spec, systemd user unit, start with the session; sdk.sh builds both
- [x] Phone test (test9): runs in its own sandbox (38 MB), permission asked once, reminder with
      the app closed, tap opens the app, handover both ways. test6: sailjail refused the
      program under the app's desktop file; test7: never took a free name; test8: waited forever
- [x] Phone test: survives a reboot; removing the add-on brings back today's behaviour
- [x] Removal leaves no "failed" unit (`reset-failed` in `%preun`; 0.10.0-0.test1, 2026-12-05)
- [x] Release: two files in the packages table; README and PUBLISH.md

## P7 — Publish

See [`PUBLISH.md`](PUBLISH.md).

- [x] Decide the license (D-023, GPL-3.0-or-later), add `LICENSE`
- [x] GitHub Actions: tests on push/PR; releases built locally with `release.sh` (D-027)
- [x] First CI run on GitHub; first release with `./release.sh` (0.8.3)
- [ ] OpenRepos project, RPM, description, screenshots
- [ ] (optional) sign the RPM
- [x] Build on GitHub, like readefries/sfos-posthoorn's `build.yml`: both RPMs in the SDK
      image on every push and pull request, kept with `SHA256SUMS` as the run's artifact
      (D-041; first run 2026-11-29: 0.10.0-0.ci8.g91bac63, 2 min 39 s)
- [x] Releases from CI: the uploaded RPMs built on GitHub, with `SHA256SUMS` and a build
      provenance attestation (`gh attestation verify <rpm> -R NearlyYearly/harbour-timerecording`).
      `release.sh` checks and pushes the tag; the version and notes stay the owner's (D-042).
      First: 0.10.0, 2026-11-29

## Backlog

- [x] Weekly timesheet export: Period *Week* on the CSV export page (this week by default,
      Monday to Sunday), `timerecord-<YYYY>-W<ww>.csv`
- [x] Per-task and yearly statistics: *Year* on the month page pulley (D-040)
- [x] Week, month and year: worked counts every day, the ± from the flexitime start with
      *from <date>* below it (D-045)
- [x] Easier to find: a row week → month → year below the totals, *CSV export* in the week,
      month and year pulleys for the period shown (D-032 update 2026-12-11)
- [ ] Harbour: `Exec=sailfish-qml harbour-timerecord` without the path, and a way around the
      `Notifications` permission, the D-Bus service file and the license path (`PLATFORM.md`, D-005)
- [ ] SailfishOS:Chum build
