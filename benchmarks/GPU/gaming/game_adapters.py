#!/usr/bin/env python3

import json
from pathlib import Path


METADATA_FILE = Path(__file__).parent / "game_metadata.json"


def load_metadata():
    with METADATA_FILE.open("r", encoding="utf-8") as file:
        return json.load(file)


def find_game(game_id):
    metadata = load_metadata()

    for game in metadata.get("games", []):
        if game["id"] == game_id:
            return game

    raise ValueError(f"Unknown game: {game_id}")


def get_capabilities(game):
    return {
        "ray_tracing": bool(game.get("ray_tracing", False)),
        "dlss": bool(game.get("dlss", False)),
        "benchmark_available": bool(
            game.get("benchmark", {}).get("available", False)
        ),
        "benchmark_type": game.get("benchmark", {}).get("type"),
        "repeatable": bool(
            game.get("benchmark", {}).get("repeatable", False)
        )
    }


def build_configurations(game):
    capabilities = get_capabilities(game)

    configurations = []

    for rt in (False, True):
        for dlss in (False, True):

            if rt and not capabilities["ray_tracing"]:
                continue

            if dlss and not capabilities["dlss"]:
                continue

            configurations.append({
                "ray_tracing": rt,
                "dlss": dlss
            })

    return configurations


def prepare_game(game_id):
    game = find_game(game_id)
    capabilities = get_capabilities(game)

    if not capabilities["benchmark_available"]:
        raise ValueError("Game has no supported benchmark adapter.")

    if not capabilities["repeatable"]:
        raise ValueError("Game benchmark is not repeatable.")

    return {
        "id": game["id"],
        "name": game["name"],
        "demand_score": game["demand_score"],
        "launch_command": game.get("launch_command"),
        "capabilities": capabilities,
        "configurations": build_configurations(game)
    }

def main():
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument("--game", required=True)
    args = parser.parse_args()

    try:
        print(json.dumps(prepare_game(args.game), indent=2))
    except (ValueError, OSError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()