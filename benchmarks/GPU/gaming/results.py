#!/usr/bin/env python3

import argparse
import json
import statistics
from pathlib import Path

RESULTS_DIR = Path(__file__).parent / "results"


def load_results():
    results = []

    if not RESULTS_DIR.exists():
        return results

    for file in RESULTS_DIR.glob("*.json"):
        try:
            with file.open("r", encoding="utf-8") as source:
                data = json.load(source)

            if (
                isinstance(data.get("game"), dict)
                and isinstance(data.get("metrics"), dict)
                and isinstance(data.get("configuration"), dict)
            ):
                data["_file"] = file.name
                results.append(data)

        except (OSError, json.JSONDecodeError):
            continue

    return sorted(
        results,
        key=lambda item: item.get("timestamp", "")
    )


def summarize(results):
    games = {}

    for result in results:
        game_id = result["game"].get("id")
        metrics = result["metrics"]

        if not game_id:
            continue

        games.setdefault(game_id, []).append(metrics)

    summary = {}

    for game, runs in games.items():
        summary[game] = {
            "run_count": len(runs),
            "average_fps": round(
                statistics.mean(
                    r["average_fps"] for r in runs
                ), 2
            ),
            "average_1_percent_low": round(
                statistics.mean(
                    r["one_percent_low_fps"] for r in runs
                ), 2
            ),
            "average_0_1_percent_low": round(
                statistics.mean(
                    r["zero_point_one_percent_low_fps"]
                    for r in runs
                ), 2
            )
        }

    return summary


def main():
    parser = argparse.ArgumentParser(
        description="PCBench gaming results manager"
    )

    parser.add_argument(
        "--game",
        help="Show results for one game"
    )

    args = parser.parse_args()

    results = load_results()

    if args.game:
        results = [
            result for result in results
            if result["game"].get("id") == args.game
        ]

    output = {
        "result_count": len(results),
        "games": summarize(results),
        "runs": results
    }

    print(json.dumps(output, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())