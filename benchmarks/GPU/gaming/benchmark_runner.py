#!/usr/bin/env python3

import json
import sys
import time
from pathlib import Path

RUNS = 3
WARMUP_SECONDS = 30

CONFIGURATIONS = [
    {"ray_tracing": False, "dlss": False},
    {"ray_tracing": True,  "dlss": False},
    {"ray_tracing": False, "dlss": True},
    {"ray_tracing": True,  "dlss": True}
]


def build_configurations(game):
    configurations = []

    for config in CONFIGURATIONS:
        if config["ray_tracing"] and not game.get("ray_tracing"):
            continue

        if config["dlss"] and not game.get("dlss"):
            continue

        configurations.append(config)

    return configurations


def prepare_game(game):
    return {
        "game": game["name"],
        "game_id": game.get("id"),
        "demand_score": game["demand_score"],
        "benchmark": game["benchmark"],
        "configurations": build_configurations(game),
        "runs": RUNS,
        "warmup_seconds": WARMUP_SECONDS
    }


def main():
    if len(sys.argv) != 2:
        print("Usage: python3 benchmark_runner.py ranked_games.json")
        return 1

    with open(sys.argv[1], "r", encoding="utf-8") as file:
        data = json.load(file)

    games = data.get("games", [])

    if not games:
        print("No eligible games found.")
        return 0

    plan = {
        "benchmark": "PCBench Gaming Performance",
        "created_at": time.time(),
        "game_count": len(games),
        "games": [prepare_game(game) for game in games]
    }

    print(json.dumps(plan, indent=2))

    return 0


if __name__ == "__main__":
    sys.exit(main())