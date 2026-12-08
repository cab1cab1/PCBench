#!/usr/bin/env python3

import json
import sys
from pathlib import Path

METADATA_FILE = Path(__file__).parent / "game_metadata.json"
TOP_GAMES = 5


def load_json(path):
    with open(path, "r", encoding="utf-8") as file:
        return json.load(file)


def normalize(name):
    return "".join(c.lower() for c in name if c.isalnum())


def rank_games(installed_games, metadata):
    database = {
        normalize(game["name"]): game
        for game in metadata["games"]
    }

    ranked = []
    unknown = []

    for installed in installed_games:
        name = installed.get("name", "")
        entry = database.get(normalize(name))

        if entry is None:
            unknown.append(name)
            continue

        benchmark = entry.get("benchmark", {})

        if not benchmark.get("available"):
            continue

        if not benchmark.get("repeatable"):
            continue

        ranked.append({
            **installed,
            "demand_score": entry["demand_score"],
            "evidence": entry["evidence"],
            "ray_tracing": entry["ray_tracing"],
            "dlss": entry["dlss"],
            "benchmark": benchmark
        })

    ranked.sort(
        key=lambda game: game["demand_score"],
        reverse=True
    )

    return ranked[:TOP_GAMES], unknown


def main():
    if len(sys.argv) != 2:
        print("Usage: python3 rank_games.py installed_games.json")
        return 1

    installed = load_json(sys.argv[1])
    metadata = load_json(METADATA_FILE)

    selected, unknown = rank_games(
        installed.get("games", []),
        metadata
    )

    result = {
        "selected_count": len(selected),
        "selection_limit": TOP_GAMES,
        "games": selected,
        "unknown_games": unknown
    }

    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())