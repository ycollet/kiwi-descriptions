#!/usr/bin/python3

import argparse
from pathlib import Path, PurePosixPath
import shutil
import stat
import zipfile


def prepare_home(archive, home, background):
    folders = {"SoundFonts", "GuitarPro", "MuseScore"}
    files = []
    found = set()
    with zipfile.ZipFile(archive) as source:
        for member in source.infolist():
            path = PurePosixPath(member.filename)
            if (
                path.is_absolute()
                or ".." in path.parts
                or stat.S_ISLNK(member.external_attr >> 16)
            ):
                raise ValueError(f"Unsafe archive entry: {member.filename}")
            if member.is_dir():
                continue
            if path.parts[:2] != ("prepare", "audinux"):
                continue
            relative = path.relative_to("prepare/audinux")
            if relative.parts[0] in folders:
                target = home / relative
                if not target.resolve().is_relative_to(home.resolve()):
                    raise ValueError(f"Unsafe destination: {target}")
                found.add(relative.parts[0])
            elif relative == PurePosixPath("Images/skulls.jpg"):
                target = background
                found.add("skulls.jpg")
            else:
                continue
            files.append((member, target))

        missing = folders.union({"skulls.jpg"}) - found
        if missing:
            raise ValueError(f"Missing archive content: {', '.join(sorted(missing))}")

        for member, target in files:
            target.parent.mkdir(parents=True, exist_ok=True)
            with source.open(member) as content, target.open("wb") as output:
                shutil.copyfileobj(content, output)
            target.chmod(0o644)


def main():
    parser = argparse.ArgumentParser(description="Populate Audinux user defaults")
    parser.add_argument("archive", type=Path)
    parser.add_argument("home", type=Path)
    parser.add_argument("background", type=Path)
    args = parser.parse_args()
    prepare_home(args.archive, args.home, args.background)


if __name__ == "__main__":
    main()
