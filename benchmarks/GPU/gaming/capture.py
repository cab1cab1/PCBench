#!/usr/bin/env python3

import argparse
import csv
import json
import math
import statistics
import sys
from pathlib import Path


FRAME_TIME_COLUMNS = (
    "MsBetweenPresents",
    "FrameTime",
    "frametime",
    "frametime_ms",
    "FrameTimeMs"
)


def load_frame_times(csv_file):
    frame_times = []

    with open(
        csv_file,
        "r",
        encoding="utf-8-sig",
        newline=""
    ) as file:

        reader = csv.DictReader(file)

        if not reader.fieldnames:
            raise ValueError("CSV has no headers.")

        columns = {
            name.strip().lower(): name
            for name in reader.fieldnames
        }

        time_column = None

        for alias in FRAME_TIME_COLUMNS:
            if alias.lower() in columns:
                time_column = columns[alias.lower()]
                break

        if time_column is None:
            raise ValueError(
                "No recognized frame-time column found."
            )

        for row in reader:
            try:
                value = float(row[time_column])
            except (ValueError, TypeError):
                continue

            if math.isfinite(value) and value > 0:
                frame_times.append(value)

    return frame_times


def calculate_percentile(values, percentile):
    if not values:
        return 0.0

    ordered = sorted(values)

    index = math.ceil(
        (percentile / 100.0) * len(ordered)
    ) - 1

    index = max(0, min(index, len(ordered) - 1))

    return ordered[index]


def analyze_frames(frame_times):
    frame_times = [
        value for value in frame_times
        if math.isfinite(value) and value > 0
    ]

    if not frame_times:
        raise ValueError("No valid frame times found.")

    average_frame_time = statistics.mean(frame_times)

    # Worst 1% and 0.1% of frame times.
    slowest = sorted(frame_times, reverse=True)

    one_percent_count = max(
        1, math.ceil(len(slowest) * 0.01)
    )

    point_one_percent_count = max(
        1, math.ceil(len(slowest) * 0.001)
    )

    one_percent_frame_time = statistics.mean(
        slowest[:one_percent_count]
    )

    point_one_percent_frame_time = statistics.mean(
        slowest[:point_one_percent_count]
    )

    return {
        "average_fps": 1000.0 / average_frame_time,

        "average_frame_time_ms": average_frame_time,

        "one_percent_low_fps": (
            1000.0 / one_percent_frame_time
        ),

        "zero_point_one_percent_low_fps": (
            1000.0 / point_one_percent_frame_time
        ),

        "p99_frame_time_ms": calculate_percentile(
            frame_times, 99
        ),

        "frame_count": len(frame_times)
    }


def main():
    parser = argparse.ArgumentParser(
        description="PCBench gaming frame-time analyzer"
    )

    parser.add_argument("input")

    args = parser.parse_args()

    try:
        frame_times = load_frame_times(args.input)
        results = analyze_frames(frame_times)

        print(json.dumps(results, indent=2))

    except (OSError, ValueError) as error:
        print(
            f"Analysis failed: {error}",
            file=sys.stderr
        )
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())