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
cp /src/rpm/$NAME.spec $TOP/SPECS/
tar -C /src --exclude-vcs --exclude='__pycache__' --transform "s,^,$NAME-$VERSION/," \
    -cjf $TOP/SOURCES/$NAME-$VERSION.tar.bz2 qml python translations icons dbus $NAME.desktop LICENSE
sb2 -t "$TARGET" rpmbuild --define "_topdir $TOP" -bb $TOP/SPECS/$NAME.spec
cp $TOP/RPMS/noarch/*.rpm /src/RPMS/

# The optional background add-on (aarch64, D-037): its program, unit and the licence.
ADDON=$NAME-background
cp /src/rpm/$ADDON.spec $TOP/SPECS/
tar -C /src --transform "s,^background,$ADDON-$VERSION,;s,^LICENSE,$ADDON-$VERSION/LICENSE," \
    -cjf $TOP/SOURCES/$ADDON-$VERSION.tar.bz2 background LICENSE
sb2 -t "$TARGET" rpmbuild --define "_topdir $TOP" -bb $TOP/SPECS/$ADDON.spec
cp $TOP/RPMS/aarch64/$ADDON-$VERSION-*.rpm /src/RPMS/
chown -R "${HOST_UID:-1000}:${HOST_GID:-1000}" /src/RPMS
ls -l /src/RPMS
