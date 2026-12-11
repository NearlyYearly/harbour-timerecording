# Working instructions — harbour-timerecord

Instructions for anyone (human or AI agent) changing this repository. Follow these
unless a decision in `docs/DECISIONS.md` says otherwise.

## Project facts

- App / package name: `harbour-timerecord` (display name *Time Recording*)
- Stack: Qt 5.6 QML + Sailfish Silica UI + Python 3.8 logic via PyOtherSide (D-002)
- Target: Sailfish OS 5.x (aarch64), built against the 5.0.0.43 target, `noarch` RPM (D-001)
- Data: SQLite in `~/.local/share/org.timerecord/harbour-timerecord/`. Local only.
- Distribution: direct RPM install / OpenRepos (D-005); source on GitHub
- License: GPL-3.0-or-later (D-023)

## Golden rules

1. **Local-first.** Never open a network connection. Do not add the `Internet` sailjail
   permission. No analytics, crash reporting or remote config.
2. **Every change is undoable.** All data writes go through `Store` so they land in the undo
   log (D-006). Never write to the database from `api.py` or QML directly.
3. **Tunables are settings.** Thresholds, rates, intervals and lead times live in
   `settings.DEFAULTS` and are editable in the Settings pages — never hardcoded (D-021).
4. **Schema changes need a decision + migration.** Append to `db.MIGRATIONS` and to
   `docs/DECISIONS.md`; never edit a shipped migration.
5. **UI uses platform tokens.** Silica components and `Theme.*` values only — no hardcoded
   colors, sizes or fonts (D-016).
   - Colors: `Theme.primaryColor`, `secondaryColor`, `highlightColor`,
     `secondaryHighlightColor`, `highlightBackgroundColor`, `errorColor`; tints via
     `Theme.rgba(color, Theme.opacity*)`. Running / positive → `highlightColor`,
     negative / warning → `errorColor`.
   - Opacity: `Theme.opacityFaint`, `opacityLow`, `opacityHigh`, `opacityOverlay`,
     `highlightBackgroundOpacity` (plain `0` / `1` for hidden / shown are fine).
   - Sizes: `Theme.padding*`, `itemSize*`, `iconSize*`, `fontSize*`, `horizontalPageMargin`,
     `buttonWidth*`. Ratios that split space (`width / 4`) are layout, not sizes.
   - Prefer Silica components (`Notices`, `ColorPickerDialog`, `ValueButton`, …) over custom ones.
   - Exception: task and day-type colors are user data (stored in the database), not UI style.
   - Enforced by `tests/test_qml_tokens.py`; the preview stand-ins in `preview/shim` are exempt.
6. **All user-visible text is translatable** via `qsTrId("timerecord-<file>-<words>")` with
   its English text in a `//% "…"` line before it (or `/*% "…" */` inline when a line has
   several). After changing texts run `docker compose run --rm i18n` and commit
   `translations/*.ts` (D-031). Text built in Python is translated in QML.
7. **Qt 5.6 only.** Old `Connections { onFoo: }` syntax, no `topPadding`, no ES6
   (`let`, `const`, arrow functions, `findIndex`, `padStart`, `Qt.callLater`, …). The
   preview's Qt 5.15 accepts all of these, so `tests/test_qml_qt56.py` checks for them.
8. **PyOtherSide cannot pass JS `null`.** Send `-1` / `""` for "none" (`Backend.optId`,
   `api._opt`); JS numbers arrive as floats (`api._clean`) (D-019).
9. **Use allowed APIs.** If a module, permission or package is not in `docs/PLATFORM.md`,
   record a decision before adding it.

## Platform reference: sailfish-rag

What a Sailfish OS app should use, and how it should look and behave, comes from
[sailfish-rag](https://github.com/moWerk/sailfish-rag): in its own words, "curated SailfishOS
and mainline-porting knowledge, kept as structured JSON so an LLM can retrieve it instead of
guessing". Read a checkout next to this repository (`../sailfish-rag`) if there is one,
otherwise the GitHub repository. As it asks, point at the folder that matches the task: for
this app that is `SailfishOS/`, never `Mainline/` (the hardware below the OS).

- `SailfishOS/AGENTS.md` first: the app-side working practice condensed into one file, which
  points at the JSON for the detail.
- `SailfishOS/design_guide.json` before adding or changing UI: the platform's design and UX
  specification (principles, gestures, navigation, Theme as the single style source, the
  colour signal, Jolla's porting pitfalls, Silica components, icons, ambience, Jolla's
  Definition of Done, a refactor checklist).
- `SailfishOS/system_icons.json`: check every theme icon name against it before writing it
  into QML (717 names, all resolved on a 5.1.0.11 device).
- `SailfishOS/app_development.json`: what porting a QML app actually took (Qt 5.6 gaps,
  logging, cover, icons, store rules, sailjail permissions, notifications, store validation).

Its entries carry a confidence label and the release and date they were measured on; repeat
them when citing one, and do not treat an inferred finding as confirmed (for example opening
links from the sandbox, `docs/PLATFORM.md`). Where it and this file differ, this file wins and
`docs/DECISIONS.md` says why: no agent installs anything on the phone (the only phone is the
owner's daily phone, see *Do not*), and releases are normal releases, not pre-releases (D-033).

## Definition of done (per change)

- [ ] `docker compose run --rm test` green (logic, API, token rule, Qt 5.6 rule)
- [ ] `docker compose run --rm qmltest` green if `preview/shim` changed
- [ ] `docker compose run --rm lint` green (qmllint: every QML and JS file parses)
- [ ] `docker compose run --rm smoke` prints only `SMOKE …` lines (no QML warnings;
      `preview/check-smoke.sh` checks a saved log, as CI does)
- [ ] `docker compose run --rm build` produces the RPM
- [ ] New logic has a unit test in `tests/`
- [ ] Strings use `qsTrId` + `//%`, and `translations/*.ts` is regenerated (`i18n`)
- [ ] UI changes follow sailfish-rag's `design_guide.json`; theme icon names are in its
      `system_icons.json`
- [ ] No new permission, package or dependency without a `docs/DECISIONS.md` entry;
      dependencies pinned (`requirements.in` → `requirements.txt` with hashes, images by digest)
- [ ] `docs/TODO.md` and/or `docs/DECISIONS.md` updated if scope changed
- [ ] No data loss on app update; backup and restore still work

## Repo layout

```
python/timerecord/           # logic: db, store (writes + undo), rules, calc, reminders,
                             #        backup, android (import), settings, api (PyOtherSide)
qml/                         # QML: harbour-timerecord.qml, pages/, components/, cover/
  components/Backend.qml     # the only bridge to Python
  background/                # the add-on's windowless stand-in (ships with the app, D-037)
background/                  # the optional add-on's program and systemd unit (aarch64, D-037)
tests/                       # pytest, incl. the QML token, Qt 5.6 and translation rules
translations/                # id-based catalogues (.ts); harbour-timerecord.ts = English
preview/                     # desktop preview: shim/ (Silica + Nemo stand-ins), tests/, smoke
.github/workflows/ci.yml     # CI: tests and both RPMs on push/PR (D-027, D-041)
.github/workflows/release.yml # a tag vX.Y.Z: build, attest, publish the release (D-042)
dbus/                        # D-Bus service file (notification tap starts the app)
docker/                      # Dockerfiles, the SDK build script, its CI override
rpm/                         # .spec of the app (noarch) and of the background add-on (aarch64)
icons/                       # launcher icons (rendered from the SVG)
harbour-timerecord.desktop   # launcher + [X-Sailjail] permissions
deploy.sh                    # copy + install the RPM on the phone (run by the phone's owner)
release.sh                   # check, tag and push; GitHub publishes the release (run by the owner)
docs/                        # plan, todo, decisions, platform notes, build, publish,
                             # releases/<version>.md (release notes, PUBLISH.md)
```

## Build & run

Everything runs in containers (D-004). Details and phone setup are in
[`docs/BUILD.md`](docs/BUILD.md).

```sh
docker compose run --rm test      # pytest (Python 3.8, like SFOS 5)
docker compose run --rm qmltest   # QML tests for the preview stand-ins
docker compose run --rm lint      # qmllint over qml/ (syntax of every file)
docker compose run --rm smoke     # headless run over every page -> preview/shots/
docker compose run --rm preview   # run the app on the desktop (Wayland)
docker compose run --rm icons     # render icons from icons/harbour-timerecord.svg
docker compose run --rm i18n      # update translations/*.ts from the qsTrId texts
docker compose run --rm build     # -> RPMS/harbour-timerecord-<ver>-1.noarch.rpm
```

Install on the phone (hand these to the phone's owner; do not run against a device yourself):

```sh
./deploy.sh [--build] [ip]  # copy + install the spec's version (+ the add-on if installed)
scp RPMS/harbour-timerecord-<ver>-1.noarch.rpm defaultuser@192.168.2.15:
ssh defaultuser@192.168.2.15 devel-su pkcon install-local -y harbour-timerecord-<ver>-1.noarch.rpm
```

Sandboxing is **off** when launched from a terminal. To test real permissions on the phone:

```sh
sailjail -p harbour-timerecord.desktop -- /usr/bin/sailfish-qml harbour-timerecord
```

## Conventions

- Logic in `python/timerecord/`, UI in `qml/`, tests in `tests/`.
- QML calls Python only through `Backend.run()` (reads) and `Backend.mutate()` (writes,
  refreshes status and emits `dataChanged()`).
- A page can be closed while a `Backend.run()` / `mutate()` call is still running; its ids are
  then `null`. Callbacks that write to a page, dialog or delegate check the id first
  (`function(m) { if (view) view.month = m }`).
- An accepted or cancelled dialog is destroyed right away, before an async callback returns.
  A callback started from `onAccepted` must not use the dialog's ids or properties: copy
  `backend` and any text into local variables first (see `ImportDialog.qml`).
- Python stays stdlib-only and Python 3.8 compatible.
- Times are local ISO strings at minute resolution; a line belongs to its check-in day.
- Versioning: `MAJOR.MINOR.PATCH`, RPM release `-1`; bump the spec,
  `python/timerecord/version.py` (the About page; a test compares it with the spec) and the
  README together.
- License GPL-3.0-or-later (D-023): new source files start with
  `SPDX-License-Identifier: GPL-3.0-or-later` (after a shebang or `.pragma library`).
- Commit messages: `area: short summary` (at most 50 characters, e.g.
  `breaks: merge touching parts`). One concern per commit. The body, wrapped at 72, says
  why, how, `Checked:` (what ran, how) and `Not checked:` (what nobody has seen or tried).
- No `Co-Authored-By` line for a model. A commit made with an LLM ends with the two LLMGD
  v0.3 disclosure lines (D-030), graded from evidence, never upgraded to look better:

  ```
  Disclosure: LLMGD-<n> · origin O<n> (<plain one-line summary>)
  LLMGD: v0.3; assurance=A<n>; flags=<U,T,R|none>; origin={O0:.x,O1:.y}; origin_headline=O<n>; scope=<code+docs+…>; graded-by=<model>; retrieval=<author-side|third-party|self-claimed>
  ```

  `T` only when tests or a build ran in the session (observed) or the owner reports testing
  (attested); `U` only with a citable sign that the owner understood the substance; `X`
  (external review) is never self-claimed. Tiers and flags:
  [SPEC.md](https://github.com/moWerk/llmgd-specs/blob/main/SPEC.md).

## Where things go

| You have... | Put it in... |
|-------------|--------------|
| A new or reversed decision | `docs/DECISIONS.md` |
| A task to do | `docs/TODO.md` |
| A platform fact / API behaviour | `docs/PLATFORM.md` |
| A scope change | `docs/PLAN.md` |
| A new tunable | `settings.DEFAULTS` + a Settings page |

## Do not

- Add dependencies for a few lines of code.
- Add networking, analytics or crash reporting.
- Store data outside the app's sandboxed directory (backups and CSV exports go to
  `~/Documents/timerecord`, D-044).
- Delete tasks or day types — archive them (D-018).
- Install, remove, start or stop anything on the phone, use `devel-su` or write there; hand
  those commands to the owner. The only phone is the owner's daily phone (Jolla Phone (2026),
  Sailfish OS 5.2.0.22); there is no test device. Never call the app's bus name directly:
  that starts the app.

## Escalation points

- **Closed-app reminders** — without the optional add-on, reminders only run while the app
  runs (D-014). The add-on (D-037) is a windowless stand-in under its own hidden desktop file
  and sailjail profile; it and the app hand the bus name over (`BusOwner.qml`,
  `qml/background/Handover.js`). sailjail only starts a desktop file's own `Exec`.
- **Notification tap / sandbox** — the bus name must stay `<OrganizationName>.<ApplicationName>`
  (D-015); changing identifiers breaks data paths and updates (D-022).
- **Harbour validation** — the validator accepts a QML-only app with
  `Exec=sailfish-qml harbour-timerecord` (no C++ launcher); it still refuses the
  `Notifications` permission, the D-Bus service file and the license path
  (`docs/PLATFORM.md`, D-005).
- **Android import** — the mapping was checked against a real backup (D-025). Never commit
  a real backup or data from it; tests use `tests/android_fixture.py`.
