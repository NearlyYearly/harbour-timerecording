# SPDX-License-Identifier: GPL-3.0-or-later
"""The app's own folder below Documents (D-044): backups and CSV exports go there, so they do
not mix with other files in Documents."""
import os
import re

FOLDER = "timerecord"

# Names the app writes: backups (manual, automatic, before a restore or an import), with any
# tail the backup list accepted (a backup renamed by hand, "…-daytypes.json"), and CSV exports
# (a month, several months, a week). Nothing else is ever moved.
OWN_FILE = re.compile(
    r"^timerecord-(?:"
    r"(?:backup|auto|before-restore|before-import)-[^/]*\.json"
    r"|\d{4}-(?:\d{2}(?:-\d{4}-\d{2})?|W\d{2})\.csv"
    r")$")


def folder(documents):
    return os.path.join(documents, FOLDER)


def tidy(documents):
    """Move the app's own files that earlier versions left directly in Documents into its
    folder. A name that already exists there stays where it is; nothing is overwritten.
    Returns the names moved."""
    try:
        names = sorted(os.listdir(documents))
    except OSError:
        return []
    target = folder(documents)
    moved = []
    for name in names:
        src = os.path.join(documents, name)
        dst = os.path.join(target, name)
        if not OWN_FILE.match(name) or not os.path.isfile(src) or os.path.lexists(dst):
            continue
        try:
            os.makedirs(target, exist_ok=True)
            os.rename(src, dst)  # same file system; keeps the time, so the lists keep their order
        except OSError:
            continue
        moved.append(name)
    return moved
