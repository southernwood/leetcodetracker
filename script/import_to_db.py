import json
import psycopg2

# ======================
# DB CONNECT
# ======================
conn = psycopg2.connect(
    host="localhost", database="leetcode", user="admin", password="admin123", port=5433
)

cur = conn.cursor()


# ======================
# LOAD JSON
# ======================
with open("leetcode_raw.json", "r") as f:
    data = json.load(f)


# ======================
# INSERT LOOP
# ======================
def insert_problem(p):
    cur.execute(
        """
        INSERT INTO leetcode_problems_raw (
            id,
            frontend_id,
            slug,
            title,
            difficulty,
            ac_rate,
            paid_only,
            topic_tags,
            raw
        )
        VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
        ON CONFLICT (id) DO UPDATE SET
            frontend_id = EXCLUDED.frontend_id,
            slug = EXCLUDED.slug,
            title = EXCLUDED.title,
            difficulty = EXCLUDED.difficulty,
            ac_rate = EXCLUDED.ac_rate,
            paid_only = EXCLUDED.paid_only,
            topic_tags = EXCLUDED.topic_tags,
            raw = EXCLUDED.raw,
            updated_at = NOW();
    """,
        (
            p["id"],
            p["questionFrontendId"],
            p["titleSlug"],
            p["title"],
            p.get("difficulty"),
            p.get("acRate"),
            p.get("paidOnly"),
            json.dumps(p.get("topicTags", [])),
            json.dumps(p),
        ),
    )


# ======================
# RUN
# ======================
for p in data:
    insert_problem(p)

conn.commit()
cur.close()
conn.close()

print(f"Inserted {len(data)} problems successfully.")
