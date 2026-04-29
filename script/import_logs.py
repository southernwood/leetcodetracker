"""
Import data.csv into problem_logs table.

Usage:
    python import_logs.py                       # dry run — prints parsed rows
    python import_logs.py --insert              # write to DB
    python import_logs.py --insert --user bob   # override user_id (default: weiqing)
"""

import argparse
import csv
import re
from datetime import datetime
from pathlib import Path

import psycopg2

# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------

DB_CONFIG = {
    "host": "localhost",
    "database": "leetcode",
    "user": "admin",
    "password": "admin123",
    "port": 5433,
}

CSV_PATH = Path(__file__).parent / "data.csv"
DEFAULT_USER_ID = "weiqing"

# ---------------------------------------------------------------------------
# Mapping tables
# ---------------------------------------------------------------------------

SOURCE_MAP = {
    "daily challenge": "Daily Challenge",
    "review":          "Review",
    "random pick":     "Random",
    "random":          "Random",
    "study plan":      "Study Plan",
}

OUTCOME_MAP = {
    "good":   "Good",
    "fair":   "Fair",
    "failed": "Failed",
}

# ---------------------------------------------------------------------------
# Field parsers
# ---------------------------------------------------------------------------

def parse_date(raw: str) -> datetime:
    """
    m.d.yyyy  → 2.9.2023
    yyyy-m-d  → 2026-4-23
    """
    raw = raw.strip()
    if "." in raw:
        m, d, y = raw.split(".")
    elif "-" in raw:
        y, m, d = raw.split("-")
    else:
        raise ValueError(f"Unknown date format: {raw!r}")
    return datetime(int(y), int(m), int(d))


def parse_problem(raw: str) -> tuple[str, str]:
    """
    '2477. Minimum Fuel Cost to Report to the Capital'
    → ('2477', 'Minimum Fuel Cost to Report to the Capital')
    """
    match = re.match(r"^(\d+)\.\s+(.+)$", raw.strip())
    if match:
        return match.group(1), match.group(2).strip()
    return "", raw.strip()


def parse_source(raw: str) -> str | None:
    return SOURCE_MAP.get(raw.strip().lower())


def parse_tags(raw: str) -> list[str]:
    """
    Split on '/' and ',' — csv module already handles quoted commas.
    'Greedy/DP'  → ['Greedy', 'DP']
    'dp,math'    → ['dp', 'math']   (after csv unquotes "dp,math")
    'BFS'        → ['BFS']
    """
    parts = re.split(r"[/,]", raw)
    return [t.strip() for t in parts if t.strip()]


def parse_outcome(raw: str) -> str:
    return OUTCOME_MAP.get(raw.strip().lower(), "Good")


# ---------------------------------------------------------------------------
# Row parser
# ---------------------------------------------------------------------------

def parse_row(row: list[str], user_id: str, line_num: int) -> dict | None:
    if not any(f.strip() for f in row):
        return None  # blank line

    # Pad to at least 6 columns
    row = row + [""] * max(0, 6 - len(row))

    try:
        logged_at          = parse_date(row[0])
        problem_id, _title = parse_problem(row[1])
        source             = parse_source(row[2])
        tags               = parse_tags(row[3])
        outcome            = parse_outcome(row[4])
        comment            = row[5].strip() or None
    except Exception as e:
        print(f"  [SKIP] Line {line_num}: {e} | row={row[:6]}")
        return None

    if not problem_id:
        print(f"  [SKIP] Line {line_num}: could not extract problem_id from {row[1]!r}")
        return None

    return {
        "problem_id": problem_id,
        "user_id":    user_id,
        "outcome":    outcome,
        "source":     source,
        "comment":    comment,
        "tags":       tags,
        "logged_at":  logged_at,
    }


# ---------------------------------------------------------------------------
# Load
# ---------------------------------------------------------------------------

def load_rows(user_id: str) -> list[dict]:
    rows = []
    with open(CSV_PATH, newline="", encoding="utf-8") as f:
        for i, raw in enumerate(csv.reader(f), start=1):
            parsed = parse_row(raw, user_id, i)
            if parsed:
                rows.append(parsed)
    return rows


# ---------------------------------------------------------------------------
# Dry run
# ---------------------------------------------------------------------------

def dry_run(rows: list[dict]) -> None:
    print(f"\n{'─' * 70}")
    print(f"DRY RUN — {len(rows)} rows would be inserted")
    print(f"{'─' * 70}")
    for r in rows[:15]:
        print(
            f"  {r['logged_at'].date()}  #{r['problem_id']:<5}  "
            f"{r['outcome']:<6}  src={str(r['source'] or '—'):<18}  "
            f"tags={r['tags']}"
        )
        if r["comment"]:
            print(f"    comment: {r['comment']}")
    if len(rows) > 15:
        print(f"  ... and {len(rows) - 15} more rows")
    print(f"{'─' * 70}")


# ---------------------------------------------------------------------------
# Insert
# ---------------------------------------------------------------------------

def insert_rows(rows: list[dict]) -> None:
    conn = psycopg2.connect(**DB_CONFIG)
    cur  = conn.cursor()

    inserted = 0
    failed   = 0

    for r in rows:
        try:
            cur.execute(
                """
                INSERT INTO problem_logs
                    (problem_id, user_id, outcome, source, comment, tags, logged_at)
                VALUES (%s, %s, %s, %s, %s, %s, %s)
                """,
                (
                    r["problem_id"],
                    r["user_id"],
                    r["outcome"],
                    r["source"],
                    r["comment"],
                    r["tags"],
                    r["logged_at"],
                ),
            )
            inserted += 1
        except Exception as e:
            conn.rollback()
            print(f"  [ERROR] #{r['problem_id']} {r['logged_at'].date()} — {e}")
            failed += 1
            continue

    conn.commit()
    cur.close()
    conn.close()
    print(f"\nDone — inserted {inserted}, failed {failed}")


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--insert", action="store_true", help="Write to DB (default is dry run)")
    parser.add_argument("--user", default=DEFAULT_USER_ID, help=f"user_id for all rows (default: {DEFAULT_USER_ID})")
    args = parser.parse_args()

    print(f"Reading {CSV_PATH} ...")
    rows = load_rows(args.user)
    print(f"Parsed {len(rows)} valid rows out of 1591")

    if args.insert:
        insert_rows(rows)
    else:
        dry_run(rows)
        print("\nRun with --insert to write to the DB.")
