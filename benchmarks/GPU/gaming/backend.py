#!/usr/bin/env python3

import platform
import shutil
import subprocess
import sys
from pathlib import Path


def detect_backend():
    system = platform.system()

    if system == "Windows":
        if shutil.which("PresentMon.exe") or shutil.which("PresentMon"):
            return "presentmon"

    elif system == "Linux":
        if shutil.which("mangohud"):
            return "mangohud"

    return "csv"


def check_backend(backend):
    if backend == "presentmon":
        return {
            "available": True,
            "name": "PresentMon",
            "platform": "Windows"
        }

    if backend == "mangohud":
        return {
            "available": True,
            "name": "MangoHud",
            "platform": "Linux"
        }

    return {
        "available": True,
        "name": "CSV Import",
        "platform": "Any"
    }


def main():
    backend = detect_backend()
    info = check_backend(backend)

    print(f"Selected backend: {info['name']}")
    print(f"Platform: {info['platform']}")

    if backend == "csv":
        print("No live capture tool detected.")
        print("PCBench can still analyze an existing CSV file.")

    return 0


if __name__ == "__main__":
    sys.exit(main())