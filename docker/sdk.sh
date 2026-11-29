#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build the RPM inside the Sailfish platform SDK image. Runs as root (with the mersdk
# sb2 configuration) so the result can be handed back to the host user.
set -euo pipefail
NAME=harbour-timerecord
TARGET=${TARGET:-SailfishOS-5.0.0.43-aarch64}
export HOME=/home/mersdk

VERSION=$(sed -n 's/^Version: *//p' /src/rpm/$NAME.spec)
TOP=/home/mersdk/rpmbuild
mkdir -p $TOP/SOURCES $TOP/SPECS /src/RPMS

# RELEASE=0.test2 (or CI's 0.ci<run>.g<commit>) builds a test build of both packages without
# touching the specs: it sorts below the release -1 and the About page shows it (D-035, D-041).
RELEASE=${RELEASE:-}
if [ -n "$RELEASE" ] && ! [[ $RELEASE =~ ^0\.[A-Za-z0-9.]+$ ]]; then
    echo "sdk.sh: RELEASE must start with 0. and hold only letters, digits and dots: $RELEASE" >&2
    exit 2
fi
spec() {
    cp /src/rpm/$1.spec $TOP/SPECS/
    if [ -n "$RELEASE" ]; then
        sed -i "s/^Release:.*/Release:    $RELEASE/" $TOP/SPECS/$1.spec
    fi
}

spec $NAME
tar -C /src --exclude-vcs --exclude='__pycache__' --transform "s,^,$NAME-$VERSION/," \
    -cjf $TOP/SOURCES/$NAME-$VERSION.tar.bz2 qml python translations icons dbus $NAME.desktop LICENSE
sb2 -t "$TARGET" rpmbuild --define "_topdir $TOP" -bb $TOP/SPECS/$NAME.spec
cp $TOP/RPMS/noarch/*.rpm /src/RPMS/

# The optional background add-on (aarch64, D-037): its program, unit and the licence.
ADDON=$NAME-background
spec $ADDON
tar -C /src --transform "s,^background,$ADDON-$VERSION,;s,^LICENSE,$ADDON-$VERSION/LICENSE," \
    -cjf $TOP/SOURCES/$ADDON-$VERSION.tar.bz2 background LICENSE
sb2 -t "$TARGET" rpmbuild --define "_topdir $TOP" -bb $TOP/SPECS/$ADDON.spec
cp $TOP/RPMS/aarch64/$ADDON-$VERSION-*.rpm /src/RPMS/
chown -R "${HOST_UID:-1000}:${HOST_GID:-1000}" /src/RPMS
ls -l /src/RPMS
