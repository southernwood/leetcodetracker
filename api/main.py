"""
LeetCode Problems API
Run: uvicorn main:app --reload --port 8000
"""

import math
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Any

import os

import psycopg2
import psycopg2.extras
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

load_dotenv()

# ---------------------------------------------------------------------------
# DB config
# ---------------------------------------------------------------------------

DB_URL = os.environ["DATABASE_URL"]

conn: psycopg2.extensions.connection | None = None


def get_conn() -> psycopg2.extensions.connection:
    """Return a live connection, reconnecting if the server dropped it."""
    global conn
    try:
        if conn is None or conn.closed:
            raise psycopg2.OperationalError("no connection")
        # Ping — catches silent server-side kills (e.g. Neon idle timeout)
        cur = conn.cursor()
        cur.execute("SELECT 1")
        cur.close()
        conn.rollback()   # reset any lingering transaction state
    except (psycopg2.OperationalError, psycopg2.InterfaceError):
        try:
            if conn and not conn.closed:
                conn.close()
        except Exception:
            pass
        conn = psycopg2.connect(DB_URL)
    return conn


@asynccontextmanager
async def lifespan(app: FastAPI):
    get_conn()
    print("DB connected")
    yield
    if conn and not conn.closed:
        conn.close()
        print("DB connection closed")


# ---------------------------------------------------------------------------
# App
# ---------------------------------------------------------------------------

app = FastAPI(title="LeetCode Problems API", lifespan=lifespan)


# ---------------------------------------------------------------------------
# Response schema
# ---------------------------------------------------------------------------

class Problem(BaseModel):
    id: int
    frontend_id: str | None
    slug: str
    title: str
    difficulty: str | None
    ac_rate: float | None
    paid_only: bool | None
    topic_tags: Any   # JSONB list of tag objects
    raw: Any          # full raw JSONB payload


class LogRequest(BaseModel):
    problem_id: str                    # LeetCode frontend_id e.g. "42"
    user_id: str
    outcome: str                       # Good | Fair | Failed
    source: str | None = None          # Review | Study Plan | Daily Challenge | Random
    comment: str | None = None
    tags: list[str] = []
    logged_at: datetime | None = None  # omit to use server time; pass for historical data


class LogResponse(BaseModel):
    id: int
    problem_id: str
    user_id: str
    outcome: str
    source: str | None
    comment: str | None
    tags: list[str]
    logged_at: str


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------

@app.get("/problems/{problem_id}", response_model=Problem)
def get_problem(problem_id: int):
    """Get a problem by its internal DB id (INTEGER PRIMARY KEY)."""
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT id, frontend_id, slug, title, difficulty,
               ac_rate, paid_only, topic_tags, raw
        FROM   leetcode_problems_raw
        WHERE  id = %s
        """,
        (problem_id,),
    )
    row = cur.fetchone()
    cur.close()

    if row is None:
        raise HTTPException(status_code=404, detail=f"Problem {problem_id} not found")

    return dict(row)


@app.get("/problems/by-frontend-id/{frontend_id}", response_model=Problem)
def get_problem_by_frontend_id(frontend_id: str):
    """Get a problem by its LeetCode number (e.g. '1', '42')."""
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT id, frontend_id, slug, title, difficulty,
               ac_rate, paid_only, topic_tags, raw
        FROM   leetcode_problems_raw
        WHERE  frontend_id = %s
        """,
        (frontend_id,),
    )
    row = cur.fetchone()
    cur.close()

    if row is None:
        raise HTTPException(status_code=404, detail=f"Problem #{frontend_id} not found")

    return dict(row)


@app.post("/logs", response_model=LogResponse, status_code=201)
def add_log(req: LogRequest):
    """Insert a problem attempt log."""
    VALID_OUTCOMES = {"Good", "Fair", "Failed"}
    VALID_SOURCES  = {"Review", "Study Plan", "Daily Challenge", "Random"}

    if req.outcome not in VALID_OUTCOMES:
        raise HTTPException(status_code=422, detail=f"outcome must be one of {VALID_OUTCOMES}")
    if req.source and req.source not in VALID_SOURCES:
        raise HTTPException(status_code=422, detail=f"source must be one of {VALID_SOURCES}")

    c = get_conn()
    cur = c.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    logged_at = req.logged_at or datetime.utcnow()
    cur.execute(
        """
        INSERT INTO problem_logs (problem_id, user_id, outcome, source, comment, tags, logged_at)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
        RETURNING id, problem_id, user_id, outcome, source, comment, tags,
                  logged_at::text
        """,
        (req.problem_id, req.user_id, req.outcome, req.source, req.comment, req.tags, logged_at),
    )
    row = dict(cur.fetchone())
    c.commit()
    cur.close()
    return row


@app.get("/logs/{user_id}/problems")
def get_user_problems(user_id: str):
    """
    One row per problem the user has attempted, with mastery score.
    Returns the latest log info joined with problem details, most recent first.
    """
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT
            p.frontend_id,
            p.title,
            p.difficulty,
            p.topic_tags,
            MAX(CASE WHEN pl.rn = 1 THEN pl.outcome END) AS last_outcome,
            MAX(CASE WHEN pl.rn = 1 THEN pl.source END)  AS last_source,
            MAX(pl.logged_at)::text                       AS last_attempt,
            COUNT(*)                                      AS attempt_count,
            json_agg(
                json_build_object('outcome', pl.outcome, 'logged_at', pl.logged_at)
                ORDER BY pl.logged_at DESC
            )                                             AS attempts
        FROM (
            SELECT *,
                ROW_NUMBER() OVER (PARTITION BY problem_id ORDER BY logged_at DESC) AS rn
            FROM problem_logs
            WHERE user_id = %s
        ) pl
        JOIN leetcode_problems_raw p ON p.frontend_id = pl.problem_id
        GROUP BY p.frontend_id, p.title, p.difficulty, p.topic_tags
        ORDER BY MAX(pl.logged_at) DESC
        """,
        (user_id,),
    )
    rows = cur.fetchall()
    cur.close()

    results = []
    for row in rows:
        mastery = compute_mastery(row["attempts"])
        results.append({
            "frontend_id":   row["frontend_id"],
            "title":         row["title"],
            "difficulty":    row["difficulty"].title() if row["difficulty"] else None,
            "topic_tags":    row["topic_tags"],
            "last_outcome":  row["last_outcome"],
            "last_source":   row["last_source"],
            "last_attempt":  row["last_attempt"],
            "attempt_count": row["attempt_count"],
            "mastery":       round(mastery, 3),
        })
    return results


@app.get("/logs/{user_id}/problems/{problem_id}")
def get_problem_history(user_id: str, problem_id: str):
    """All attempts for a specific problem by a user, most recent first."""
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT id, problem_id, user_id, outcome, source, comment, tags,
               logged_at::text
        FROM   problem_logs
        WHERE  user_id = %s AND problem_id = %s
        ORDER  BY logged_at DESC
        """,
        (user_id, problem_id),
    )
    rows = cur.fetchall()
    cur.close()
    return [dict(r) for r in rows]


@app.get("/logs/{user_id}", response_model=list[LogResponse])
def get_logs(user_id: str):
    """Get all logs for a user, most recent first."""
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT id, problem_id, user_id, outcome, source, comment, tags,
               logged_at::text
        FROM   problem_logs
        WHERE  user_id = %s
        ORDER  BY logged_at DESC
        """,
        (user_id,),
    )
    rows = cur.fetchall()
    cur.close()
    return [dict(r) for r in rows]


class LogUpdateRequest(BaseModel):
    outcome: str
    source: str | None = None
    comment: str | None = None
    tags: list[str] = []


@app.put("/logs/{log_id}", response_model=LogResponse)
def update_log(log_id: int, req: LogUpdateRequest):
    """Update outcome, source, comment and tags of an existing log."""
    VALID_OUTCOMES = {"Good", "Fair", "Failed"}
    VALID_SOURCES  = {"Review", "Study Plan", "Daily Challenge", "Random"}

    if req.outcome not in VALID_OUTCOMES:
        raise HTTPException(status_code=422, detail=f"outcome must be one of {VALID_OUTCOMES}")
    if req.source and req.source not in VALID_SOURCES:
        raise HTTPException(status_code=422, detail=f"source must be one of {VALID_SOURCES}")

    c = get_conn()
    cur = c.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        UPDATE problem_logs
        SET outcome = %s, source = %s, comment = %s, tags = %s
        WHERE id = %s
        RETURNING id, problem_id, user_id, outcome, source, comment, tags,
                  logged_at::text
        """,
        (req.outcome, req.source, req.comment, req.tags, log_id),
    )
    row = cur.fetchone()
    c.commit()
    cur.close()

    if row is None:
        raise HTTPException(status_code=404, detail=f"Log {log_id} not found")
    return dict(row)


@app.delete("/logs/{log_id}", status_code=204)
def delete_log(log_id: int):
    """Delete a log entry."""
    c = get_conn()
    cur = c.cursor()
    cur.execute("DELETE FROM problem_logs WHERE id = %s", (log_id,))
    if cur.rowcount == 0:
        c.rollback()
        cur.close()
        raise HTTPException(status_code=404, detail=f"Log {log_id} not found")
    c.commit()
    cur.close()


# ---------------------------------------------------------------------------
# Review — mastery + priority calculation
# ---------------------------------------------------------------------------

HALF_LIFE_DAYS        = 30    # mastery decay half-life
OUTCOME_SCORES        = {"Good": 1.0, "Fair": 0.5, "Failed": 0.0}
MASTERY_THRESHOLD     = 0.7

# Priority weights (must sum to 1.0)
W_MASTERY       = 0.50   # low mastery → higher priority
W_RECENCY       = 0.25   # recently first-attempted → higher priority
W_FIRST_FAILED  = 0.25   # first attempt was Failed → boost priority
RECENCY_HALFLIFE = 14    # days — new problems retain recency bonus for ~2 weeks


def parse_ts(value) -> datetime:
    """Accept either a datetime object or an ISO string from json_agg."""
    if isinstance(value, datetime):
        ts = value
    else:
        ts = datetime.fromisoformat(str(value))
    if ts.tzinfo is None:
        ts = ts.replace(tzinfo=timezone.utc)
    return ts


def compute_mastery(attempts: list[dict]) -> float:
    if not attempts:
        return 0.0
    now = datetime.now(timezone.utc)
    weighted_sum = total_weight = 0.0
    for a in attempts:
        ts = parse_ts(a["logged_at"])
        days_ago = (now - ts).total_seconds() / 86400
        weight = math.exp(-days_ago * math.log(2) / HALF_LIFE_DAYS)
        weighted_sum += OUTCOME_SCORES.get(a["outcome"], 0.0) * weight
        total_weight  += weight
    return min(1.0, weighted_sum / total_weight) if total_weight else 0.0


def compute_priority(mastery: float, attempts: list[dict]) -> float:
    """
    Composite priority score (higher = show first in review queue).

    Three factors:
      1. Low mastery           — weight 0.50
      2. Recently first added  — weight 0.25 (decays with 14-day half-life)
      3. First attempt Failed  — weight 0.25 (one-time binary boost)
    """
    if not attempts:
        return 0.0
    now = datetime.now(timezone.utc)

    # Find the earliest (first) attempt
    first = min(attempts, key=lambda a: parse_ts(a["logged_at"]))

    # Factor 1: mastery — lower mastery → higher score
    mastery_score = (1.0 - mastery) * W_MASTERY

    # Factors 2 + 3 only apply when the first attempt was Failed.
    # A problem passed or rated Fair on first try doesn't need the recency boost.
    if first["outcome"] == "Failed":
        days_since_first = (now - parse_ts(first["logged_at"])).total_seconds() / 86400
        recency_score    = math.exp(-days_since_first * math.log(2) / RECENCY_HALFLIFE) * W_RECENCY
        first_failed_score = W_FIRST_FAILED
    else:
        recency_score      = 0.0
        first_failed_score = 0.0

    return mastery_score + recency_score + first_failed_score


@app.get("/review/{user_id}")
def get_review(user_id: str):
    """Return problems with mastery < threshold, sorted by composite priority."""
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT
            pl.problem_id,
            p.title,
            p.difficulty,
            p.topic_tags,
            json_agg(
                json_build_object('outcome', pl.outcome, 'logged_at', pl.logged_at)
                ORDER BY pl.logged_at ASC
            ) AS attempts,
            MAX(pl.logged_at)::text AS last_attempt,
            (SELECT outcome FROM problem_logs pl2
             WHERE pl2.user_id = pl.user_id AND pl2.problem_id = pl.problem_id
             ORDER BY logged_at DESC LIMIT 1) AS last_outcome
        FROM problem_logs pl
        JOIN leetcode_problems_raw p ON p.frontend_id = pl.problem_id
        LEFT JOIN problem_review_config prc
               ON prc.user_id = pl.user_id AND prc.problem_id = pl.problem_id
        WHERE pl.user_id = %s
          AND (prc.skip_forever IS NULL OR prc.skip_forever = FALSE)
          AND (prc.skip_until   IS NULL OR prc.skip_until < NOW())
        GROUP BY pl.user_id, pl.problem_id, p.title, p.difficulty, p.topic_tags
        """,
        (user_id,),
    )
    rows = cur.fetchall()
    cur.close()

    results = []
    for row in rows:
        attempts = row["attempts"]

        # Skip problems where every attempt has been Good — consistently mastered, no need to review
        if all(a["outcome"] == "Good" for a in attempts):
            continue

        mastery = compute_mastery(attempts)
        if mastery < MASTERY_THRESHOLD:
            priority = compute_priority(mastery, attempts)
            results.append({
                "problem_id":   row["problem_id"],
                "title":        row["title"],
                "difficulty":   row["difficulty"].title() if row["difficulty"] else None,
                "topic_tags":   row["topic_tags"],
                "mastery":      round(mastery, 3),
                "last_outcome": row["last_outcome"],
                "last_attempt": row["last_attempt"],
                "_priority":    priority,
            })

    # Highest priority first
    results.sort(key=lambda r: r["_priority"], reverse=True)

    # Strip internal field before returning
    for r in results:
        r.pop("_priority")

    return results[:5]


class SkipRequest(BaseModel):
    duration: str   # "7days" | "1month" | "3months" | "6months" | "forever"


@app.put("/review/{user_id}/{problem_id}/skip", status_code=200)
def skip_problem(user_id: str, problem_id: str, req: SkipRequest):
    """Set skip config for a problem."""
    if req.duration == "7days":
        skip_until, skip_forever = "NOW() + INTERVAL '7 days'", False
    elif req.duration == "1month":
        skip_until, skip_forever = "NOW() + INTERVAL '1 month'", False
    elif req.duration == "3months":
        skip_until, skip_forever = "NOW() + INTERVAL '3 months'", False
    elif req.duration == "6months":
        skip_until, skip_forever = "NOW() + INTERVAL '6 months'", False
    elif req.duration == "forever":
        skip_until, skip_forever = None, True
    else:
        raise HTTPException(status_code=422, detail="duration must be 7days | 1month | 3months | 6months | forever")

    c = get_conn()
    cur = c.cursor()
    if skip_forever:
        cur.execute(
            """
            INSERT INTO problem_review_config (user_id, problem_id, skip_forever, skip_until)
            VALUES (%s, %s, TRUE, NULL)
            ON CONFLICT (user_id, problem_id)
            DO UPDATE SET skip_forever = TRUE, skip_until = NULL
            """,
            (user_id, problem_id),
        )
    else:
        cur.execute(
            f"""
            INSERT INTO problem_review_config (user_id, problem_id, skip_until, skip_forever)
            VALUES (%s, %s, {skip_until}, FALSE)
            ON CONFLICT (user_id, problem_id)
            DO UPDATE SET skip_until = {skip_until}, skip_forever = FALSE
            """,
            (user_id, problem_id),
        )
    c.commit()
    cur.close()
    return {"status": "ok"}


@app.delete("/review/{user_id}/{problem_id}/skip", status_code=204)
def unskip_problem(user_id: str, problem_id: str):
    """Remove skip config — problem returns to review queue."""
    c = get_conn()
    cur = c.cursor()
    cur.execute(
        """
        UPDATE problem_review_config
        SET skip_until = NULL, skip_forever = FALSE
        WHERE user_id = %s AND problem_id = %s
        """,
        (user_id, problem_id),
    )
    c.commit()
    cur.close()


# ---------------------------------------------------------------------------
# Favorites
# ---------------------------------------------------------------------------

@app.get("/favorites/{user_id}")
def get_favorites(user_id: str):
    """All favorited problems for a user with mastery stats, most recently added first."""
    cur = get_conn().cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        """
        SELECT
            p.frontend_id,
            p.title,
            p.difficulty,
            p.topic_tags,
            MAX(CASE WHEN pl.rn = 1 THEN pl.outcome END) AS last_outcome,
            MAX(CASE WHEN pl.rn = 1 THEN pl.source  END) AS last_source,
            MAX(pl.logged_at)::text                       AS last_attempt,
            COUNT(pl.id)                                  AS attempt_count,
            json_agg(
                json_build_object('outcome', pl.outcome, 'logged_at', pl.logged_at)
                ORDER BY pl.logged_at DESC
            ) FILTER (WHERE pl.id IS NOT NULL)            AS attempts
        FROM problem_favorites pf
        JOIN leetcode_problems_raw p ON p.frontend_id = pf.problem_id
        LEFT JOIN (
            SELECT *,
                ROW_NUMBER() OVER (PARTITION BY problem_id ORDER BY logged_at DESC) AS rn
            FROM problem_logs
            WHERE user_id = %s
        ) pl ON pl.problem_id = p.frontend_id
        WHERE pf.user_id = %s
        GROUP BY p.frontend_id, p.title, p.difficulty, p.topic_tags, pf.created_at
        ORDER BY pf.created_at DESC
        """,
        (user_id, user_id),
    )
    rows = cur.fetchall()
    cur.close()

    results = []
    for row in rows:
        attempts = row["attempts"] or []
        mastery = compute_mastery(attempts) if attempts else 0.0
        results.append({
            "frontend_id":   row["frontend_id"],
            "title":         row["title"],
            "difficulty":    row["difficulty"].title() if row["difficulty"] else None,
            "topic_tags":    row["topic_tags"],
            "last_outcome":  row["last_outcome"] or "",
            "last_source":   row["last_source"],
            "last_attempt":  row["last_attempt"] or "",
            "attempt_count": row["attempt_count"],
            "mastery":       round(mastery, 3),
        })
    return results


@app.get("/favorites/{user_id}/{problem_id}")
def get_favorite_status(user_id: str, problem_id: str):
    """Check whether a specific problem is favorited."""
    cur = get_conn().cursor()
    cur.execute(
        "SELECT 1 FROM problem_favorites WHERE user_id = %s AND problem_id = %s",
        (user_id, problem_id),
    )
    exists = cur.fetchone() is not None
    cur.close()
    return {"is_favorite": exists}


@app.put("/favorites/{user_id}/{problem_id}", status_code=200)
def add_favorite(user_id: str, problem_id: str):
    """Add a problem to favorites (idempotent)."""
    c = get_conn()
    cur = c.cursor()
    cur.execute(
        """
        INSERT INTO problem_favorites (user_id, problem_id)
        VALUES (%s, %s)
        ON CONFLICT (user_id, problem_id) DO NOTHING
        """,
        (user_id, problem_id),
    )
    c.commit()
    cur.close()
    return {"status": "ok"}


@app.delete("/favorites/{user_id}/{problem_id}", status_code=204)
def remove_favorite(user_id: str, problem_id: str):
    """Remove a problem from favorites."""
    c = get_conn()
    cur = c.cursor()
    cur.execute(
        "DELETE FROM problem_favorites WHERE user_id = %s AND problem_id = %s",
        (user_id, problem_id),
    )
    c.commit()
    cur.close()


@app.get("/health")
def health():
    """Liveness check."""
    try:
        cur = get_conn().cursor()
        cur.execute("SELECT 1")
        cur.close()
        return {"status": "ok"}
    except Exception as e:
        raise HTTPException(status_code=503, detail=str(e))
