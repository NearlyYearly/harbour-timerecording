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


def test_about_reports_the_version():
    assert api.about() == {"version": version.VERSION}
