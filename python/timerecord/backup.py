# SPDX-License-Identifier: GPL-3.0-or-later
"""Full JSON backup and restore."""
import datetime as dt
import glob
import json
import os

from . import calc, db, settings

FORMAT = "harbour-timerecord-backup"
PREFIX = "timerecord-backup-"
AUTO_PREFIX = "timerecord-auto-"


def dump(conn):
    tables = {}
    for table in db.TABLES:
        tables[table] = [dict(r) for r in conn.execute("SELECT * FROM %s" % table)]
    return {"format": FORMAT, "schema_version": db.SCHEMA_VERSION, "tables": tables}


def export(conn, directory, now, prefix=PREFIX):
    os.makedirs(directory, exist_ok=True)
    data = dump(conn)
    data["exported_at"] = now.isoformat(timespec="seconds")
    path = os.path.join(directory, prefix + now.strftime("%Y%m%d-%H%M%S") + ".json")
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    os.replace(tmp, path)
    return path


def load(path):
    with open(path, encoding="utf-8") as f:
        try:
            data = json.load(f)
        except ValueError:
            raise ValueError("not a Time Recording backup")
    if not isinstance(data, dict) or data.get("format") != FORMAT:
        raise ValueError("not a Time Recording backup")
    if data.get("schema_version", 0) > db.SCHEMA_VERSION:
        raise ValueError("backup was made by a newer app version")
    return data


def restore(conn, path, now=None):
    """Replace all data with the backup content. Clears the undo history.

    The restored data is read the way the app reads it before it is committed (D-036); a
    backup that cannot be read is refused as damaged and the data from before stays.
    """
    data = load(path)
    conn.commit()
    try:
        conn.execute("PRAGMA foreign_keys = OFF")
        for table in reversed(db.TABLES):
            conn.execute("DELETE FROM %s" % table)
        conn.execute("DELETE FROM undo_log")
        for table in db.TABLES:
            # Column names come from the file: only the table's own go into the statement.
            columns = {r[1] for r in conn.execute("PRAGMA table_info(%s)" % table)}
            for row in data["tables"].get(table, []):
                if table == "settings":
                    _restore_setting(conn, row)
                    continue
                names = [n for n in row if n in columns]
                conn.execute("INSERT INTO %s (%s) VALUES (%s)" % (
                    table, ", ".join(names), ", ".join("?" * len(names))), [row[n] for n in names])
        # Backups before schema v4 keep vacation in settings.
        db.holiday_settings_to_years(conn)
        _check(conn, now or dt.datetime.now())
        conn.commit()
    except Exception as e:
        conn.rollback()
        raise ValueError("the backup is damaged") from e
    finally:
        conn.execute("PRAGMA foreign_keys = ON")
    return sum(len(v) for v in data["tables"].values())


def _check(conn, now):
    """Read the restored data as the app does: every day from the first recorded line to
    today, the flexitime balance, vacation and templates. Raises if any of it fails."""
    values = settings.get_all(conn)
    today = now.date().isoformat()
    first, last = conn.execute(
        "SELECT MIN(substr(check_in, 1, 10)), MAX(substr(check_in, 1, 10)) FROM stamps").fetchone()
    calc.days(conn, min(first or today, today), max(last or today, today), now, values)
    calc.balance(conn, today, now, values)
    calc.vacation_years(conn, now, values)
    for (lines,) in conn.execute("SELECT lines FROM templates"):
        json.loads(lines)


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _restore_setting(conn, row):
    """One setting from a backup, checked by settings.set like a change in the UI.

    A setting this version does not know, or a value it would not accept, keeps its default,
    so a damaged or edited backup cannot plant values that break later reads and writes.
    Export settings from before schema v5 get their v5 names (D-034); the vacation settings
    from before schema v4 go in as they are when well-formed, for holiday_settings_to_years.
    """
    key = db.csv_export_key(row["key"])
    try:
        value = json.loads(row["value"])
    except (TypeError, ValueError):
        return
    if key in ("holiday.entitlement", "holiday.carryover"):
        if _number(value) if key == "holiday.entitlement" else (
                isinstance(value, dict) and all(str(k).isdigit() and _number(v) for k, v in value.items())):
            conn.execute("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", (key, json.dumps(value)))
        return
    try:
        settings.set(conn, key, value)
    except (KeyError, TypeError, ValueError):
        pass


def list_backups(directory):
    paths = glob.glob(os.path.join(directory, PREFIX + "*.json"))
    paths += glob.glob(os.path.join(directory, AUTO_PREFIX + "*.json"))
    return sorted(paths, key=os.path.getmtime, reverse=True)


def auto_backup(conn, directory, now):
    """Write an automatic backup if the last one is older than backup.auto_days; prune old ones."""
    days = settings.get(conn, "backup.auto_days")
    if days <= 0:
        return None
    existing = sorted(glob.glob(os.path.join(directory, AUTO_PREFIX + "*.json")))
    if existing:
        last = dt.datetime.fromtimestamp(os.path.getmtime(existing[-1]))
        if now - last < dt.timedelta(days=days):
            return None
    path = export(conn, directory, now, AUTO_PREFIX)
    keep = max(1, settings.get(conn, "backup.keep"))
    for old in sorted(glob.glob(os.path.join(directory, AUTO_PREFIX + "*.json")))[:-keep]:
        os.remove(old)
    return path
