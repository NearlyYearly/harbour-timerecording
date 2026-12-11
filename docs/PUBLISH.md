# Publishing — OpenRepos / Storeman

The first public target is **OpenRepos**, installed through **Storeman** or as a plain RPM.
No Harbour/Jolla Store submission: the validator refuses the `Notifications` permission, the
D-Bus service file and the license location (`PLATFORM.md`, D-005).

## Versioning

Bump `Version:` in both specs, `rpm/harbour-timerecord.spec` and
`rpm/harbour-timerecord-background.spec`, for each release (`MAJOR.MINOR.PATCH`, RPM release
`-1`), `VERSION` in `python/timerecord/version.py` (shown on the About page) and the file names
in `README.md`, and add a `%changelog` entry at the top of each spec, from the release notes.
`tests/test_version.py` fails when the versions differ or a changelog does not start with this
version.

## Release notes

Each release has `docs/releases/<version>.md`, committed before the release: a line saying who
tested on what, the known quirks with the trade-off behind each, and last a short `## Changes`
section. `release.sh` and the release workflow refuse to run without all three. Only the
`## Changes` section is published, between a packages table (with how to check the files) and
the README's statement on unreviewed code; GitHub's generated list of changes follows. The
`Tested:` line and the quirks stay in the repository as the record (D-042 update 2026-12-11).
`./release.sh --notes` shows the result. Releases are normal releases, not pre-releases
(D-033). Example:

```markdown
Tested: by the author on a Jolla Phone (2026), Sailfish OS <release>, in daily use since
<date>; pytest, QML tests and the desktop smoke run before the build.

## Known quirks
- Reminders with the app closed need the optional add-on, built for aarch64 phones only
  (D-037).
- Not in the Jolla Store: its validator does not allow the `Notifications` permission the
  reminders use, nor the D-Bus file that lets a notification start the app (D-005).

## Changes
- <what changed for the user, short, one line each>
```

## Build

`./release.sh` checks that the release is ready and CI passed on the commit, then pushes the
tag `vX.Y.Z` (the spec version). GitHub Actions builds both RPMs, the app and the optional
background add-on, attests them and publishes them with `SHA256SUMS` as the GitHub Release
(`BUILD.md`, D-042). The same build by hand:

```sh
docker compose run --rm test && docker compose run --rm qmltest && docker compose run --rm smoke
docker compose run --rm build
# -> RPMS/harbour-timerecord-<version>-1.noarch.rpm
#    RPMS/harbour-timerecord-background-<version>-1.aarch64.rpm
```

Sanity check before uploading (inside the SDK image, which has `rpm`):

```sh
docker run --rm -v "$PWD":/s:ro --entrypoint bash \
  coderus/sailfishos-platform-sdk-aarch64:5.0.0.43 -c '
    rpm -qip /s/RPMS/harbour-timerecord-*.rpm     # name, version, licence, summary
    rpm -qlp /s/RPMS/harbour-timerecord-*.rpm     # files
    rpm -qRp /s/RPMS/harbour-timerecord-*.rpm     # dependencies
    desktop-file-validate /s/harbour-timerecord.desktop'
```

## Signing (optional, recommended)

OpenRepos accepts unsigned packages, but Storeman warns about untrusted software. To sign,
create a GPG key and add `%_signature gpg` / `%_gpg_name <key>` to `~/.rpmmacros` in the build
container, then `rpm --addsign RPMS/harbour-timerecord-*.rpm` (both packages) and check with
`rpm -K`.
Publish the public key (`gpg --armor --export <id>`). Name and email for the key are your
choice; nothing in the build sends them anywhere.

## OpenRepos listing

1. Create a project at <https://openrepos.net>.
2. Package name **harbour-timerecord**; category *Applications* (or *Utilities*).
3. Upload the app's `.rpm` (noarch) and the optional add-on's (aarch64), which needs the app
   of the same version.
4. Paste the description below, add screenshots and the changelog.

Screenshots: `docs/images/screenshots/` (from the phone, with demo data, 516×1136 JPEG; the
originals are twice the size). `preview/shots/` are from the desktop stand-in and not suitable
for the store.

### Summary

```
Time recording with automatic breaks for Sailfish OS
```

### Description

```
Time Recording keeps track of your working time on Sailfish OS, in the spirit of the
Time Recording app for Android. Everything stays on your phone: no account, no network.

What it does:
- Check in and out with one tap, also from the cover; switch task while checked in.
- Tap a line to edit it, hold to delete, undo and redo every change.
- Automatic breaks by rule (e.g. more than 6 hours → 30 minutes), at an exact time or after
  hours worked, booked as a real check-out and check-in.
- Punch rounding and a guard against accidental double taps.
- Day notes for vacation, sickness, public holidays and comp time.
- Week and month views, flexitime balance, totals per task.
- Vacation per year: own days and carryover for each year, history of past years.
- Import from Time Recording - Timesheet App for Android by DynamicG (its backup file
  timerec.db.gz). Not affiliated with DynamicG.
- Day templates for your usual day.
- Reminders: still checked in, target reached, break time, not checked in yet.
- Select several lines and delete them at once; edit several days at once.
- The year at a glance; CSV export of a week or of months.
- JSON backups, also automatic.
- In English and German.

Notes:
- Reminders work while the app runs (also on the cover). With the app closed and after a
  restart, they need the optional add-on harbour-timerecord-background (64-bit ARM phones).
- An LLM-assisted app: an LLM wrote the code and no human has reviewed it. The author uses
  it every day on their phone. Keep backups. Feedback, issues and pull requests are welcome:
  https://github.com/NearlyYearly/harbour-timerecording
```

## Storeman

Users add the OpenRepos repository in Storeman and install **Time Recording**, or install the
RPM directly (Settings > Untrusted software, then open it in the File Browser).

## Checklist

- [ ] version bumped (both specs, version.py, README) and both changelogs updated
- [ ] `docs/releases/<version>.md` written (`Tested:` line, known quirks) and committed
- [ ] `test`, `qmltest`, `smoke` green; `build` succeeds
- [x] license decided, `LICENSE` added (D-023)
- [ ] installed and run through the device checklist (`TODO.md`, P5)
- [ ] (optional) RPM signed and key published
- [ ] OpenRepos project created, RPM + description + screenshots uploaded
