import json
import time

import requests

GRAPHQL_URL = "https://leetcode.com/graphql"

QUERY = """
query problemsetQuestionListV2($categorySlug: String, $limit: Int, $skip: Int) {
  problemsetQuestionListV2(
    categorySlug: $categorySlug
    limit: $limit
    skip: $skip
  ) {
    questions {
      questionFrontendId
      titleSlug
      title
    }
  }
}
"""


def fetch(skip, limit=50):
    payload = {
        "query": QUERY,
        "variables": {"categorySlug": "", "skip": skip, "limit": limit},
    }

    res = requests.post(
        GRAPHQL_URL, json=payload, headers={"User-Agent": "Mozilla/5.0"}
    )

    data = res.json()

    if "data" not in data:
        print("ERROR RESPONSE:", data)
        raise Exception("GraphQL failed")

    return data["data"]["problemsetQuestionListV2"]["questions"]


def dump_all():
    skip = 0
    limit = 50
    all_data = []

    while True:
        print(f"Fetching skip={skip}")

        questions = fetch(skip, limit)

        if not questions:
            break

        all_data.extend(questions)
        skip += limit
        time.sleep(0.5)

    with open("leetcode_raw.json", "w") as f:
        json.dump(all_data, f, indent=2)

    print(f"Saved {len(all_data)} problems")


if __name__ == "__main__":
    dump_all()
