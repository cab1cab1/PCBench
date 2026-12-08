#!/usr/bin/env python3

import argparse
import csv
import json
import sys
from pathlib import Path


COLUMN_ALIASES = {
    "frametime": [
        "MsBetweenPresents",
        "FrameTime",
        "frametime",
        "frametime_ms",
        "FrameTimeMs"
    ]
}


def find_column(headers, aliases):
    normalized = {
        header.strip().lower(): header
        for header in headers
    }

    for alias in aliases:
        match = normalized.get(alias.lower())

        if match:
            return match

    return None


def normalize(input_file, output_file):
    input_file = Path(input_file)
    output_file = Path(output_file)

    with input_file.open(
        "r", encoding="utf-8-sig", newline=""
    ) as source:
        reader = csv.DictReader(source)

        if not reader.fieldnames:
            raise ValueError("Input CSV has no headers.")

        time_column = find_column(
            reader.fieldnames,
            COLUMN_ALIASES["frametime"]
        )

        if not time_column:
            raise ValueError("No recognized frame-time column.")

        frames = []

        for row in reader:
            try:
                frametime = float(row[time_column])
            except (TypeError, ValueError):
                continue

            if frametime <= 0:
                continue

            frames.append(frametime)

    if not frames:
        raise ValueError("No valid frame-time samples found.")

    output_file.parent.mkdir(parents=True, exist_ok=True)

    with output_file.open(
        "w", encoding="utf-8", newline=""
    ) as destination:
        writer = csv.writer(destination)

        writer.writerow([
            "frame_number",
            "frametime_ms",
            "fps"
        ])

        for index, frametime in enumerate(frames, start=1):
            writer.writerow([
                index,
                round(frametime, 6),
                round(1000.0 / frametime, 3)
            ])

    return len(frames)


def main():
    parser = argparse.ArgumentParser(
        description="Normalize PCBench frame-time CSV data"
    )

    parser.add_argument("input")
    parser.add_argument(
        "--output",
        default="normalized_frametimes.csv"
    )

    args = parser.parse_args()

    try:
        count = normalize(args.input, args.output)

        print(json.dumps({
            "success": True,
            "frames_processed": count,
            "output": str(Path(args.output).resolve())
        }, indent=2))

    except (OSError, ValueError) as error:
        print(f"Normalization failed: {error}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())