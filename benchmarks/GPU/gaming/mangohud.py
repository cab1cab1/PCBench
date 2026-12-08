#!/usr/bin/env python3

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path


def find_mangohud():
    executable = shutil.which("mangohud")

    if not executable:
        raise RuntimeError("MangoHud was not found.")

    return executable


def capture(command, output, duration):
    mangohud = find_mangohud()
    output = Path(output).resolve()

    environment = os.environ.copy()
    environment["MANGOHUD"] = "1"
    environment["MANGOHUD_CONFIG"] = (
        f"log=1,output_folder={output.parent},"
        f"log_duration={duration}"
    )

    wrapped_command = [
        mangohud,
        *command
    ]

    print("Starting MangoHud capture...")
    print(f"Output directory: {output.parent}")
    print(f"Duration target: {duration} seconds")

    process = subprocess.Popen(
        wrapped_command,
        env=environment
    )

    try:
        return_code = process.wait(timeout=duration + 60)

    except subprocess.TimeoutExpired:
        process.terminate()

        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()

        raise RuntimeError("Game exceeded the capture timeout.")

    if return_code != 0:
        raise RuntimeError(
            f"Game exited with status {return_code}."
        )

    if not output.exists():
        raise RuntimeError(
            "Expected MangoHud output file was not found. "
            "Check the installed MangoHud logging configuration."
        )

    return output


def main():
    parser = argparse.ArgumentParser(
        description="PCBench MangoHud capture adapter"
    )

    parser.add_argument("--output", default="frametimes.csv")
    parser.add_argument("--duration", type=int, default=60)
    parser.add_argument(
        "command",
        nargs=argparse.REMAINDER,
        help="Game launch command after --"
    )

    args = parser.parse_args()

    if args.duration <= 0:
        parser.error("Duration must be positive.")

    command = args.command

    if command and command[0] == "--":
        command = command[1:]

    if not command:
        parser.error("Provide a game command after --.")

    try:
        output = capture(
            command,
            args.output,
            args.duration
        )
        print(f"Capture saved to: {output}")

    except (RuntimeError, OSError) as error:
        print(f"Capture error: {error}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())