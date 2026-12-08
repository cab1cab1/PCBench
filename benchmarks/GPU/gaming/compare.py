#!/usr/bin/env python3

import argparse
import json
from pathlib import Path

RESULTS_DIR = Path(__file__).parent / "results"


def load_results(game_id):
    results = []

    for file in RESULTS_DIR.glob("*.json"):
        try:
            with file.open("r", encoding="utf-8") as source:
                result = json.load(source)

            if result.get("game", {}).get("id") == game_id:
                results.append(result)

        except (OSError, json.JSONDecodeError):
            continue

    return results


def average(values):
    return sum(values) / len(values) if values else 0.0


def compare_configurations(results):
    configurations = {}

    for result in results:
        config = result["configuration"]
        metrics = result["metrics"]

        key = (
            config.get("ray_tracing", False),
            config.get("dlss", False)
        )

        configurations.setdefault(key, []).append(metrics)

    comparison = []

    for (rt, dlss), runs in configurations.items():
        comparison.append({
            "ray_tracing": rt,
            "dlss": dlss,
            "run_count": len(runs),
            "average_fps": round(
                average([r["average_fps"] for r in runs]), 2
            ),
            "one_percent_low": round(
                average([r["one_percent_low_fps"] for r in runs]), 2
            ),
            "zero_point_one_percent_low": round(
                average([
                    r["zero_point_one_percent_low_fps"]
                    for r in runs
                ]), 2
            )
        })

    return comparison


def main():
    parser = argparse.ArgumentParser(
        description="Compare PCBench gaming configurations"
    )

    parser.add_argument("--game", required=True)
    args = parser.parse_args()

    results = load_results(args.game)

    if not results:
        print("No results found for this game.")
        return 1

    comparison = compare_configurations(results)

    baseline = next(
        (
            item for item in comparison
            if not item["ray_tracing"] and not item["dlss"]
        ),
        None
    )

    if baseline:
        for item in comparison:
            item["fps_difference_percent"] = round(
                (
                    item["average_fps"] / baseline["average_fps"] - 1
                ) * 100,
                2
            ) if baseline["average_fps"] else None

    print(json.dumps({
        "game": args.game,
        "configurations": comparison
    }, indent=2))

    return 0


if __name__ == "__main__":
    raise SystemExit(main())