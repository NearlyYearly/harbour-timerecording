# harbour-timerecord

Time recording for SailfishOS (Silica UI, Python logic via PyOtherSide), modelled on
*Time Recording - Timesheet App* for Android (by DynamicG): check in/out, tasks, day notes,
automatic break rules, punch rounding, undo/redo, week/month views, flexitime and vacation per
year, day templates and JSON backups.

<table>
  <tr>
    <td><img src="docs/images/screenshots/day.jpg" alt="Day page: checked in, three lines and a planned break" width="200"></td>
    <td><img src="docs/images/screenshots/cover.jpg" alt="The cover on the home screen, previewing the next task" width="200"></td>
    <td><img src="docs/images/screenshots/month.jpg" alt="Month page: calendar, totals, vacation and minutes per task" width="200"></td>
    <td><img src="docs/images/screenshots/finished-day.jpg" alt="A finished day with meetings and support" width="200"></td>
  </tr>
  <tr>
    <td align="center">Today, checked in</td>
    <td align="center">The cover</td>
    <td align="center">A month at a glance</td>
    <td align="center">A finished day</td>
  </tr>
</table>

Screenshots from a Jolla Phone (2026) with demo data (0.10.0).

> **LLM-assisted app; no human has reviewed the code.** An LLM (Anthropic's Claude, through
> Claude Code) wrote the code, the tests and these docs. The author decides what the app does
> and how it behaves, uses it every day on their phone and tries new builds there, but has not
> reviewed the code. Keep backups (Settings → Backup & general) and expect bugs that the tests
> and daily use have not found. Issues and pull requests are welcome.

Releases are normal GitHub releases, not pre-releases ([D-033](docs/DECISIONS.md)). Every
commit ends with LLMGD disclosure lines that grade how it was made and tested
([D-030](docs/DECISIONS.md)). For the app as a whole, as of 2026-11-26 (origin weighted by the
lines each commit changed):

    Disclosure: LLMGD-2 · origin O1 (the author set the features and tests them in daily use on their phone; an LLM wrote all code, tests and docs; no human has reviewed the code)
    LLMGD: v0.3; assurance=A2; flags=T; origin={O0:.06,O1:.94}; origin_headline=O1; scope=code+tests+build+docs; graded-by=claude-opus-5-5; retrieval=self-claimed

## How it was tested

Each section below ends with *What was checked, and what was not*. What they share:

- **Phone:** the author's daily use on a Jolla Phone (2026) with Sailfish OS 5.2.0.22. Each
  section names what the author has used there (reported 2026-11-26).
- **Tests:** `pytest` on the Python logic under Python 3.8, as on the phone, and rules on the
  QML (platform tokens, Qt 5.6 syntax, translations). CI runs them on every push to `main`
  and every pull request, and builds both RPMs as a test build of the commit.
- **Desktop preview:** a headless run opens every page, takes screenshots and fails on any QML
  warning. It runs the real QML and Python, but on Qt 5.15 with a stand-in for Silica
  (`preview/shim`), so it shows layout and logic, not how Silica behaves on the phone.
- **Not done anywhere:** a human code review, a run in the Sailfish SDK emulator, another
  phone or Sailfish OS release, a language other than English and German.

## Day page

Check in and out with one tap, also from the cover, and switch the task while checked in. Tap
a line to edit it, hold it to delete it (with a remorse timer). To delete several, hold a line
→ *Select several*, tap the others, then pull down → *Delete n lines*: one countdown, one undo
step. Swipe left and right between days. A line without time yet (still in the check-in's
minute, or before a planned start from *Check in at…*) leaves no 0:00 line behind: switching
the task changes its task, and checking out withdraws the check-in (*Undo* brings it back).

Menus: the pulley (top) holds *Settings* and the actions for the shown day: *Day type & note*
(one tap per type, keeps the note text; its pulley opens the note), add line, and today *Check
in at… / Check out at…* for a forgotten punch (exact time, no rounding), on other days *Go to
today*. The push-up menu (bottom) opens *Week*, *Month*, *Templates* and *Edit several days*.
*Undo* sits above the day's lines whenever there is a step to undo, with the step's name;
right after an undo, *Redo* appears beside it.

The day page opens on today, also when the running app comes to the front. Left open past
midnight, it moves on to the new day unless you are checked in or looking at another day.
A check-in/out within *n* seconds of the previous one is ignored (Settings → Backup & general).

**What was checked, and what was not**
- On the phone: checking in and out from the page and the cover, editing and deleting lines,
  undo and redo; the current menus and the Undo row in the test build 0.8.4-1.test1; switching
  task while checked in, the double-tap guard and coming back to today (2026-11-29); deleting
  several lines with one countdown and one undo (0.10.0-0.test1); switching the task and
  checking out in the check-in's minute (0.11.0-0.test1).
- Tests: `test_store.py` (punching with rounding, a chosen time, switching task, undo/redo and
  its depth); QML tests of the stand-in's pulley, push-up menu and swipe gestures; the desktop
  run opens both day menus.
- Not checked on the phone: moving on past midnight, landscape.

## Automatic breaks

Settings → Break rules, three modes:
- **Check out & in** (default): on check-out, a missing break becomes a real check-out at the
  break start and check-in at its end. Each rule can have its own exact time
  (e.g. > 6:00 → 30 min at 12:00, > 9:00 → 45 min at 15:00); otherwise the general placement
  applies (after hours worked, or an exact time). While checked in the break shows as planned.
  If a break would end exactly at the check-out, it is stored as a break line instead.
- **Show break line**: computed break shown in the list, lines untouched.
- **Deduct only**: subtracted from the total.

While checked in, planned breaks assume the day lasts until the target is reached, so a
12:00 break shows (and is announced) from the morning on; totals only deduct what is due.

**What was checked, and what was not**
- On the phone: *Check out & in* splitting a long day at the break; totals following a changed
  break rule.
- Tests: `test_rules.py` (thresholds, placement, gaps, each mode) and `test_breaks_and_views.py`
  (splitting at check-out and undoing it, exact rule times, planned breaks while checked in).
- Not checked on the phone: the *Show break line* and *Deduct only* modes.

## Week, month, flexitime and vacation

*Week* and *Month* (push-up menu) swipe like the day page; tapping a day opens it on the day
page. The month page shows a calendar grid, the month's totals, the year's vacation and the
totals per task. Its pulley opens *Flexitime* (the balance counts from the first recorded day,
plus an opening balance), *Vacation*, *Year* and *CSV export*. *Year* shows a year at a
glance: worked, target, ± and flexitime, vacation, each month with its ± and the flexitime at
its end, and the minutes per task; its pulley moves to the year before or after.

Below the totals, a row leads a level up: the week page to its month, the month page to its
year. *CSV export* sits in the same place on all three, nearest the finger in the pulley, set
to the period shown (the week; the month; January up to this month), and in Settings. Worked
time counts every recorded day; the ± counts from the flexitime start, and when there is data
before it, the period of the start says *from <date>* under the ± (D-045).

Vacation: one entry per year with its own days and carryover; add past years, see the days
taken and planned per year. A year without an entry gets the days of the latest earlier year.
Days come from day types and tasks that use vacation.

**What was checked, and what was not**
- On the phone: the week and month pages, the flexitime balance, the vacation page and the year
  page (0.10.0-0.test1).
- Tests: `test_breaks_and_views.py` (week summary, month totals, flexitime from the first
  recorded day) and `test_vacation.py` (years, fallback, days taken, undo, the schema
  migration, older backups).
- Not checked on the phone, and not planned: updating from 0.6.0 or older with its vacation
  numbers. Only the author ever had those versions; the migration is tested on the desktop.

## Several days and templates

*Edit several days* (push-up menu): a week is preselected, *From*/*To* change the range and
« » move it by its length. The working days are ticked; set or clear a day note on all of them
or add a template, each as one undo step.

*Templates* (push-up menu): save a day with finished lines as a template (pulley), rename or
delete it, tap it to add it to the shown day.

**What was checked, and what was not**
- On the phone: setting day notes or a template on a range of days; vacation on a preselected
  week landed on Monday to Friday only, and one undo removed all five (2026-11-29).
- Tests: `test_store.py` (day notes on several days, also through the API) and
  `test_breaks_and_views.py` (templates saved and applied, on several days as one undo step).
- Not checked on the phone: applying a template to several days and undoing it.

## Reminders and cover

Reminders (Settings → Reminders): still checked in after *n* hours, target reached, automatic
break starts, not checked in by a time. They run while the app is open, also in the
background/on the cover with the display off (Nemo.KeepAlive). Tapping a notification opens
the app (D-Bus name `org.timerecord.harbour-timerecord`, started via
`dbus/org.timerecord.harbour-timerecord.service` when not running).

With the app closed, reminders need the optional add-on `harbour-timerecord-background`, a
second RPM on the release page for 64-bit ARM (aarch64) phones (D-037). It is a small program
without a window, started with the user session in a sandbox of its own, that sends the same
reminders from the app's settings and data and steps aside while the app runs. Sailfish asks
once for its notification permission. Everything else works without it; Settings → Reminders
says whether it is installed. Removing it brings back reminders only while the app is open.

Cover: state and task, worked vs. target with a progress bar, day ± and flexitime, next break;
actions check in/out and next task. Checked in, a tap on *next task* only shows the coming task
(`→ Leave`); more taps cycle; the switch follows a few seconds after the last tap, as one line
(Settings → Backup & general). Checked out, it picks the task for the next check-in.

**What was checked, and what was not**
- On the phone: reminders arriving, also with the display off and the app on the cover;
  tapping one opened the app; checking in and out from the cover; the next-task preview, and
  a check-out right after a switch. With the add-on (test builds 0.9.1-0.test9 to test12):
  the permission asked once, a reminder with the app closed, tapping it started the app,
  the app and the add-on handing over both ways, reminders after a reboot, removing it.
- Tests: `test_reminders.py` (each kind, its time, once per day, switched off),
  `tst_handover.qml` (the add-on's handover rules); the desktop run shows the cover, words
  one reminder and runs the add-on's stand-in once.
- On the phone, also: removing the add-on left no unit, file or process and no "failed" unit
  (2026-12-05).
- Not checked on the phone: the add-on on any other phone.

## Import from Android

Settings → Import from Android imports from *Time Recording - Timesheet App* for Android by
DynamicG (`com.dynamicg.timerecording`). Make a backup in that app, copy `timerec.db.gz` to
`~/Documents` (or `~/Documents/timerecord`), pick it, check the preview, import. Tasks, lines, day notes, templates,
vacation per year and (optionally) targets, break rules and the flexitime carryover come over;
days that already have lines here are left alone. One undo step removes the import again.
Tasks keep Android's rules (Settings → Tasks): share that counts as work (on call = 0 %),
no target (public holiday) and uses vacation. This app is not affiliated with DynamicG.

**What was checked, and what was not**
- On the phone: importing `timerec.db.gz`; balance and vacation matched the Android app.
- Tests: `test_android.py` on a made-up database in the same format
  (`tests/android_fixture.py`); the mapping and the balances were compared with a real backup
  on the desktop (D-025), which is not in the repository.
- Not checked: backups from other versions of the Android app than the one tried.

## CSV export

Month page pulley → CSV export (that month), or Settings → CSV export (this month): one month,
several months or a week (Monday to Sunday, this week by default) as a CSV with one row per
interval, `~/Documents/timerecord/timerecord-<YYYY-MM>.csv` or `timerecord-<YYYY>-W<ww>.csv`:

    datum;typ;von;bis
    2026-10-15;Normalarbeitszeit;07:30;11:30
    2026-10-15;Pause;11:30;12:15
    2026-10-15;Normalarbeitszeit;12:15;16:00
    2026-10-15;Rufbereitschaftseinsatz;18:00;18:30

Work lines are cut around breaks (break lines, automatic breaks, gaps when they count as
breaks). The type of work, of breaks and of each task is set on the same page; days still
checked in are left out. Day notes (day type or note text, names and times on the same page):

- *Dienstreise*: 06:30–11:30 work, 11:30–12:00 break, 12:00–14:42 work, instead of the
  day's own work and breaks (lines of a task with its own type stay).
- *Rufbereitschaft*: a `Rufbereitschaft TVL` row, Mon–Fri from the day's last work to the
  next day's first work, Sat/Sun 07:00 to 07:00.

**What was checked, and what was not**
- On the phone: exporting a month and importing the CSV; the export settings kept after the
  update from 0.9.0 (0.9.1-0.test4); exporting a week (0.10.0-0.test1).
- Tests: `test_export.py` (work cut around breaks, gaps, running days, business trips, on-call
  standby, the type settings).
- Not checked on the phone: exporting several months at once.

## Backups

Settings → Backup & general: export a backup now, or automatically every *n* days keeping the
latest *n*, as JSON in `~/Documents/timerecord/timerecord-*.json`. *Restore* replaces all data
with one of them; the current data is saved first.

Backups and CSV exports have their own folder, `~/Documents/timerecord`, so they do not mix
with other files in Documents (D-044). At its first start, a version with the folder moves the
backups and CSV exports that earlier versions left directly in Documents into it; it moves only
its own file names and never overwrites a file that is already there.

**What was checked, and what was not**
- On the phone: a backup landing in `~/Documents`, and a restore (before the folder); with
  0.11.0-0.test1 the folder was created and 22 backups and exports moved in with their dates,
  a backup renamed by hand among them.
- Tests: `test_store.py` (round trip, foreign files refused, automatic interval and pruning),
  `test_vacation.py` (older backups convert) and `test_files.py` (only the app's own files
  move, nothing is overwritten, the background add-on moves nothing).
- Not checked on the phone: restoring a backup from an older app version.

## Languages

The app is in English and German; the phone's language setting picks one. Its texts are
id-based (`qsTrId`, D-031): `translations/harbour-timerecord.ts` is the English catalogue, and a
language is added as `translations/harbour-timerecord-<lang>.ts`. The German one addresses the
user with *du* and says *Einstempeln* / *Ausstempeln* for check in / out. Day counts use the
language's decimal point (*33,5 Tage*).

To see a language on every page, the headless preview run takes its catalogue:

```sh
docker compose run --rm -e SMOKE_LANG=de -e LANG=de_DE.UTF-8 -v "$PWD/preview/shots/de:/shots" smoke
```

**What was checked, and what was not**
- On the phone: the first build with the catalogue (0.8.4-1.test1) worked; had the catalogue
  not loaded, the app would show ids instead of text.
- Tests: `test_translations.py` (every text has an id and an English source, the catalogue is
  current, texts made in Python are translated in QML; every language is complete, finished,
  keeps each text's placeholders and has both plural forms).
- On the phone: German on several pages and in Settings (0.10.0-0.test1).
- Desktop preview: every page in German, with texts shortened where they ran over the edge.
- Not checked on the phone: every page in German; Silica's own components may wrap or cut a
  text differently from the preview's stand-ins.

## Develop

Everything runs in containers:

| Command | What it does |
|---|---|
| `docker compose run --rm test` | pytest for the Python logic (Python 3.8, like SFOS 5) |
| `docker compose run --rm preview` | runs the app on the desktop (Wayland); data in `preview/home` |
| `docker compose run --rm smoke` | headless run, screenshots of every page into `preview/shots` |
| `docker compose run --rm qmltest` | QML tests for the preview stand-ins (pulley, push-up menu, swipe gestures) |
| `docker compose run --rm lint` | qmllint over `qml/`: every QML and JS file parses |
| `docker compose run --rm icons` | renders `icons/*/harbour-timerecord.png` from the SVG |
| `docker compose run --rm i18n` | updates `translations/*.ts` after UI texts changed |
| `docker compose run --rm build` | builds `RPMS/harbour-timerecord-<version>.noarch.rpm` with the Sailfish SDK |

The preview uses a small stand-in for Sailfish Silica (`preview/shim`), so it looks close
to, not exactly like, the device. Pull the page down from the top for the pulley menu, up past the end for the push-up menu (or tap the strip at the top / bottom),
swipe right to go back (in a dialog: cancel; swipe left accepts), or the button top-left / Escape; the cover is shown on the right.

## Install on the phone

Without developer mode: allow Settings → Untrusted software, copy the RPM to the phone
(e.g. `~/Downloads`), open it in the File Browser and tap Install. Dependencies come from
the Jolla repositories automatically; installing a newer RPM keeps the data. With the add-on
installed, the File Browser cannot update the app: the add-on requires the app of exactly its
own version, and the File Browser installs one file at a time. Update with Harpoon or `pkcon`
(both files at once, below), or remove the add-on first and install it again afterwards.

With developer mode (Settings → Developer tools, set a password), from the host:

    ./deploy.sh <phone-ip>      # or by hand:
    scp RPMS/harbour-timerecord-0.11.1-1.noarch.rpm defaultuser@<phone-ip>:
    ssh defaultuser@<phone-ip> devel-su pkcon install-local -y harbour-timerecord-0.11.1-1.noarch.rpm

The optional add-on for reminders with the app closed needs the app of exactly its own
version, so app and add-on go in one transaction, both for the first install and for every
update (`deploy.sh` adds the add-on by itself when the phone has it):

    scp RPMS/harbour-timerecord-0.11.1-1.noarch.rpm RPMS/harbour-timerecord-background-0.11.1-1.aarch64.rpm defaultuser@<phone-ip>:
    ssh defaultuser@<phone-ip> devel-su pkcon install-local -y harbour-timerecord-0.11.1-1.noarch.rpm harbour-timerecord-background-0.11.1-1.aarch64.rpm

Updating one of them alone is refused ("requires 'harbour-timerecord = 0.11.0', but this
requirement cannot be provided"). Jolla Phone (2026), 5.2.0.22, 2026-12-11: both files in one
`pkcon install-local` updated 0.11.0-1 to 0.11.1-0.test1. Harpoon installs all files of a
release in one transaction, so it is not affected.

### With Harpoon

[Harpoon](https://github.com/JuhaniLehtimaeki/Harpoon) installs apps straight from their
releases and keeps them up to date. In Harpoon, pull down → *Add app* and scan the code, or
enter `https://github.com/NearlyYearly/harbour-timerecording`:

[![Add to Harpoon](docs/images/add-to-harpoon.png)](https://github.com/JuhaniLehtimaeki/Harpoon)

With Harpoon 0.8.3 or newer the defaults are right: on a 64-bit phone (`aarch64`, e.g. the
Jolla Phone or an Xperia 10 II or newer) Harpoon installs and updates the app together with
the optional add-on for reminders with the app closed; on a 32-bit phone it installs the app,
as the add-on is not built for it. For the app without the add-on, set the app's *Package
filter* to `^harbour-timerecord-[0-9]` (in the app's page, pull down → *App settings* → *Show
advanced settings*, under *Packages*). Harpoon 0.8.2 and older drop the `noarch` app on a
64-bit phone: update Harpoon first, then close and reopen it, as a Harpoon that updated itself
keeps running the old version until it is restarted.

To have Harpoon refuse any package this repository did not build, set *Check build
provenance* to *Refuse unless verified*, *Signed only by the workflow* to `release.yml` and
*Signed only from refs matching* to `refs/tags/.*`.

On the phone: Harpoon 0.8.3 installed 0.11.0 on a Jolla Phone (2026), Sailfish OS 5.2.0.22,
app and add-on together, with the checksums of the release (2026-12-08). The change behind it
is [Harpoon PR #15](https://github.com/JuhaniLehtimaeki/Harpoon/pull/15), from this project.

Data: `~/.local/share/org.timerecord/harbour-timerecord/timerecord.sqlite`.
Backups (manual and automatic) and CSV exports: `~/Documents/timerecord/`.

The package starts through `sailfish-qml`, so it installs fine by hand or from
OpenRepos/Chum. Harbour (the Jolla Store) refuses it as it is: its validator does not allow the
`Notifications` permission, the D-Bus service file or the license location
([`docs/PLATFORM.md`](docs/PLATFORM.md)). A C++ launcher is not needed.

## Docs

- [`AGENTS.md`](AGENTS.md) — working instructions: rules, definition of done, layout

- [`docs/PLAN.md`](docs/PLAN.md) — scope, architecture, data model, phases, risks
- [`docs/PLATFORM.md`](docs/PLATFORM.md) — Sailfish OS facts the decisions rest on
- [`docs/DECISIONS.md`](docs/DECISIONS.md) — decision log (append-only)
- [`docs/TODO.md`](docs/TODO.md) — task list per phase, device checklist
- [`docs/BUILD.md`](docs/BUILD.md) — build, test, preview, install on the phone
- [`docs/PUBLISH.md`](docs/PUBLISH.md) — OpenRepos / Storeman release runbook

## Layout

- `python/timerecord/` — `db` (schema/migrations), `store` (all changes + undo log),
  `rules` (breaks, rounding), `calc` (day totals), `backup`, `export` (CSV export), `settings` (all tunables), `api` (QML entry points)
- `qml/` — `pages/`, `components/` (`Backend.qml` is the Python bridge), `cover/`
- `rpm/`, `harbour-timerecord.desktop`, `icons/`, `docker/`, `preview/`

## License

GPL-3.0-or-later, see [`LICENSE`](LICENSE).
