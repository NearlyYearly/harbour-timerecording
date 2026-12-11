#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Release the spec's version (D-042): check that it is ready, then tag it and push the tag.
# GitHub Actions (.github/workflows/release.yml) builds the app's RPM and the optional
# background add-on's (D-037), attests them and publishes them with SHA256SUMS as the GitHub
# Release; this script follows that run to its end. Needs a clean main that is pushed and
# passed CI, a logged-in `gh`, and docs/releases/<version>.md with who tested on what and the
# known quirks (docs/PUBLISH.md). A normal release, not a pre-release (D-033).
#
#   ./release.sh            asks before tagging
#   ./release.sh --notes    prints the release notes and stops (the release workflow uses it)
set -eu

cd "$(dirname "$0")"
NAME=harbour-timerecord

version=$(sed -n 's/^Version:[[:space:]]*//p' rpm/$NAME.spec)
release=$(sed -n 's/^Release:[[:space:]]*//p' rpm/$NAME.spec)
tag=v$version
rpm=RPMS/$NAME-$version-$release.noarch.rpm
addon=RPMS/$NAME-background-$version-$release.aarch64.rpm
notes=docs/releases/$version.md
target=$(sed -n 's/^TARGET=${TARGET:-\(.*\)}$/\1/p' docker/sdk.sh)
repo=$(sed -n 's|^URL:[[:space:]]*https://github.com/||p' rpm/$NAME-background.spec)

fail() { echo "release: $*" >&2; exit 1; }

# The packages table and how to check them, then the notes' "## Changes" section, then the
# statement from the README. GitHub's generated list of changes follows. The Tested: line and
# the known quirks stay in the file as the record; they are not published (D-042 update).
release_notes() {
    echo "## Packages"
    echo
    echo "| File | For |"
    echo "|---|---|"
    echo "| \`$(basename "$rpm")\` | The app. Sailfish OS 5.x phones, any CPU (noarch: QML and Python); built against the $target SDK target |"
    echo "| \`$(basename "$addon")\` | Optional: reminders with the app closed and after a restart. 64-bit ARM (aarch64) phones; needs the app of the same version |"
    echo
    echo "Built by GitHub Actions from this tag. Check a file with \`sha256sum -c SHA256SUMS\` or \`gh attestation verify <file> -R $repo\`."
    echo
    sed -n '/^## Changes/,$p' "$notes"
    echo
    echo "An LLM-assisted app: an LLM wrote the code and no human has reviewed it (see the README)."
}

[ -f "$notes" ] || fail "$notes is missing: who tested on what, and the known quirks (docs/PUBLISH.md)"
grep -q '^Tested: ' "$notes" || fail "$notes needs a line starting with 'Tested: '"
grep -q '^## Known quirks' "$notes" || fail "$notes needs a '## Known quirks' section"
grep -q '^## Changes' "$notes" || fail "$notes needs a '## Changes' section, the published part (last)"
if [ "${1:-}" = --notes ]; then
    release_notes
    exit 0
fi

# The tag must point at a commit that is on GitHub, with nothing left out.
[ "$(git rev-parse --abbrev-ref HEAD)" = main ] || fail "not on main"
[ -z "$(git status --porcelain)" ] || fail "uncommitted changes"
git fetch --quiet origin main --tags
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "main differs from origin/main: push (or pull) first"
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null || git ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null; then
    fail "$tag already exists: bump Version in rpm/$NAME.spec and README.md"
fi
grep -q "$NAME-$version-$release.noarch.rpm" README.md || fail "README.md does not mention $version"
grep -q "$NAME-background-$version-$release.aarch64.rpm" README.md || fail "README.md does not mention the add-on's $version"
gh auth status >/dev/null 2>&1 || fail "gh is not logged in (gh auth login)"

# The tests ran on GitHub for exactly this commit (ci.yml: the same services as locally).
sha=$(git rev-parse HEAD)
short=$(git rev-parse --short HEAD)
ci=$(gh run list --workflow ci.yml --commit "$sha" --json status,conclusion \
     --jq 'map(select(.status == "completed")) | map(.conclusion) | join(" ")')
case " $ci " in
    *" success "*) ;;
    "  ") fail "CI has not finished on $short yet: wait for it (gh run list)" ;;
    *) fail "CI did not pass on $short ($ci): see gh run list" ;;
esac

echo "Ready: CI passed on $short."
echo "This creates the tag $tag on $short and pushes it; GitHub then builds both RPMs and"
echo "publishes them as the release $version."
printf "Publish? [y/N] "
read -r answer || answer=""
[ "$answer" = y ] || [ "$answer" = Y ] || fail "cancelled; nothing tagged"

git tag -a "$tag" -m "$version"
git push origin "$tag"

# Follow the release run; it shows up a few seconds after the push.
echo "== release on GitHub"
run=""
for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
    run=$(gh run list --workflow release.yml --commit "$sha" --event push --json databaseId \
          --jq '.[0].databaseId // empty' 2>/dev/null || true)
    [ -n "$run" ] && break
    sleep 5
done
[ -n "$run" ] || fail "no release run showed up for $tag: https://github.com/$repo/actions"
gh run watch "$run" --exit-status --interval 20 \
    || fail "the release run failed: gh run view $run --log-failed; after a fix, run the Release workflow again for $tag (Actions, Run workflow)"
gh release view "$tag" --json url --jq .url
