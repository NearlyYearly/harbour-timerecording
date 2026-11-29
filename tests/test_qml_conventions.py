# SPDX-License-Identifier: GPL-3.0-or-later
"""App conventions from sailfish-rag's design guide that a grep can check (AGENTS.md).

- An Enter key that accepts a dialog is enabled only while the dialog can be accepted
  (`EnterKey.enabled: dialog.canAccept`), so Enter on an empty or invalid field does nothing.
"""
import os
import re

import pytest

QML_DIR = os.path.join(os.path.dirname(__file__), "..", "qml")
ACCEPT = re.compile(r'EnterKey\.onClicked:\s*\w+\.accept\(\)')


def app_files():
    for root, _, files in os.walk(QML_DIR):
        for name in files:
            if name.endswith(".qml"):
                yield os.path.join(root, name)


def ungated_accepts(text):
    """Lines (1-based) of an accepting Enter key without EnterKey.enabled in the same item."""
    lines = text.split("\n")
    found = []
    for i, line in enumerate(lines):
        if ACCEPT.search(line):
            start = i
            while start > 0 and not lines[start].rstrip().endswith("{"):
                start -= 1
            end = i
            while end < len(lines) - 1 and lines[end].strip() != "}":
                end += 1
            if not any("EnterKey.enabled:" in l for l in lines[start:end + 1]):
                found.append(i + 1)
    return found


def test_rule_finds_examples():
    gated = 'TextField {\n    EnterKey.enabled: dialog.canAccept\n    EnterKey.onClicked: dialog.accept()\n}'
    ungated = 'TextField {\n    label: "x"\n    EnterKey.onClicked: dialog.accept()\n}'
    assert ungated_accepts(gated) == []
    assert ungated_accepts(ungated) == [3]


@pytest.mark.parametrize("path", sorted(app_files()), ids=lambda p: os.path.relpath(p, QML_DIR))
def test_accepting_enter_key_is_gated(path):
    with open(path, encoding="utf-8") as f:
        assert ungated_accepts(f.read()) == []
