# SPDX-License-Identifier: GPL-3.0-or-later
"""The version on the About page is the one the RPM is built with (D-035)."""
import os
import re

from timerecord import api, version

SPEC = os.path.join(os.path.dirname(__file__), "..", "rpm", "harbour-timerecord.spec")


def spec_version():
    with open(SPEC, encoding="utf-8") as f:
        return re.search(r"^Version:\s*(\S+)\s*$", f.read(), re.M).group(1)


def test_version_matches_the_spec():
    assert version.VERSION == spec_version()


def test_about_reports_the_version(monkeypatch):
    assert version.RELEASE == ""   # the RPM build fills it in
    assert api.about() == {"version": version.VERSION}
    for release, shown in [("1", version.VERSION), ("0.test5", version.VERSION + "-0.test5")]:
        monkeypatch.setattr(version, "RELEASE", release)
        assert api.about() == {"version": shown}


def test_the_rpm_build_writes_the_release():
    with open(SPEC, encoding="utf-8") as f:
        spec = f.read()
    assert "sed -i 's/^RELEASE = \"\"$/RELEASE = \"%{release}\"/'" in spec
