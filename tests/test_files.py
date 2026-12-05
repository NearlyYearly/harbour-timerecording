# SPDX-License-Identifier: GPL-3.0-or-later
"""The app's folder below Documents (D-044)."""
import os

from timerecord import api, files

OWN = ["timerecord-backup-20261201-120000.json", "timerecord-auto-20261204-080000.json",
       "timerecord-before-restore-20261205-150000.json", "timerecord-before-import-20261010-090000.json",
       "timerecord-2026-11.csv", "timerecord-2026-09-2026-11.csv", "timerecord-2026-W48.csv",
       "timerecord-backup-20261017-085259-daytypes.json"]  # renamed by hand: the list showed it
OTHERS = ["notes.txt", "timerec.db.gz", "timerecord-notes.json", "timerecord-backup.json.tmp",
          "timerecord-2026-11.csv.tmp", "invoice-2026-11.csv", "timerecord-old-2026-11.csv"]


def make(directory, names):
    os.makedirs(str(directory), exist_ok=True)
    for name in names:
        (directory / name).write_text(name)


def test_tidy_moves_only_the_apps_own_files(tmp_path):
    docs = tmp_path / "Documents"
    make(docs, OWN + OTHERS)
    os.utime(str(docs / OWN[0]), (1700000000, 1700000000))
    assert files.tidy(str(docs)) == sorted(OWN)
    assert sorted(os.listdir(str(docs / "timerecord"))) == sorted(OWN)
    assert sorted(n for n in os.listdir(str(docs)) if n != "timerecord") == sorted(OTHERS)
    # The time stays, so the backup list keeps its order.
    assert os.path.getmtime(str(docs / "timerecord" / OWN[0])) == 1700000000
    assert files.tidy(str(docs)) == []  # nothing left to move


def test_tidy_never_overwrites(tmp_path):
    docs = tmp_path / "Documents"
    make(docs, ["timerecord-2026-11.csv"])
    make(docs / "timerecord", ["timerecord-2026-11.csv"])
    (docs / "timerecord" / "timerecord-2026-11.csv").write_text("newer")
    assert files.tidy(str(docs)) == []
    assert (docs / "timerecord" / "timerecord-2026-11.csv").read_text() == "newer"
    assert (docs / "timerecord-2026-11.csv").exists()


def test_tidy_without_documents(tmp_path):
    assert files.tidy(str(tmp_path / "missing")) == []
    assert not (tmp_path / "missing").exists()


def test_the_app_writes_into_the_folder_and_finds_android_backups_in_both(tmp_path, clock):
    docs = tmp_path / "Documents"
    make(docs, ["timerecord-backup-20261201-120000.json", "timerec.db.gz"])
    make(docs / "timerecord", ["timerec-2.db.gz"])
    api.init(str(tmp_path / "data"), str(docs))  # the app: tidies, then the automatic backup
    folder = docs / "timerecord"
    assert (folder / "timerecord-backup-20261201-120000.json").exists()
    assert not (docs / "timerecord-backup-20261201-120000.json").exists()
    assert len(list(folder.glob("timerecord-auto-*.json"))) == 1
    assert os.path.dirname(api.export_backup()) == str(folder)
    assert {b["name"] for b in api.list_backups()} >= {"timerecord-backup-20261201-120000.json"}
    assert {b["name"] for b in api.android_backups()} == {"timerec.db.gz", "timerec-2.db.gz"}


def test_the_background_stand_in_moves_nothing(tmp_path):
    docs = tmp_path / "Documents"
    make(docs, ["timerecord-2026-11.csv"])
    api.init(str(tmp_path / "data"), str(docs), False)  # no Documents in its sandbox
    assert (docs / "timerecord-2026-11.csv").exists() and not (docs / "timerecord").exists()
