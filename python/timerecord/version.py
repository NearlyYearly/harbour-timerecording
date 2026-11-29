# SPDX-License-Identifier: GPL-3.0-or-later
"""The app's version, shown on the About page (D-035).

VERSION is always the Version of rpm/harbour-timerecord.spec; tests/test_version.py checks
it. Bump the spec, this file and the README together. RELEASE stays empty here: the RPM build
writes the package's Release into the installed copy, so a test build (Release 0.testN) can
be told apart on the phone.
"""
VERSION = "0.10.0"
RELEASE = ""


def label():
    """What the About page shows: the version, plus the release unless it is a normal one."""
    return VERSION if RELEASE in ("", "1") else "%s-%s" % (VERSION, RELEASE)
