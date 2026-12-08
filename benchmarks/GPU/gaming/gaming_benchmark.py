
#!/usr/bin/env python3

import argparse
import json
import platform
import statistics
import subprocess
import sys
import uuid

from datetime import datetime, timezone
from pathlib import Path

from game_adapters import prepare_game
from rank_games import rank_games
from capture import load_frame_times, analyze_frames
from normalize import normalize


BASE_DIR = Path(__file__).parent
RESULTS_DIR = BASE_DIR / "results"

RUNS = 3
WARMUP_SECONDS = 30
DURATION_SECONDS = 60
TOP_GAMES = 5


def hardware_metadata():
    return {
        "operating_system": platform.platform(),
        "architecture": platform.machine(),
        "processor": platform.processor(),
        "python_version": platform.python_version()
    }


def discover_games():
    discovery_file = BASE_DIR / "installed_games.json"

    if not discovery_file.exists():
        raise FileNotFoundError(
            "installed_games.json is missing. "
            "Run library_discovery.py first."
        )

    with discovery_file.open("r", encoding="utf-8") as file:
        data = json.load(file)

    games = data.get("games", [])

    if not isinstance(games, list):
        raise ValueError("Invalid installed_games.json format.")

    return games


def select_games():
    installed = discover_games()

    metadata_file = BASE_DIR / "game_metadata.json"

    with metadata_file.open("r", encoding="utf-8") as file:
        metadata = json.load(file)

    selected, unknown = rank_games(installed, metadata)

    return selected[:TOP_GAMES], unknown


def validate_configuration(configuration):
    required = ("ray_tracing", "dlss")

    for key in required:
        if key not in configuration:
            raise ValueError(
                f"Configuration is missing '{key}'."
            )

    if configuration.get("verified") is not True:
        raise RuntimeError(
            "Graphics configuration has not been verified. "
            "Refusing to label the result as RT/DLSS-enabled."
        )


def capture_command(game, output_file, duration):
    command = game.get("launch_command")

    if not isinstance(command, list) or not command:
        raise RuntimeError(
            f"No valid launch command configured for {game['name']}."
        )

    system = platform.system()

    if system == "Linux":
        adapter = BASE_DIR / "mangohud.py"

        return [
            sys.executable,
            str(adapter),
            "--output", str(output_file),
            "--duration", str(duration),
            "--",
            *command
        ]

    if system == "Windows":
        raise RuntimeError(
            "Windows capture requires the PresentMon backend, "
            "which has not yet been implemented."
        )

    raise RuntimeError(f"Unsupported platform: {system}")


def capture_game(game, duration, prefix):
    raw_file = RESULTS_DIR / f"{prefix}_raw.csv"
    normalized_file = RESULTS_DIR / f"{prefix}_normalized.csv"

    command = capture_command(
        game,
        raw_file,
        duration
    )

    subprocess.run(command, check=True)

    if not raw_file.exists():
        raise RuntimeError("Capture did not produce an output file.")

    normalize(raw_file, normalized_file)

    if not normalized_file.exists():
        raise RuntimeError("Normalization did not produce an output file.")

    frame_times = load_frame_times(normalized_file)

    return analyze_frames(frame_times)


def run_benchmark(game):
    prepared = game

    if not isinstance(prepared, dict):
        raise RuntimeError("Game adapter returned an invalid result.")

    configurations = prepared.get("configurations", [])

    if not configurations:
        raise RuntimeError("No benchmark configurations available.")

    if "launch_command" in prepared:
        game = {**game, **prepared}

    game_results = []

    for configuration in configurations:

        validate_configuration(configuration)

        configuration_runs = []

        print(
            f"\nPreparing {game['name']} | "
            f"RT={configuration['ray_tracing']} | "
            f"DLSS={configuration['dlss']}"
        )

        # Warmup: not included in measured results.
        print(f"Warmup: {WARMUP_SECONDS} seconds")

        warmup_id = uuid.uuid4().hex

        capture_game(
            game,
            WARMUP_SECONDS,
            f"{warmup_id}_warmup"
        )

        for run_number in range(1, RUNS + 1):

            print(
                f"Benchmarking {game['name']} | "
                f"Run {run_number}/{RUNS}"
            )

            run_id = uuid.uuid4().hex

            metrics = capture_game(
                game,
                DURATION_SECONDS,
                run_id
            )

            configuration_runs.append({
                "run_id": run_id,
                "run_number": run_number,
                "metrics": metrics
            })

        metric_runs = [
            run["metrics"] for run in configuration_runs
        ]

        game_results.append({
            "configuration": configuration,
            "runs": configuration_runs,
            "average_fps": statistics.mean(
                run["average_fps"] for run in metric_runs
            ),
            "average_1_percent_low": statistics.mean(
                run["one_percent_low_fps"]
                for run in metric_runs
            ),
            "average_0_1_percent_low": statistics.mean(
                run["zero_point_one_percent_low_fps"]
                for run in metric_runs
            )
        })

    return game_results


def main():
    parser = argparse.ArgumentParser(
        description="PCBench GPU Gaming Benchmark"
    )

    parser.add_argument(
        "--game",
        help="Benchmark a specific game ID"
    )

    args = parser.parse_args()

    RESULTS_DIR.mkdir(parents=True, exist_ok=True)

    if args.game:
        games = [prepare_game(args.game)]
        unknown = []
    else:
        selected, unknown = select_games()
        games = []

        for game in selected:
            try:
                games.append(prepare_game(game["id"]))
            except (ValueError, OSError) as error:
                print(f"Skipping {game['name']}: {error}")

    try:
        games, unknown = select_games()
    except (OSError, ValueError, json.JSONDecodeError) as error:
        print(f"Game discovery failed: {error}", file=sys.stderr)
        return 1

    print(f"Selected {len(games)} games.")

    if unknown:
        print(f"Unrecognized games: {len(unknown)}")

    report = {
        "application": "PCBench",
        "benchmark": "GPU Gaming Performance",
        "run_id": str(uuid.uuid4()),
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "hardware": hardware_metadata(),
        "games": [],
        "errors": []
    }

    for game in games:
        try:
            results = run_benchmark(game)

            report["games"].append({
                "game": game["name"],
                "id": game["id"],
                "demand_score": game["demand_score"],
                "configurations": results
            })

        except (
            RuntimeError,
            OSError,
            ValueError,
            KeyError,
            subprocess.CalledProcessError
        ) as error:

            message = f"{game.get('name', 'Unknown game')}: {error}"

            print(f"Skipping {message}")

            report["errors"].append(message)

    output = RESULTS_DIR / f"gaming_{report['run_id']}.json"

    with output.open("w", encoding="utf-8") as file:
        json.dump(report, file, indent=2)

    print("\nGaming benchmark finished.")
    print(f"Successful games: {len(report['games'])}")
    print(f"Failed games: {len(report['errors'])}")
    print(f"Results: {output}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
