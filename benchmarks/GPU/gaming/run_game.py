#!/usr/bin/env python3

import argparse
import json
import platform
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

from capture import load_frame_times, analyze_frames
from normalize import normalize


BASE_DIR = Path(__file__).parent
RESULTS_DIR = BASE_DIR / "results"


def run_capture(command, output, duration):
    system = platform.system()

    if system == "Windows":
        raise RuntimeError(
            "Windows capture requires a running game PID. "
            "Use presentmon.py separately for now."
        )

    if system == "Linux":
        adapter = BASE_DIR / "mangohud.py"

        capture_command = [
            sys.executable,
            str(adapter),
            "--output", str(output),
            "--duration", str(duration),
            "--",
            *command
        ]

        subprocess.run(capture_command, check=True)
        return

    raise RuntimeError(f"Unsupported platform: {system}")


def save_result(game, configuration, metrics):
    RESULTS_DIR.mkdir(parents=True, exist_ok=True)

    result = {
        "application": "PCBench",
        "benchmark": "Gaming Performance",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "game": game,
        "configuration": configuration,
        "metrics": metrics
    }

    filename = (
        f"{game['id']}_"
        f"{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    )

    output = RESULTS_DIR / filename

    with output.open("w", encoding="utf-8") as file:
        json.dump(result, file, indent=2)

    return output


def main():
    parser = argparse.ArgumentParser(
        description="PCBench game benchmark runner"
    )

    parser.add_argument("--game", required=True)
    parser.add_argument("--duration", type=int, default=60)
    parser.add_argument("--rt", action="store_true")
    parser.add_argument("--dlss", action="store_true")
    parser.add_argument(
        "command",
        nargs=argparse.REMAINDER
    )

    args = parser.parse_args()

    if args.duration <= 0:
        parser.error("Duration must be positive.")

    command = args.command

    if command and command[0] == "--":
        command = command[1:]

    if not command:
        parser.error("Provide a game launch command after --.")

    game = {
        "id": args.game,
        "name": args.game
    }

    configuration = {
        "ray_tracing": args.rt,
        "dlss": args.dlss,
        "duration_seconds": args.duration
    }

    raw_file = RESULTS_DIR / "raw_capture.csv"
    normalized_file = RESULTS_DIR / "normalized_capture.csv"

    try:
        run_capture(command, raw_file, args.duration)

        normalize(raw_file, normalized_file)

        frame_times = load_frame_times(normalized_file)
        metrics = analyze_frames(frame_times)

        output = save_result(
            game,
            configuration,
            metrics
        )

        print(json.dumps({
            "success": True,
            "metrics": metrics,
            "result_file": str(output)
        }, indent=2))

    except (
        RuntimeError,
        OSError,
        ValueError,
        subprocess.CalledProcessError
    ) as error:
        print(f"Benchmark failed: {error}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())