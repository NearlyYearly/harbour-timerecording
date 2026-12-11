# Decision log — harbour-timerecord

A running record of decisions and *why* they were made, so nobody relitigates settled
questions. **Append-only:** once a decision is `Accepted`, never edit it; add a new one that
supersedes it. (Draft `Proposed`/`Open` entries may be finalised in place.)

## How to use this log

1. Copy the template below to the end of the list.
2. Give it the next `D-0NN` id and today's date.
3. Set a status:
   - `Open` — raised, not decided
   - `Proposed` — recommendation on the table, awaiting confirmation
   - `Accepted` — current decision
   - `Rejected` — considered and declined
   - `Superseded by D-0NN` — replaced
4. Keep it to a few lines: Context / Decision / Consequences.
5. If a decision touches the schema, code or scope, also update `PLAN.md` / `TODO.md`.

Template:

```md
### D-0NN — Title
- **Date:** YYYY-MM-DD · **Status:** Proposed
- **Context:** why this came up
- **Decision:** what we chose
- **Consequences:** what follows, including the downside
```

---

## Decisions

### D-001 — Platform target
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** The phone is an aarch64 device on Sailfish OS 5.x.
- **Decision:** Target Sailfish OS 5.x, **aarch64**, built against the **5.0.0.43** SDK target.
  The package is `noarch` (QML + Python), so it also installs on 5.1/5.2.
- **Consequences:** No armv7hl build. Building against 5.0 keeps 5.0 phones supported.

### D-002 — UI and logic stack
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Options were QML/Silica with Python (PyOtherSide), with C++, or pure QML/JS.
- **Decision:** **QML/Silica UI + Python 3.8 logic via PyOtherSide.** Python uses the stdlib
  only (`sqlite3`, `json`, `datetime`), so there are no runtime dependencies to package.
- **Consequences:** Logic is unit-tested with pytest in a plain container. No compile step.
  Python is discouraged for Harbour (see D-005). PyOtherSide quirks: D-019.

### D-003 — Storage
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Need durable, migratable storage inside the sandbox.
- **Decision:** **SQLite** via Python's `sqlite3`, file
  `~/.local/share/org.timerecord/harbour-timerecord/timerecord.sqlite`. Versioned migrations
  in `db.MIGRATIONS` (`PRAGMA user_version`), append-only.
- **Consequences:** Needs `python3-sqlite` on the phone (separate package on SFOS).

### D-004 — Everything runs in containers
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Workstation rule: no local venvs or SDK installs; dependencies pinned.
- **Decision:** `docker compose` services `test`, `qmltest`, `smoke`, `preview`, `icons`,
  `build`. Images pinned by digest; pytest pinned with hashes in `requirements.txt`; preview
  Debian packages from a fixed `snapshot.debian.org` date.
- **Consequences:** ~6 GB for the SDK image. The SDK build runs as root with mersdk's sb2
  config because `su`/`sudo` fail inside the image (PAM); see `BUILD.md`.

### D-005 — Packaging and launcher
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Harbour requires an ELF binary named like the package; a QML app normally
  starts through `sailfish-qml`.
- **Decision:** `noarch` RPM started by **`sailfish-qml`**. Distribute by direct install /
  OpenRepos, not Harbour.
- **Consequences:** `rpmvalidation` (Harbour) fails on the missing binary and on the
  `libsailfishapp-launcher` requirement. Harbour later needs a small C++ launcher.
- **Update 2026-11-26:** Wrong about the launcher. With `Exec=sailfish-qml harbour-timerecord`
  (no path) the 5.0.0.43 validator accepts a QML-only app; it still refuses the
  `Notifications` permission, the D-Bus service file and the license location
  (`PLATFORM.md`, Packaging & Harbour).

### D-006 — Undo and redo
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Undo of added/deleted times was a core requirement.
- **Decision:** Every change goes through `Store`, which records row-level changes
  (`table`, `pk`, `before`, `after`) in `undo_log`. Undo writes `before` rows in reverse,
  redo writes `after`. Persisted; depth is a setting. Restores use UPDATE-then-INSERT, never
  `INSERT OR REPLACE`, so foreign keys are not nulled.
- **Consequences:** Multi-row actions (check-out with break split, templates) undo as one step.
  Restoring a backup clears the history.

### D-007 — Automatic break modes
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Breaks should follow rules (seeded with German ArbZG: > 6:00 → 30 min,
  > 9:00 → 45 min); the user wanted real check-out/check-in pairs at the break.
- **Decision:** Three modes: **check out & in** (default: at check-out the missing break
  becomes a gap between two lines), **show break line** (computed line), **deduct only**.
  Split mode always counts gaps as break. When a break would end exactly at the check-out
  there is no gap to create, so it is stored as an explicit break line.
- **Consequences:** Split runs on check-out and when lines of a finished day are added or
  edited; never while a line is running. Undo of the check-out undoes the split.

### D-008 — Break placement and exact times
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** The user wanted to set an exact time for a break.
- **Decision:** Each rule may have its own `at` time; otherwise a global placement applies
  (after N hours worked, or an exact time of day). Parts that overlap are laid out in
  sequence; touching parts merge into one break.
- **Consequences:** Rules are cumulative: the second rule adds only its extra minutes.

### D-009 — Cap breaks at the threshold
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Working 6:10 without a break would lose 30 minutes and end at 5:40.
- **Decision:** By default never deduct more than the time beyond the rule threshold
  (6:10 → 6:00). A setting turns this off.
- **Consequences:** Matches common employer practice; strict deduction is still available.

### D-010 — Gaps count as break
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** A lunch check-out/check-in is a break.
- **Decision:** Gaps between lines on the same day count towards the break minimum (setting;
  always on in split mode, see D-007).
- **Consequences:** A long gap (e.g. evening return) also shows in "breaks".

### D-011 — Planned breaks while checked in
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** A break is only required after 6:00 worked, so a 12:00 break could never be shown
  or announced at 12:00.
- **Decision:** While checked in, planned breaks are computed as if the day lasts until the
  target is met. Totals still deduct only what is actually due.
- **Consequences:** The planned break shows from check-in; the real split still follows the
  actual time worked at check-out.

### D-012 — Double-tap guard and rounding
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Accidental double taps checked in and out again.
- **Decision:** A check-in/out within `punch.debounce_sec` (default 10 s) of the previous
  punch is ignored and the UI says so. Raw punch times keep seconds; rounding (step and
  direction per in/out) is applied at punch time.
- **Consequences:** Two real punches within the window need the edit dialog.

### D-013 — Flexitime starts at the first recorded day
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** A fixed default start (1 Jan) produced −1601:15, every untracked workday −8:00.
- **Decision:** Default start = first day with any line or note; a fixed date and an opening
  balance are settings. Week/month totals use the same start; days after today never count.
- **Consequences:** Importing older data moves the start back automatically.
- **Update 2026-12-08 (D-045):** the week, month and year totals now count worked time on
  every day; only their ± starts there.

### D-014 — Reminders while the app runs
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Reminders: forgot to check out, target reached, break starts, not checked in.
- **Decision:** `Nemo.KeepAlive` `BackgroundJob` (interval is a setting) asks Python which
  reminders are due and publishes them with `Nemo.Notifications`; each occasion once per day.
- **Consequences:** Closing the app stops reminders. Closed-app reminders would need `timed`
  (`Nemo.Alarms`, alarms visible in the Clock app) — backlog.

### D-015 — Notification tap opens the app
- **Date:** 2026-10-09 · **Status:** Accepted (verify on device)
- **Context:** Notifications without a default action do nothing when tapped.
- **Decision:** `DBusAdaptor` on `org.timerecord.harbour-timerecord`
  (`/org/timerecord/TimeRecording`, `activate`), used as the notifications' `default` action;
  D-Bus service file starts the app via `invoker --desktop-file … --id …`. Add the
  `Notifications` sandbox permission. No `ExecDBus` key (fails `desktop-file-validate`).
- **Consequences:** The bus name follows the sandbox rule `<Org>.<App>`; whether a tap starts a
  closed app is only verifiable on the device.

### D-016 — UI uses platform tokens
- **Date:** 2026-10-11 · **Status:** Accepted
- **Context:** Hardcoded greens/reds and sizes ignore the ambience and screen scale.
- **Decision:** Silica components and `Theme.*` values only — no hardcoded colors, sizes or
  fonts. Running/positive → `highlightColor`, negative/warning → `errorColor`; tints via
  `Theme.rgba`; `Notices` instead of a custom banner; `ColorPickerDialog` instead of a palette.
- **Consequences:** Enforced by `tests/test_qml_tokens.py`. Task and day-type colors are user
  data, not UI style. The look follows the user's ambience.

### D-017 — Desktop preview with a Silica stand-in
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Silica only exists on the device/emulator; the emulator is a VirtualBox VM.
- **Decision:** `preview/shim` reimplements the Silica/Nemo pieces we use on Qt 5.15, with the
  same gestures (pulley, swipe back, dialog accept/cancel). Real QML and Python run unchanged
  (only `EnterKey` lines are stripped). Covered by QML tests and a headless smoke run.
- **Consequences:** Looks close to, not exactly like, the device; the phone stays the reference.

### D-018 — Archive instead of delete
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Deleting a task nulls `task_id` on its lines (FK `SET NULL`), and undo could not
  restore that.
- **Decision:** Tasks and day types are archived, never deleted.
- **Consequences:** Archived entries stay in history and totals; hidden from pickers.

### D-019 — PyOtherSide argument conventions
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** PyOtherSide cannot pass JS `null` and passes numbers as floats.
- **Decision:** QML sends `-1` / `""` for "none" (`Backend.optId`); `api._opt` maps them to
  `None`, `api._clean` turns integral floats into ints. The QML wrapper is `Backend.run()`
  (naming it `call()` shadowed PyOtherSide's own and recursed).
- **Consequences:** `-1` is never a valid id.

### D-020 — Backup format
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Backups must survive updates and be restorable.
- **Decision:** JSON dump of all tables with `format` and `schema_version`, written atomically
  to `~/Documents/timerecord-backup-*.json`. Automatic backups every N days, keep M. A restore
  first saves the current data (`timerecord-before-restore-*`), runs in one transaction and
  clears the undo history.
- **Consequences:** Backups from newer app versions are refused.

### D-021 — Tunables are settings
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Workstation rule: thresholds, rates, intervals are operator-editable.
- **Decision:** Every tunable is in `settings.DEFAULTS` (seed values only) and editable in the
  Settings pages; types are validated on write.
- **Consequences:** Internal state uses the `ui.` prefix and is not shown in the UI.

### D-022 — Identifiers
- **Date:** 2026-10-09 · **Status:** Accepted
- **Context:** Package, sandbox identity and bus name must be stable.
- **Decision:** Package/binary name **`harbour-timerecord`**, display name *Time Recording*
  (*Zeiterfassung* in German), `OrganizationName=org.timerecord`,
  `ApplicationName=harbour-timerecord`, bus name `org.timerecord.harbour-timerecord`.
- **Consequences:** Changing them later moves the data directory and breaks updates.

### D-023 — License
- **Date:** 2026-10-11 · **Status:** Accepted (was: MIT placeholder, 2026-10-09)
- **Context:** The app replaces a closed, paid Android app and is published on GitHub.
- **Decision:** **GPL-3.0-or-later.** Changed versions that are shipped must stay open;
  common for Sailfish community apps. Silica is a system library under GPLv3's definition,
  PyOtherSide (ISC) and the Nemo plugins are compatible.
- **Consequences:** `LICENSE` holds the GPLv3 text and is packaged (`%license`); the spec
  says `GPL-3.0-or-later`; every source file starts with an
  `SPDX-License-Identifier: GPL-3.0-or-later` line.

### D-024 — Working instructions in AGENTS.md
- **Date:** 2026-10-11 · **Status:** Accepted
- **Context:** Rules were in `CLAUDE.md`, which only Claude Code reads; the reference project
  (harbour-dollfin) keeps them in `AGENTS.md` for humans and any agent.
- **Decision:** All working instructions live in `AGENTS.md`. `CLAUDE.md` only contains
  `@AGENTS.md` so Claude Code loads the same file.
- **Consequences:** One source of truth; edit `AGENTS.md`, never `CLAUDE.md`.

---

### D-025 — Android import and per-task rules

- **Context:** *Time Recording* (Android) backups are its SQLite database (`timerec.db.gz`).
  It marks absences and on call with tasks, not day notes: a task has a share that counts as
  work (TIME_ACCUMULATION, TIME_SUM_OFF), "no target" (TARGET_OFF) and a holiday tracker.
  Checked against a real backup: its flexitime = lines × share; a day has no target only when
  *all* its lines are of "no target" tasks; no automatic break is added to history (breaks
  only exist where they were punched).
- **Decision:** Schema v3 gives tasks `work_factor`, `target_off` and `holiday_days`,
  editable in the task dialog. Lines with factor 0 stay out of the break rules. New setting
  `break.since`: days before it get no automatic breaks; the import sets it to the day after
  the last imported line. The importer (`android.py`) pairs check-in/out events per day
  (same-minute pairs give zero-length lines, as Android uses them for public holidays),
  keeps day notes as text, rebuilds templates from the day they were saved from, and maps
  targets, break rules, the latest flexitime carryover and the holiday corrections.
  Days that already have lines and dates that already have a note are left alone; tasks
  with the same name are reused. One undo step; a backup is written first. Settings are
  optional and not undoable, like every settings change.
- **Not imported:** weekly target overrides, punch rounding codes, reminders, punch rules
  (formats unclear or no equivalent); the preview lists them.
- **Consequences:** Imported balances match Android to the minute (checked for every
  month-end in 2026). The real backup never enters the repo; tests use a made-up database
  (`tests/android_fixture.py`).

### D-026 — Vacation per year, "vacation" instead of "holiday"

- **Context:** "Holiday" meant both the user's days off and public holidays, which also exist
  as a day type and a task rule. Vacation was one entitlement in Settings plus a carryover
  map; past years could not have their own number of days.
- **Decision:** The UI says **Vacation** for days off and **Public holiday** for statutory
  days. Vacation has its own page in the day pulley, not in Settings. Schema v4 adds
  `vacation_years(year, days, carryover)`; each year has its own days and carryover, past
  years can be added, changes are undoable and part of backups. A year without an entry
  gets the days of the latest earlier entry (else the setting `vacation.default_days`) and
  no carryover. Adding a year suggests what the previous year left as carryover.
  The v4 migration (a Python step) moves `holiday.entitlement` / `holiday.carryover` into
  the table; restoring an older backup does the same. The Android import writes its
  per-year corrections as rows (largest entry = days, rest = carryover) inside the undo step.
- **Not renamed:** the columns `tasks.holiday_days` and `note_types.holiday_days` keep their
  name; renaming needs SQLite 3.25+ on the phone and changes nothing for the user.

### D-027 — Tests on GitHub Actions, releases built locally

- **Context:** Tests and the RPM build only ran on one workstation; the source is on GitHub.
  The Sailfish SDK image (~12 GB) would run on a GitHub runner only after freeing disk space,
  and pulling it costs minutes per build.
- **Decision:** `.github/workflows/ci.yml` runs the same `docker compose` services as locally
  (D-004) on every push to `main` and every pull request: `test`, `qmltest` and `smoke`,
  checked by `preview/check-smoke.sh` (fails on any QML warning or Python error, or when the
  run did not finish). Actions are pinned by commit. The RPM is **built locally**:
  `./release.sh` checks that `main` is clean and pushed and the tag is new, runs the tests and
  the SDK build, asks, then tags `vX.Y.Z` (the spec version) and uploads the RPM as a GitHub
  Release with the local `gh`.
- **Consequences:** No SDK on GitHub, no write token in CI. A release is exactly the RPM that
  was tested on the workstation. CI never talks to a phone; no user data enters the repository.
- **Superseded in part (2026-11-29):** CI builds the RPMs too (D-041), and releases are built
  and published on GitHub (D-042).

### D-028 — CSV export

- **Context:** The working time has to go into a monthly time sheet that is filled from a CSV
  `datum;typ;von;bis` with one row per interval.
- **Decision:** `export.py` writes `~/Documents/timerecord-<YYYY-MM>[-<YYYY-MM>].csv`
  for one month or a range of months, from the push-up menu. Breaks are break lines,
  automatic breaks and, when gaps count as breaks, gaps between lines that count as work;
  work lines are cut around them, so no rows overlap. A line past midnight keeps its clock
  times (`bis <= von` means the next day). Days still checked in are left out; day
  types are not exported. The types are settings (D-021): `export.csv_work_type`
  (`Normalarbeitszeit`), `export.csv_break_type` (`Pause`) and `export.csv_task_types`
  (task id → type, empty = work type), edited on the export page; `;` and line breaks are
  removed from them.
- **Consequences:** Read-only on the data, no schema change, no new permission (Documents
  is already used for backups).
- **Update 2026-11-29:** Named *CSV export* throughout, file names and settings keys
  included; schema v5 moves the stored settings (D-034).
- **Update 2026-11-29:** A week as well (the owner's backlog item): Period *Week* exports Monday
  to Sunday of the chosen day's week to `timerecord-<YYYY>-W<ww>.csv`, the ISO week and its
  year (1 January 2027 is in 2026-W53).

### D-029 — Business trip and on-call standby in the CSV export

- **Context:** Business trip days count with fixed times, and on-call standby has to be in
  the time sheet as one interval reaching into the next day. Neither is recorded as lines.
- **Decision:** A day whose day type *or* note text is `export.csv_trip_note`
  (`Dienstreise`) exports `csv_trip_start`–`csv_trip_break_start` work,
  break until `csv_trip_break_end`, work until `csv_trip_end` (06:30, 11:30, 12:00, 14:42)
  instead of its work and breaks; lines of a task with its own type stay. A day matching
  `export.csv_oncall_note` (`Rufbereitschaft`) gets an `export.csv_oncall_type`
  (`Rufbereitschaft TVL`, the type the time sheet expects) row: Mon–Fri from the day's last
  work-type row to the next day's first one (the day after the range is read for that),
  Sat/Sun from `export.csv_oncall_handover` (07:00) to the same time next day; a weekday
  without work starts or ends at the handover. Matching the note text too lets one day be
  both (one note per day). An empty name turns the rule off. All are settings (D-021) on
  the export page.
- **Consequences:** Export only; the app's own totals and balance do not change. Public
  holidays on weekdays follow the weekday rule.

### D-030 — Disclose LLM involvement per commit (LLMGD)
- **Date:** 2026-11-26 · **Status:** Accepted
- **Context:** The app is written with an LLM (README). Commits carried a `Co-Authored-By`
  trailer for the model, which says the model was involved but not how far, or what the
  owner checked. The sailfish-rag `SailfishOS/AGENTS.md` practice grades each commit with
  [LLMGD](https://github.com/moWerk/llmgd-specs) instead.
- **Decision:** No `Co-Authored-By` for a model. Every commit made with an LLM ends with the
  two LLMGD v0.3 lines (origin tier and assurance tier), graded from evidence; the format
  is in `AGENTS.md`. The existing history was rewritten once to replace the trailers; the
  commits before 2026-11-08 were graded without session transcripts, which no longer
  exist, so their grades are provisional and lean on the owner's report of daily use.
- **Consequences:** Commit hashes and the `v0.8.3` tag changed with the rewrite. Grading
  takes a moment per commit; a self-graded label says `retrieval=self-claimed`.

### D-031 — Id-based translations (qsTrId)
- **Date:** 2026-11-26 · **Status:** Accepted
- **Context:** Texts used `qsTr()` and no catalogue was built or shipped, so nothing could be
  translated without first wiring up the tools. sailfish-rag's `SailfishOS/AGENTS.md` and
  Jolla's own apps use id-based texts: `qsTrId()` with the English in a `//%` comment.
- **Decision:** Every UI text is `qsTrId("timerecord-<file>-<words>")` with a `//%` (or
  inline `/*% */`) source. `translations/harbour-timerecord.ts` is the English catalogue,
  generated with `docker compose run --rm i18n` (`lupdate -noobsolete qml`) and committed;
  more languages are `harbour-timerecord-<lang>.ts` beside it. The spec compiles them with
  `lrelease -idbased` (BuildRequires `qt5-qttools-linguist`, present in the target) into
  `/usr/share/harbour-timerecord/translations/`. The preview image gains
  `qttools5-dev-tools` (same Debian snapshot) for `lupdate`/`lrelease`, and runs
  `qmlscene -translation`. `tests/test_translations.py` fails on a plain `qsTr`, a call
  without source text, or a stale catalogue.
- **Consequences:** The QML is more verbose (a `//%` line per text). Without the `.qm` the
  app shows ids, so the catalogue must be compiled without `-nounfinished`. Texts built in
  Python are worded or translated in QML: reminders send their kind and numbers
  (`Reminders.qml`), undo names and error messages stay English keys that `Backend.qml`
  translates; tests keep both sides complete.

### D-032 — Day page without a bottom bar; menus of at most four
- **Date:** 2026-11-26 · **Status:** Accepted
- **Context:** The day pulley had seven or eight items and the page a Week / Month / Undo bar.
  Jolla allows at most four items per pulley and replaces toolbars with pulleys (sailfish-rag
  design guide). The owner wanted Undo in the page itself, easy to reach, rather than in a menu.
- **Decision:** Day pulley: Settings, Day type & note (the quick day type page, whose pulley
  opens the note by replacing itself, so accepting returns to the day), Add line, Check in at…
  (today) / Go to today. Push-up: Week, Month, Templates, Edit several days. Month page
  pulley: Flexitime, Vacation, CSV export. Undo (with the step's name) sits at the left of the
  "Times" row whenever there is a step; Redo beside it while one is available. The bar and its
  `ToolbarButton` go; the button lives on as `HintButton`. The preview page stack gains
  `replace()`.
- **Consequences:** Vacation, Flexitime and CSV export take two steps (month page first). Undo
  scrolls with the list, like the rest of the day header. Long step names fade in the button.
- **Update 2026-11-29:** *CSV export* is also a Settings row (this month), at the author's
  request, so it can be found in two places.
- **Update 2026-12-11:** the owner found *Year* and *CSV export* hard to find in the month
  pulley. A row below the totals now leads a level up (`LinkRow`: week page → its month, month
  page → its year), and *CSV export* is in the week and year pulleys too, always the item
  nearest the finger, set to the period shown (a week; a month; January up to this month, or
  a whole other year). The month pulley keeps *Year*.

### D-033 — Normal releases; the README says the code is unreviewed
- **Date:** 2026-11-26 · **Status:** Accepted
- **Context:** sailfish-rag's AGENTS.md treats LLM-made work as a prototype until a competent
  reviewer has checked it, and wants releases published as pre-releases until then. No human
  review of this code is available, so the condition would never end.
- **Decision:** Releases stay normal GitHub releases (`release.sh`, D-027). Instead, the README
  says at the top that this is an LLM-assisted app whose code no human has reviewed, with a
  disclosure block for the whole app; the OpenRepos description says the same. Release notes
  follow sailfish-rag otherwise: a packages table, a line saying who tested on what, and the
  known quirks with their trade-offs (`docs/releases/<version>.md`, checked by `release.sh`).
- **Consequences:** GitHub shows releases as ordinary releases; the warning lives in the README
  and the store text. No `review-and-architecture-hints.md` while no review is planned; add one
  if a reviewer turns up.

### D-034 — The export is the CSV export everywhere; schema v5
- **Date:** 2026-11-29 · **Status:** Accepted
- **Context:** The export was named after the one tool its file was made for. The author asked
  for a neutral name, with that tool and the time sheet it fills mentioned nowhere in the app or
  the repository.
- **Decision:** It is the *CSV export*: menu, page (`CsvExportPage.qml`), `api.export_csv`,
  `export.csv_rows` / `csv_text`, settings `export.csv_*`, files
  `~/Documents/timerecord-<YYYY-MM>[-<YYYY-MM>].csv`. Schema v5 renames the stored export
  settings (`db.export_settings_to_csv`), and a restored older backup gets the same names
  (`db.csv_export_key`). Both apply one rule: an `export.*` key that is not `export.csv_*` keeps
  its name after the first `_`, which every export key before v5 had; so the code does not
  spell the old name either.
- **Consequences:** Updating keeps the export settings. As with every schema step, 0.9.0 and
  older refuse a v5 database or backup, so going back to 0.9.0 needs a backup made with it.
  Anything that picks up the CSV by name must look for the new file name. The git history and
  the release notes of 0.9.0 on GitHub keep the old name.

### D-035 — About page
- **Date:** 2026-11-29 · **Status:** Accepted
- **Context:** The author asked for an About item in Settings with the license, the version and
  a link to the source on GitHub. The app had no way to know its own version at run time.
- **Decision:** Settings ends with *About*: name, a one-line description, the version, the
  license (GPL-3.0-or-later, D-023) with a no-warranty note, and the repository link. The
  version is `VERSION` in `python/timerecord/version.py`, read through `api.about()`;
  `tests/test_version.py` fails when it differs from the spec's `Version`. A tap on the link
  calls `Qt.openUrlExternally`, which hands it to the browser, so the app itself still opens no
  connection (golden rule 1). Holding it offers *Copy link* (Silica `Clipboard`), because
  opening URLs from the sandbox may do nothing (PLATFORM.md, Sandboxing).
- **Consequences:** One more place to bump per release, guarded by the test. Whether the tap
  opens the browser on the phone is still to be seen (device checklist).
- **Update 2026-11-29:** On the owner's phone (5.2.0.22) the tap opened the browser and *Copy
  link* worked (PLATFORM.md, Sandboxing). *Copy link* stays as a fallback.
- **Update 2026-11-29:** The owner asked to see which test build is installed. `version.py`
  has a `RELEASE` that the RPM build fills in (`%install`, checked with grep); the About page
  shows the version alone for release 1 and `<version>-<release>` otherwise (`0.9.1-0.test5`).

### D-036 — Security review: restore, file modes, Android import
- **Date:** 2026-11-29 · **Status:** Accepted
- **Context:** A review by another agent reported four findings (S1–S4). Each was reproduced
  here before it was fixed; checking S1 showed the same gap in the other tables and in the
  column names a restore takes from the file.
- **Decision:**
  - Restore (S1): every setting goes through `settings.set`; an unknown key or a value it
    would not accept keeps its default. `settings.set` also rejects a malformed break rule
    and any reminder interval other than the four the Reminders page offers. Only the table's
    own column names go into the INSERT. Before the commit the restored data is read as the
    app reads it (every day from the first line to today, the balance, vacation, templates);
    if that fails, the restore is refused as damaged, rolled back, and the data stays (five
    years, 2606 lines: 0.04 s).
  - File modes (S2): the data folder is 0700 and the database 0600 (SQLite gives its journal
    the same mode), set on every start. This keeps other user accounts out; processes of the
    same user outside a sandbox can still read the file, which no file mode prevents. Backups
    and CSV files in Documents keep the default mode, as that folder is shared on purpose.
  - Android import (S3): an unpacked `.gz` must start with the SQLite header, so other content
    stops after 16 bytes, and unpacking stops at 100 MB (`android.MAX_UNPACKED`). The owner
    chose a fixed limit (Q5): it is a guard against crafted files, not a tunable, and a real
    backup is a few MB. A broken gzip or a field the importer cannot read gives one translated
    message, with the details in the chained exception.
  - D-Bus (S4): any process on the session bus can call `activate`, which brings the app to
    the front on today. Left as it is: the notification server has to be able to call it,
    and the effect is the same as tapping the cover.
- **Consequences:** A damaged backup is refused as a whole instead of being half restored; a
  single bad setting falls back to its default. A crafted `.gz` can still take up to 100 MB in
  the temporary folder while it is read.
- **Update 2026-11-29, conformance part of the same review:** Enter in `TextDialog` accepted
  an empty name; it is now gated on `canAccept`, and `tests/test_qml_conventions.py` keeps
  every accepting Enter key gated. *Clear day notes* on several days acted at once; it now
  counts down with a remorse timer like every other destructive action. qmllint runs over
  every QML and JS file (`lint`, CI and `release.sh`). Not reproduced: the vacation page on a
  fresh install shows the current year with its default days from the first frame, so no
  placeholder was added. D-016 (task and day-type colours are user data) stands: they are
  drawn only as markers with Theme opacities, never as text, and picked with Silica's
  `ColorPickerDialog`; a light ambience is still to be checked on the phone.

### D-037 — Reminders with the app closed: an optional background add-on
- **Date:** 2026-11-29 · **Status:** Accepted; ships with 0.10.0 (tested on the phone, see the updates)
- **Context:** Reminders only run while the app is open (D-014, Q3). sailfish-rag measured a
  way on the owner's phone model and release (`app_development.json`, `background_standin`,
  confirmed 2026-11-11, Jolla Phone 2026, 5.2.0.22): the app quits as usual and a systemd user
  unit starts a windowless copy (`QT_QPA_PLATFORM=minimal`, a plain QQmlEngine,
  Nemo.KeepAlive and Nemo.Notifications) that holds the session-bus name. Keeping the app
  alive with a hidden window crashes the home screen there (`lipstick_window_teardown_crash`).
  The measured case was a native app; this one has no program of its own (`sailfish-qml`
  always loads the full app with a window), so the windowless mode needs a small program. The
  owner chose to keep the app `noarch` and ship that program as an optional add-on.
- **Decision (design):**
  - Package `harbour-timerecord-background` (aarch64, requires the app of the same version):
    `/usr/libexec/harbour-timerecord/harbour-timerecord-background`, a small C++ program that
    sets `QT_QPA_PLATFORM=minimal` and loads the app's `qml/background/Background.qml` in a
    plain QQmlEngine, and a systemd user unit running it through
    `sailjail -p harbour-timerecord.desktop`, started with the user session
    (`post-user-session.target`) and by the package's `%post` (`systemctl-user`). The QML ships
    with the app, so the stand-in shares its Python, `Reminders.qml` and catalogue; the app's
    `%post` restarts a running stand-in. The program sits in `/usr/libexec` because the
    sandbox's `--private-bin` is the desktop file's `Exec` program (`sailfish-qml`) and only
    covers the bin folders (PLATFORM.md, Sandboxing).
  - One copy touches the data at a time; the bus name `org.timerecord.harbour-timerecord` is
    the lock. The stand-in owns it while the app is closed. At start the app asks the stand-in
    to release it and then takes it; when the app quits, the stand-in takes it again (it waits
    for the name to be free). A notification tap reaches the stand-in, which releases the name
    and calls `activate` again, so D-Bus starts the app through the existing service file.
  - The app needs no new permission (no StartUnit), so the add-on is self-contained:
    removing it brings back today's behaviour. The Reminders page says whether it is
    installed and what it is for.
- **Phone checks:** done 2026-11-29: the sandbox's program list, `systemctl-user`, the
  session target, the plugin versions (PLATFORM.md). Still to see with the first build: the
  program running in the sandbox, D-Bus activation of the app from it, the handover, and the
  stand-in's memory.
- **Update 2026-11-29, first build on the phone (0.9.1-0.test6):** sailjail refuses the
  program under `harbour-timerecord.desktop`: it only starts that file's `Exec` command
  (PLATFORM.md, Sandboxing). The stand-in needs an identity of its own in the sandbox, or
  must run outside it. The owner chose its own identity: a hidden desktop file
  `harbour-timerecord-background.desktop` (Exec = the program; the app's OrganizationName and
  ApplicationName, so the app's data folder and bus name; Permissions=Notifications), and a
  sailjail profile `harbour-timerecord-background.profile` that whitelists
  `/usr/share/harbour-timerecord`. The stand-in skips the automatic backup, so it needs no
  Documents. Open until the phone shows it: whether Sailfish asks to allow the hidden app's
  permission when systemd starts it, or waits (sailfish-rag: a systemd start waits for consent
  that an interactive start would ask for). If it waits for good, the fallback is to run the
  stand-in outside the sandbox.
- **Update 2026-11-29, 0.9.1-0.test9 on the Jolla Phone (2026), 5.2.0.22:** Sailfish asked once
  to allow the hidden app's Notifications permission (it does not wait). The stand-in runs in
  its own sandbox at about 38 MB (the app: 142–149 MB). With it running, the app takes the name
  at start, and the stand-in takes it back after the app quits. A "Still checked in?" reminder
  came with the app closed, and tapping it started the app through D-Bus activation (the
  service file's invoker, started by `systemd --user`). Two fixes on the way: Nemo.DBus's
  `watchServiceStatus` never reports a name that is free from the start (test7; now
  `NameHasOwner`, `BusOwner.qml`), and the wait for the app restarted on every check (test8;
  now `startWait`). After a reboot the stand-in started with the session (80 s after boot)
  and took the name without the app being opened. Removing the add-on left no files and no
  process, and the app held the name on its own; only systemd kept the removed unit as
  "failed" (stopping the sandbox ends firejail with a non-zero code), so `%preun` now also
  runs `reset-failed`.
- **Update 2026-11-29, 0.10.0-0.test1 on the Jolla Phone (2026), 5.2.0.22:** installed over
  0.9.1-0.test12 together with the app, as one transaction (the old add-on requires the old
  app version). After a restart of the phone the stand-in started with the user session in
  its own sandbox (about 37 MB) and held the bus name while the app was closed. Accepted with
  this build. Not yet checked on the phone: that removing the add-on leaves no "failed" unit
  (the `reset-failed` in `%preun`).
- **Update 2026-12-05, Jolla Phone (2026), 5.2.0.22:** removing 0.10.0-0.test1 left no unit
  (not-found), no program, unit file or profile, no process and no "failed" unit. The
  0.11.0-0.test1 add-on then installed and started again.
- **Update 2026-12-11, the exact pin stays:** the add-on requires the app of exactly its
  version, so app and add-on install and update in one transaction (Harpoon does so; `pkcon`
  with both files; `deploy.sh` adds the add-on when the phone has it). The File Browser cannot
  update the app while the add-on is installed. The owner chose to keep the pin rather than
  `>= %{version}` (which would let the app update alone, at the price of mismatched pairs).
- **Consequences:** Two files per release (the `noarch` app and the `aarch64` add-on); a C++
  build in the SDK. The stand-in stays running, waiting, while the app is open. A windowless
  process reports itself as active (`windowless_app_state`), so it must not rely on
  `Qt.application.state`. `timed` / Nemo.Alarms stays the fallback if a check fails.

### D-038 — Cover next task: preview, then switch
- **Date:** 2026-11-29 · **Status:** Accepted
- **Context:** In the device test the owner tapped the cover's *next task* action a few times
  while checked in. Each tap switched at once (closing the running line and starting one with
  the next task), the cover gave no hint which task came next, and three quick taps left two
  zero-minute lines. The owner chose to preview first.
- **Decision:** Checked in, a tap only shows the coming task on the cover (`→ <task>`,
  highlighted); more taps cycle; `cover.switch_delay_sec` (default 3, 1–60, Settings → Backup
  & general) after the last tap the app switches once to the task shown, or not at all when
  the cycle ended on the running task. Checking in or out from the cover cancels a pending
  switch. Checked out, a tap picks the task for the next check-in at once, highlighted for the
  same time. The task line on the cover uses the highlight colours (static text).
- **Consequences:** One line per switch from the cover; the switch lands a few seconds after
  the last tap. Switching in the app (the task field) is unchanged.
- **Update 2026-11-29:** With 0.9.1-0.test11 the owner tapped pause right after a switch had
  landed: the pending switch was cancelled, but the double-tap guard swallowed the check-out,
  because it took the last press from the lines' raw times, which a switch writes too. The
  guard now keeps its own `ui.last_punch`, set only by check-in and check-out presses. An undo
  does not clear it: a check-in within the guard time after undoing one is still ignored.

### D-039 — Select several lines and delete them at once
- **Date:** 2026-11-29 · **Status:** Accepted
- **Context:** During the device test the owner had to delete many test lines one by one, each
  with its own five-second countdown, and asked for a way to select several and delete them.
- **Decision:** A line's long-press menu gains *Select several*, which starts a selection on that
  day with the line selected (per-item actions behind the long press, as the design guide
  says). While selecting, a tap selects or unselects a line (computed breaks cannot be
  selected), selected lines are highlighted, and the header reads "n selected · pull down to
  delete". The pulley then holds only *Cancel*, *Select all* and *Delete n lines* (at most
  four); the push-up menu is hidden. Deleting runs one countdown for all and is one undo step,
  "Delete lines" (`Store.delete_stamps`). Only lines still there when the countdown starts are
  deleted.
- **Consequences:** No new menu entry on the day page; the selection lives on that day's page.

### D-040 — A year at a glance
- **Date:** 2026-11-29 · **Status:** Accepted
- **Context:** The owner put the backlog's per-task and yearly statistics into 0.10.0. The data
  for it is there: day totals, the flexitime balance at any date, task totals, vacation.
- **Decision:** `calc.year_summary` (`api.year`): per month the worked time, target, ± and the
  balance at the month's end, the year's totals and balance, minutes per task and vacation;
  months after the current one are left out, as the balance leaves out days after today. The
  page *Year* opens from the month page pulley (its fourth item) on that month's year; its own
  pulley moves a year back or forward; the totals sit two by two, as a year's hours run to
  several digits.
- **Consequences:** The balance is computed per month from the tracking start; for a few years
  of data that is fast (five years: 0.04 s for every day, D-036).

### D-041 — RPMs built on GitHub too, as test builds
- **Date:** 2026-11-29 · **Status:** Accepted; revisits D-027 in part
- **Context:** The owner asked for the RPM build on GitHub, as in readefries/sfos-posthoorn's
  `build.yml`, so that every push and pull request has packages to review and try. D-027 kept
  the SDK off GitHub: the image is about 12 GB, and scratchbox2 cannot start its daemon in a
  runner's container without `--privileged` (posthoorn's finding).
- **Decision:** `ci.yml` gets an `rpm` job beside the tests. It frees disk space and runs the
  same `build` service as locally, with `docker/compose.ci.yml` adding `privileged: true` for
  the runner only. `docker/sdk.sh` takes `RELEASE` from the environment for both packages
  without touching the specs; CI sets `0.ci<run>.g<commit>`, a test build that sorts below the
  release `-1` and shows on the About page (D-035). Both RPMs and a `SHA256SUMS` file are the
  run's artifact, named `harbour-timerecord-<version>-<release>`. Releases stay as in D-027:
  built locally, uploaded by `./release.sh`; CI has no write token.
- **Consequences:** A pull request's packages can be installed as they are. Each run pulls the
  SDK image (minutes). A release is still not the CI artifact; uploading CI-built packages with
  a build provenance attestation is a later step (`TODO.md`, P7).

### D-042 — Releases built and published on GitHub
- **Date:** 2026-11-29 · **Status:** Accepted; supersedes the release part of D-027
- **Context:** The owner asked for the RPMs to reach the release page automatically. CI already
  builds both packages (D-041). posthoorn's release takes its version from Conventional
  Commits (semantic-release), which fits neither this repo's commit style nor the owner's
  `Tested:` line (D-033).
- **Decision:** The owner still decides: `./release.sh` keeps its checks (main clean and
  pushed, tag new, `docs/releases/<version>.md` with a `Tested:` line and known quirks, the
  README's file names), then checks that CI passed on that exact commit instead of running the
  tests itself, asks, and pushes the tag `v<spec version>`; it then follows the release run to
  its end. The tag starts `.github/workflows/release.yml`: it checks again (tag matches the
  spec, its commit is on `main`, CI passed on it, the notes), builds both RPMs with Release 1
  through the same `build` service as CI, writes `SHA256SUMS`, attests the RPMs' provenance
  (`actions/attest-build-provenance`, pinned by commit) and publishes a normal release with
  `./release.sh --notes` as its notes and GitHub's list of changes. Only this job has write
  permissions (contents, attestations, an id token), and only on a tag. A failed run can be
  repeated for the tag by hand (`workflow_dispatch`); it replaces the files of an existing
  release.
- **Consequences:** No local build or upload; the released files are built from the tagged
  commit on GitHub, and anyone can check them (`sha256sum -c SHA256SUMS`,
  `gh attestation verify <file> -R NearlyYearly/harbour-timerecording`). The tested test build
  and the release are two builds of the same sources, as before. CI now holds a write token for
  releases, limited to tag pushes, which only the owner makes.
- **Update 2026-12-11:** the owner wants the published notes short, only the changes. The
  file keeps its `Tested:` line and known quirks as the record, and `release.sh` still refuses
  without them, but `--notes` (and so the release) publishes only its last section,
  `## Changes`, between the packages table and the statement on unreviewed code.

### D-043 — A line without time yet is changed or withdrawn, not closed
- **Date:** 2026-12-05 · **Status:** Accepted
- **Context:** Switching the task closed the running line at "now" and started a new one;
  checking out set the check-out to "now". When the line had no time yet, both were clamped to
  the check-in and left a 0:00 line: picking the right task in the check-in's minute, or (the
  owner's screenshots, Jolla Phone (2026), 5.2.0.22, 2026-12-05) switching or checking out
  a line whose planned start from *Check in at…* lay ahead. The cover's preview
  (D-038) only made the first case rarer.
- **Decision:** A running line has time once the minute of the press is after its check-in
  (`Store._has_time`). Without time, `switch_task` only sets the line's task (one step,
  "Switch task"), and a check-out deletes the line (one step, "Cancel check-in", which *Undo*
  names and reverses). The test is on the press time, not the rounded one: a check-out that
  rounding moves back onto the check-in still keeps its 0:00 line, as time was worked.
  `punch_at` is unchanged: a chosen check-out equal to the check-in is meant.
- **Consequences:** No empty lines from quick task changes. A check-out in the check-in's
  minute removes the line; that minute had no time anyway, and the double-tap guard still
  keeps a second tap within `punch.debounce_sec` from doing it by accident.

### D-044 — The app's own folder below Documents
- **Date:** 2026-12-05 · **Status:** Accepted
- **Context:** Backups (manual, automatic, before a restore or an import) and CSV exports were
  written straight into `~/Documents`, between the owner's other files. The owner asked for a
  folder of their own and chose its name, its content and moving the old files.
- **Decision:** `files.FOLDER = "timerecord"`: backups and CSV exports go to
  `~/Documents/timerecord`; the backup list shows that folder. At start the app (not the
  background stand-in, which has no Documents) runs `files.tidy`: files directly in Documents
  whose names are the app's own (`timerecord-{backup,auto,before-restore,before-import}-*.json`,
  so also a backup renamed by hand that the list showed, `timerecord-YYYY-MM[-YYYY-MM].csv`,
  `timerecord-YYYY-Www.csv`) move
  into the folder, keeping their time; a name that already exists there is left alone. The
  Android import reads `timerec*.db[.gz]` from Documents and from the folder. The `Documents`
  permission whitelists the folder with what is below it, so the sandbox needs no change
  (Jolla Phone (2026), 5.2.0.22, 2026-12-05, 0.11.0-0.test1: the app created the folder and moved 22 files into it with their dates).
- **Consequences:** Anything that picked up a CSV export or backup from `~/Documents` by name
  needs the new path. Going back to an older version finds no backups in its list until they
  are moved back by hand.

### D-045 — Worked time counts every day, the ± from the flexitime start
- **Date:** 2026-12-08 · **Status:** Accepted
- **Context:** The week, month and year totals only counted days from the flexitime start
  (`balance.start`, else the first recorded day, D-013) up to today, while the calendar, the
  task minutes and the *target* label counted every day. In the month of the start the page
  showed *worked 78:00* next to 121:00 of work in the task list; a month before the start
  showed *worked 0:00* under a calendar full of hours. The owner chose between counting every
  day, counting from the start everywhere, or only explaining.
- **Decision:** `calc._totals`: worked time, breaks, work days, target and credits cover every
  day of the period up to today from the first recorded day on (or from the flexitime start,
  if that is earlier); the ± covers only the days from the flexitime start on, so it still
  adds up to the flexitime balance. When days before the flexitime start hold data, the
  summaries of periods that begin before it carry `counted_from`; `DeltaCell` then shows
  *from <date>* under the ± (with the year when it is another one). The month and week *target %1* label stays the
  period's whole plan.
- **Consequences:** Worked equals the calendar and the work tasks in every period. In the
  period of the start, worked minus target is not the ±; the line under it says why. Months
  before the first recorded day keep a target of 0:00, so a year begun in December does not
  show eleven months of target.

## Open questions

| # | Question | When |
|---|----------|------|
| Q1 | ~~A sample *Time Recording* backup for the importer~~ — received, see D-025 | P4 |
| Q2 | ~~License~~ — GPL-3.0-or-later (D-023) | P7 |
| Q3 | ~~Reminders with the app closed~~ — the optional background add-on (D-037, accepted, in 0.10.0); `Nemo.Alarms` the fallback | D-037 |
| Q4 | ~~German translation for v1?~~ — in 0.10.0 (D-031; *du*, Einstempeln / Ausstempeln) | P6 |
| Q5 | ~~Android import: limit the unpacked size of a `.gz`?~~ — a fixed 100 MB guard (D-036) | D-036 |
