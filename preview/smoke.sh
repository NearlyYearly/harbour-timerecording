#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Headless run of the preview that screenshots every page (see shim Smoke.qml).
set -e
rm -rf /tmp/app /tmp/smokehome && mkdir -p /tmp/app /tmp/smokehome/Documents /shots
cp -r /src/qml /src/python /tmp/app/
find /tmp/app/qml -name '*.qml' -exec sed -i '/EnterKey\./d' {} +
# qsTrId shows its id without a catalogue; the default one carries the English text.
# SMOKE_LANG=de takes that language's catalogue instead, to look at its texts on every page:
# docker compose run --rm -e SMOKE_LANG=de -e LANG=de_DE.UTF-8 -v "$PWD/preview/shots/de:/shots" smoke
/usr/lib/qt5/bin/lrelease -idbased -silent /src/translations/harbour-timerecord${SMOKE_LANG:+-$SMOKE_LANG}.ts -qm /tmp/app/harbour-timerecord.qm
# A made-up Time Recording (Android) backup for the import pages.
python3 -c "import sys; sys.path.insert(0, '/src/tests'); from android_fixture import make_backup; make_backup('/tmp/smokehome/Documents/timerec', gz=True)"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
# The add-on's background stand-in on its own data (D-037).
mkdir -p /tmp/bghome
HOME=/tmp/bghome qmlscene -translation /tmp/app/harbour-timerecord.qm -I /src/preview/shim /src/preview/background-check.qml
export HOME=/tmp/smokehome
exec qmlscene -translation /tmp/app/harbour-timerecord.qm -I /src/preview/shim /tmp/app/qml/harbour-timerecord.qml --smoke
