import csv
import json
import math
import statistics
import sys
from pathlib import Path


def percentile(values, percent):
    if not values:
        return None

    ordered = sorted(values)
    index = max(
        0,
        min(len(ordered) - 1,
            math.ceil(percent * len(ordered)) - 1)
    )

    return ordered[index]


def analyze_capture(path):
    frame_times = []

    with open(path, newline="", encoding="utf-8-sig") as file:
        reader = csv.DictReader(file)

        for row in reader:
            raw = row.get("MsBetweenPresents")

            if raw is None:
                continue

            try:
                value = float(raw)
            except (ValueError, TypeError):
                continue

            if math.isfinite(value) and value > 0:
                frame_times.append(value)

    if not frame_times:
        raise ValueError("No valid frame-time samples found.")

    average_ms = statistics.mean(frame_times)

    # Sort frame times from slowest to fastest.
    slowest = sorted(frame_times, reverse=True)

    one_percent_count = max(1, math.ceil(len(slowest) * 0.01))
    point_one_count = max(1, math.ceil(len(slowest) * 0.001))

    one_percent_low = (
        1000.0 /
        statistics.mean(slowest[:one_percent_count])
    )

    point_one_percent_low = (
        1000.0 /
        statistics.mean(slowest[:point_one_count])
    )

    return {
        "frames": len(frame_times),
        "average_fps": 1000.0 / average_ms,
        "one_percent_low_fps": one_percent_low,
        "point_one_percent_low_fps": point_one_percent_low,
        "average_frame_time_ms": average_ms,
        "p99_frame_time_ms": percentile(frame_times, 0.99)
    }


def main():
    if len(sys.argv) != 3:
        print("Usage: python3 benchmark.py capture.csv config-name")
        sys.exit(1)

    capture = Path(sys.argv[1])
    config_name = sys.argv[2]

    if not capture.is_file():
        print("Capture file not found.")
        sys.exit(1)

    try:
        result = analyze_capture(capture)
    except (ValueError, OSError, KeyError) as error:
        print(f"Analysis failed: {error}")
        sys.exit(1)

    output = {
        "benchmark": "PCBench Gaming Performance",
        "configuration": config_name,
        "results": result,
        "source_file": capture.name
    }

    print(json.dumps(output, indent=2))


if __name__ == "__main__":
    main()
