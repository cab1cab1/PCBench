import json
import os
import platform
import re
import sys
from pathlib import Path


games = {}


def add_game(name, launcher, install_dir, app_id=None):
    path = Path(install_dir).expanduser()

    if not path.is_dir():
        return

    key = (launcher.lower(), str(path.resolve()).lower())

    games[key] = {
        "name": name,
        "launcher": launcher,
        "app_id": app_id,
        "install_dir": str(path.resolve()),
        "detected": True
    }


def steam_roots():
    home = Path.home()

    candidates = [
        home / ".steam/steam",
        home / ".local/share/Steam",
        home / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
        Path("C:/Program Files (x86)/Steam"),
        Path("C:/Program Files/Steam")
    ]

    return [p for p in candidates if p.is_dir()]


def parse_steam_library_file(path):
    text = path.read_text(errors="ignore")

    # Steam libraryfolders.vdf contains paths in quoted fields.
    matches = re.findall(
        r'"path"\s+"([^"]+)"',
        text
    )

    return [Path(p.replace("\\\\", "\\")) for p in matches]


def discover_steam():
    for root in steam_roots():
        libraries = [root]

        library_file = root / "steamapps/libraryfolders.vdf"

        if library_file.is_file():
            libraries.extend(parse_steam_library_file(library_file))

        for library in libraries:
            manifest_dir = library / "steamapps"

            if not manifest_dir.is_dir():
                continue

            for manifest in manifest_dir.glob("appmanifest_*.acf"):
                text = manifest.read_text(errors="ignore")

                name_match = re.search(
                    r'"name"\s+"([^"]+)"', text
                )
                folder_match = re.search(
                    r'"installdir"\s+"([^"]+)"', text
                )
                id_match = re.search(
                    r'"appid"\s+"?(\d+)"?', text
                )

                if not name_match or not folder_match:
                    continue

                name = name_match.group(1)
                install_dir = (
                    manifest_dir / "common" / folder_match.group(1)
                )

                app_id = id_match.group(1) if id_match else None

                add_game(name, "Steam", install_dir, app_id)


def discover_epic():
    if platform.system() == "Windows":
        manifest_dir = Path(
            os.environ.get("PROGRAMDATA", "C:/ProgramData")
        ) / "Epic/EpicGamesLauncher/Data/Manifests"

    else:
        manifest_dir = (
            Path.home() /
            ".config/heroic/store_cache/legendary"
        )

    if not manifest_dir.is_dir():
        return

    for manifest in manifest_dir.glob("*.item"):
        try:
            data = json.loads(manifest.read_text(encoding="utf-8"))

            name = data.get("DisplayName")
            install_dir = data.get("InstallLocation")
            app_id = data.get("AppName")

            if name and install_dir:
                add_game(name, "Epic Games", install_dir, app_id)

        except (OSError, json.JSONDecodeError):
            continue


def discover_gog():
    if platform.system() != "Windows":
        return

    try:
        import winreg
    except ImportError:
        return

    locations = [
        (winreg.HKEY_LOCAL_MACHINE,
         r"SOFTWARE\WOW6432Node\GOG.com\Games"),
        (winreg.HKEY_LOCAL_MACHINE,
         r"SOFTWARE\GOG.com\Games"),
        (winreg.HKEY_CURRENT_USER,
         r"SOFTWARE\GOG.com\Games")
    ]

    for hive, registry_path in locations:
        try:
            root = winreg.OpenKey(hive, registry_path)
        except OSError:
            continue

        try:
            count = winreg.QueryInfoKey(root)[0]

            for index in range(count):
                try:
                    subkey_name = winreg.EnumKey(root, index)
                    subkey = winreg.OpenKey(root, subkey_name)

                    name = winreg.QueryValueEx(
                        subkey, "gameName"
                    )[0]

                    install_dir = winreg.QueryValueEx(
                        subkey, "path"
                    )[0]

                    add_game(name, "GOG", install_dir, subkey_name)

                    winreg.CloseKey(subkey)

                except OSError:
                    continue

        finally:
            winreg.CloseKey(root)


def main():
    discover_steam()
    discover_epic()
    discover_gog()

    results = sorted(
        games.values(),
        key=lambda game: game["name"].lower()
    )

    output = {
        "benchmark": "PCBench Game Library Discovery",
        "version": "1.0",
        "game_count": len(results),
        "games": results
    }

    print(json.dumps(output, indent=2))


if __name__ == "__main__":
    main()
