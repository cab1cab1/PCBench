#!/usr/bin/env python3

import argparse
import shutil
import subprocess
import sys
import time
from pathlib import Path


def find_presentmon():
    for name in ("PresentMon.exe", "PresentMon"):
        path = shutil.which(name)
        if path:
            return path

    return None


def capture(process_id, output, duration):
    executable = find_presentmon()

    if not executable:
        raise RuntimeError("PresentMon was not found in PATH.")

    output = Path(output).resolve()

    command = [
        executable,
        "--process_id", str(process_id),
        "--output_file", str(output),
        "--timed", str(duration)
    ]

    print("Starting PresentMon capture...")
    print(f"Process ID: {process_id}")
    print(f"Duration: {duration} seconds")

    result = subprocess.run(
        command,
        check=False,
        capture_output=True,
        text=True,
        timeout=duration + 30
    )

    if result.returncode != 0:
        raise RuntimeError(
            f"PresentMon failed:\n{result.stderr}"
        )

    if not output.exists() or output.stat().st_size == 0:
        raise RuntimeError("PresentMon produced no output.")

    return output


def main():
    parser = argparse.ArgumentParser(
        description="PCBench PresentMon capture adapter"
    )

    parser.add_argument("--pid", type=int, required=True)
    parser.add_argument("--output", default="frametimes.csv")
    parser.add_argument("--duration", type=int, default=60)

    args = parser.parse_args()

    if args.pid <= 0 or args.duration <= 0:
        parser.error("PID and duration must be positive.")

    try:
        output = capture(
            args.pid,
            args.output,
            args.duration
        )
        print(f"Capture saved to: {output}")

    except (RuntimeError, subprocess.TimeoutExpired) as error:
        print(f"Capture error: {error}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())