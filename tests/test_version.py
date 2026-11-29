# SPDX-License-Identifier: GPL-3.0-or-later
"""The version on the About page is the one the RPM is built with (D-035)."""
import datetime
import os
import re

import pytest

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


def test_the_addon_goes_with_the_same_app_version():
    with open(os.path.join(os.path.dirname(SPEC), "harbour-timerecord-background.spec"), encoding="utf-8") as f:
        addon = f.read()
    assert re.search(r"^Version:\s*(\S+)\s*$", addon, re.M).group(1) == spec_version()
    assert re.search(r"^Requires:\s*harbour-timerecord = %\{version\}\s*$", addon, re.M)


def changelog(name):
    """[(date text, version)] of a spec's %changelog, newest first as written."""
    with open(os.path.join(os.path.dirname(SPEC), name), encoding="utf-8") as f:
        text = f.read()
    assert text.count("\n%changelog\n") == 1, name
    body = text.split("\n%changelog\n", 1)[1]
    assert "%" not in body.replace("%%", ""), name   # a lone % would expand as a macro
    heads = [line for line in body.splitlines() if line.startswith("*")]
    entries = [re.match(r"^\* (\w{3} \w{3} \d{2} \d{4}) \S.* - (\d+\.\d+\.\d+)-\d+$", h) for h in heads]
    assert all(entries), heads
    return [(m.group(1), m.group(2)) for m in entries]


@pytest.mark.parametrize("name", ["harbour-timerecord.spec", "harbour-timerecord-background.spec"])
def test_changelog_starts_with_this_version(name):
    entries = changelog(name)
    assert entries[0][1] == spec_version()
    dates = [datetime.datetime.strptime(d, "%a %b %d %Y") for d, _ in entries]
    # rpmbuild refuses a weekday that does not fit the date ("bogus date").
    assert [d.strftime("%a %b %d %Y") for d in dates] == [d for d, _ in entries]
    assert dates == sorted(dates, reverse=True)
    assert len({v for _, v in entries}) == len(entries)


def test_the_rpm_build_writes_the_release():
    with open(SPEC, encoding="utf-8") as f:
        spec = f.read()
    assert "sed -i 's/^RELEASE = \"\"$/RELEASE = \"%{release}\"/'" in spec
