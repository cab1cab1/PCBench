import json
import subprocess
import platform
import shutil
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).parent

BENCHMARKS = [
    {
        "name": "PCIe",
        "file": "pcie",
        "command": ["./pcie"],
    },
    {
        "name": "USB",
        "file": "usb.adb",
        "command": ["./usb"],
    },
    {
        "name": "SATA",
        "file": "sata",
        "command": ["./sata"],
    },
    {
        "name": "NVMe",
        "file": "nvme.lisp",
        "command": ["sbcl", "--script", "nvme.lisp"],
    },
    {
        "name": "Ethernet",
        "file": "ethernet",
        "command": ["./ethernet"],
    },
    {
        "name": "Wi-Fi",
        "file": "wifi",
        "command": ["./wifi"],
    },
    {
        "name": "Audio",
        "file": "audio.st",
        "command": ["gst", "audio.st"],
    },
    {
        "name": "Sensors",
        "file": "sensors.mod",
        "command": ["./sensors"],
    },
    {
        "name": "Firmware",
        "file": "firmware.fth",
        "command": ["gforth", "firmware.fth"],
    },
    {
        "name": "Inventory",
        "file": "inventory.adb",
        "command": ["./inventory"],
    },
]


def run_benchmark(benchmark):
    name = benchmark["name"]
    command = benchmark["command"]

    executable = command[0]

    executable_path = Path(executable)

    if executable_path.parent != Path("."):
        executable_path = ROOT / executable_path

    if not (
        shutil.which(executable)
        or executable_path.is_file()
    ):
        return {
            "name": name,
            "success": False,
            "error": f"Missing executable: {executable}",
        }

    try:
        result = subprocess.run(
            command,
            cwd=ROOT,
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )

        if result.returncode != 0:
            return {
                "name": name,
                "success": False,
                "error": result.stderr.strip() or "Process failed",
                "return_code": result.returncode,
                "raw_output": result.stdout.strip(),
            }

        try:
            data = json.loads(result.stdout)
        except json.JSONDecodeError as error:
            return {
                "name": name,
                "success": False,
                "error": f"Invalid JSON output: {error}",
                "raw_output": result.stdout.strip(),
            }

        return {
            "name": name,
            "success": True,
            "data": data,
        }

    except subprocess.TimeoutExpired as error:
        return {
            "name": name,
            "success": False,
            "error": "Benchmark timed out",
            "timeout_seconds": 60,
            "raw_output": (
                error.stdout.decode(errors="replace")
                if isinstance(error.stdout, bytes)
                else error.stdout
            ),
        }

    except OSError as error:
        return {
            "name": name,
            "success": False,
            "error": str(error),
        }

def main():
    results = []

    for benchmark in BENCHMARKS:
        print(f"Running {benchmark['name']}...")
        results.append(run_benchmark(benchmark))

    report = {
        "application": "PCBench",
        "category": "Motherboard",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "operating_system": platform.platform(),
        "benchmark_count": len(results),
        "successful": sum(r["success"] for r in results),
        "failed": sum(not r["success"] for r in results),
        "results": results,
    }

    output_path = ROOT / "motherboard_results.json"

    with output_path.open("w", encoding="utf-8") as file:
        json.dump(report, file, indent=4)

    print(f"\nReport saved to: {output_path}")
    print(
        f"Completed: {report['successful']}/{report['benchmark_count']}"
    )


if __name__ == "__main__":
    main()