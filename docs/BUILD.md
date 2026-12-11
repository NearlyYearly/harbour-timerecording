# Building harbour-timerecord

How to test and produce the `harbour-timerecord` RPM. Everything runs through
`docker compose` (D-004); no SDK install, no venv, no sudo.

## Option 1 — container build (default)

```sh
docker compose run --rm build
```

Output: `RPMS/harbour-timerecord-<version>-1.noarch.rpm`.

The service runs the community **Sailfish Platform SDK** image
[`coderus/sailfishos-platform-sdk-aarch64`](https://hub.docker.com/r/coderus/sailfishos-platform-sdk-aarch64/tags)
(tag 5.0.0.43, pinned by digest in `docker-compose.yml`) with `docker/sdk.sh`, which packs
`qml/`, `python/`, `icons/`, `dbus/` and the desktop file and calls `rpmbuild` inside the
`SailfishOS-5.0.0.43-aarch64` target (`sb2`).

Requirements:

- Docker with compose.
- ~6 GB free for the image.

Why the script does odd things: the image's build user `mersdk` has UID 100000, so it cannot
write to the bind-mounted project, and `su`/`sudo` fail inside the image (PAM session errors).
The script therefore runs as **root with `HOME=/home/mersdk`** (so `sb2` finds mersdk's target
config), builds under `/home/mersdk/rpmbuild` (paths outside it are not visible inside `sb2`),
and `chown`s the RPM to your UID/GID at the end.

### Targets

The image has a **5.0.0.43** aarch64 target; images for 5.1.0.11 and 5.2.0.15 exist too
(`TARGET=` in `docker/sdk.sh`). The package is `noarch`, so the target only matters for the
dependency names (D-001).

## Tests

```sh
docker compose run --rm test      # pytest: logic, API, token/Qt 5.6/translation rules (Python 3.8)
docker compose run --rm qmltest   # QML tests for the preview stand-ins (gestures)
docker compose run --rm lint      # qmllint: every app QML and JS file parses
docker compose run --rm smoke     # headless run over every page → preview/shots/*.png
```

The smoke run fills sample data, opens every page, checks the double-tap guard, a reminder
and a notification tap, and logs any QML warning. A clean run prints only `SMOKE …` lines.
`preview/check-smoke.sh` checks a saved log (`docker compose run --rm smoke > smoke.log 2>&1`)
and fails on anything else, or when the run did not finish.

Texts are id-based (`qsTrId` + `//%`, D-031). `docker compose run --rm i18n` runs `lupdate`
over `qml/` into `translations/*.ts`; the test suite fails while the committed catalogue is
out of date. The preview and the RPM compile it with `lrelease -idbased` (without
`-nounfinished`, so untranslated entries keep their English text).

## GitHub Actions and releases

`.github/workflows/ci.yml` (D-027) runs `test`, `qmltest`, `lint`, `smoke` + `check-smoke.sh` on every
push to `main` and every pull request; the screenshots and the smoke log are kept as the run's
`screenshots` artifact. Its `rpm` job builds both packages as a test build of the commit
(`Release: 0.ci<run>.g<commit>`, D-041) and keeps them with a `SHA256SUMS` file as the artifact
`harbour-timerecord-<version>-<release>`. On the runner the SDK needs `privileged`, which
`docker/compose.ci.yml` adds:

```sh
docker compose -f docker-compose.yml -f docker/compose.ci.yml run --rm -e RELEASE=0.ci1.gabc1234 build
```

A release is built and published on GitHub (D-042); `release.sh` only checks and tags:

```sh
./release.sh          # main clean and pushed, tag v<spec version> new, release notes in
                      # docs/releases/<version>.md, CI passed on this commit; asks, pushes
                      # the tag, then follows the release run (gh)
./release.sh --notes  # prints the release notes and stops
```

The tag starts `.github/workflows/release.yml`: it checks the tag, that its commit is on
`main` and passed CI, and the notes; builds both RPMs with Release 1; writes `SHA256SUMS`;
attests the RPMs; and publishes the release. A failed run can be repeated for the tag from the
Actions page (*Release*, *Run workflow*, tag `vX.Y.Z`). Checking a downloaded file:

```sh
sha256sum -c SHA256SUMS
gh attestation verify harbour-timerecord-<version>-1.noarch.rpm -R NearlyYearly/harbour-timerecording
```

## Testing on the phone

### Test builds

A build to try before a release keeps the spec's Version and gets `Release: 0.testN`,
e.g. `harbour-timerecord-0.9.1-0.test5.noarch.rpm`. It sorts below the release `0.9.1-1`,
which installs over it, and above the previous version. The About page shows `0.9.1-0.test5`;
a release shows `0.9.1` (D-035). `build` makes both packages: the app (`noarch`) and the
background add-on (`aarch64`, D-037). The release comes from the environment, so the specs
stay as they are:

```sh
docker compose run --rm -e RELEASE=0.test2 build
```

### The background add-on (D-037)

It requires the app of exactly its own version: install and update both files in one
`pkcon install-local` (the add-on alone only when the app of that version is already there).
An update of either alone is refused while the other is installed. Its `%post` starts the stand-in; it also starts with every session. It runs under
its own hidden desktop file, `harbour-timerecord-background.desktop`. What sailjail would run
(prints only):

```sh
ssh defaultuser@192.168.2.15 'sailjail -D -v -p harbour-timerecord-background.desktop -- /usr/libexec/harbour-timerecord/harbour-timerecord-background'
```

To watch it:

```sh
ssh defaultuser@192.168.2.15 'systemctl --user status harbour-timerecord-background'
ssh defaultuser@192.168.2.15 'devel-su journalctl -f | grep -i -E "timerecord|sailjail"'   # defaultuser cannot read the journal
```

### One-time: prepare the phone

Without developer mode: **Settings > Untrusted software** → allow. Enough to install the RPM
from the File Browser.

For SSH, in **Settings > Developer tools**:

1. Turn on **Developer mode**.
2. Turn on **Remote connection**.
3. **Set password for SSH and root access** — also the `devel-su` password.

### Connect

- **USB:** choose **Developer mode** in the USB dialog; the phone is at **192.168.2.15**.
- **WLAN:** the IP is shown in Settings > Developer tools.

The user is `defaultuser` on Sailfish OS 5.x.

### Copy, install

```sh
./deploy.sh                  # copies RPMS/<this version>.rpm (and the add-on, if the phone
                             # has it) and installs them over USB
./deploy.sh 192.168.1.40     # another IP (WLAN); user@host works too
./deploy.sh --build [ip]     # build the RPM first
```

It asks for the SSH password once and then the `devel-su` password. By hand:

```sh
scp RPMS/harbour-timerecord-<version>-1.noarch.rpm defaultuser@192.168.2.15:
ssh defaultuser@192.168.2.15 devel-su pkcon install-local -y harbour-timerecord-<version>-1.noarch.rpm
```

`pkcon` pulls the dependencies (PyOtherSide, `python3-sqlite`, Nemo notifications, keepalive,
D-Bus plugins) from the Jolla repositories. Installing a newer RPM keeps the data.

### Logs

```sh
ssh defaultuser@192.168.2.15 "devel-su journalctl -f _COMM=sailfish-qml"
```

Python errors show up there as `python: …` warnings from `Backend.qml`.

### Data on the phone

- Database: `~/.local/share/org.timerecord/harbour-timerecord/timerecord.sqlite`
- Backups: `~/Documents/timerecord-*.json`

## Option 2 — full Sailfish SDK (emulator)

Only needed for the emulator (VirtualBox) or `sfdk deploy`; not used so far. See
[docs.sailfishos.org/Tools/Sailfish_SDK](https://docs.sailfishos.org/Tools/Sailfish_SDK/).

## Test the sandbox

Launched from a terminal, the sandbox is off. On the phone, test the real profile:

```sh
sailjail -p harbour-timerecord.desktop -- /usr/bin/sailfish-qml harbour-timerecord
```
