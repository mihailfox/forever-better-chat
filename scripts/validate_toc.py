#!/usr/bin/env python3
"""Validate the Forever Better Chat TOC and build a clean addon ZIP."""

from __future__ import annotations

import argparse
import re
import sys
import zipfile
from pathlib import Path, PurePosixPath

ADDON_FOLDER = "ForeverBetterChat"
ASSET_DIRECTORIES = ("Textures",)
REQUIRED = ("Interface", "Title", "Version", "SavedVariables")


def collect_assets(root: Path) -> list[str]:
    """Collect runtime assets that are not loaded through the TOC.

    WoW textures and other media belong in the addon package, but must not be
    added to the TOC as Lua/XML load entries. Keep the asset directories
    explicit so repository tooling and documentation are not packaged.
    """
    assets: list[str] = []
    resolved_root = root.resolve()

    for directory in ASSET_DIRECTORIES:
        asset_root = root / directory
        if not asset_root.exists():
            continue
        if not asset_root.is_dir():
            raise ValueError(f"Asset path is not a directory: {directory}")

        for asset in sorted(asset_root.rglob("*")):
            if asset.is_dir():
                continue
            if asset.is_symlink():
                raise ValueError(f"Symbolic links are not supported in addon assets: {asset}")
            if not asset.is_file():
                raise ValueError(f"Unsupported addon asset: {asset}")

            relative = asset.relative_to(root).as_posix()
            resolved_asset = asset.resolve()
            try:
                resolved_asset.relative_to(resolved_root)
            except ValueError as exc:
                raise ValueError(f"Addon asset escapes source directory: {relative}") from exc
            assets.append(relative)

    return assets


def validate(toc: Path) -> list[str]:
    if not toc.is_file():
        raise ValueError(f"Missing TOC: {toc}")

    metadata: dict[str, str] = {}
    entries: list[str] = []
    for line_no, raw in enumerate(toc.read_text(encoding="utf-8-sig").splitlines(), 1):
        line = raw.strip()
        if not line:
            continue
        if line.startswith("##"):
            key, sep, value = line[2:].partition(":")
            if not sep or not key.strip() or key.strip() in metadata:
                raise ValueError(f"{toc}:{line_no}: malformed or duplicate metadata")
            metadata[key.strip()] = value.strip()
        elif not line.startswith("#"):
            normalized = line.replace("\\", "/")
            path = PurePosixPath(normalized)
            if path.is_absolute() or ".." in path.parts:
                raise ValueError(f"{toc}:{line_no}: unsafe path {line!r}")
            entries.append(normalized.removeprefix("./"))

    missing = [key for key in REQUIRED if not metadata.get(key)]
    if missing:
        raise ValueError("Missing TOC metadata: " + ", ".join(missing))
    if not re.fullmatch(r"\\d+(?:\\s*,\\s*\\d+)*", metadata["Interface"]):
        raise ValueError("Invalid Interface version")
    if not re.fullmatch(r"\\d+\\.\\d+\\.\\d+", metadata["Version"]):
        raise ValueError("Version must use X.Y.Z")
    if "ForeverBetterChatDB" not in metadata["SavedVariables"].split():
        raise ValueError("SavedVariables must include ForeverBetterChatDB")
    if not entries or entries[0] != "Core.lua":
        raise ValueError("Core.lua must be the first file in the TOC")
    if len(set(entry.casefold() for entry in entries)) != len(entries):
        raise ValueError("Duplicate TOC file entry")

    root = toc.resolve().parent
    for entry in entries:
        target = (root / Path(*PurePosixPath(entry).parts)).resolve()
        target.relative_to(root)
        if not target.is_file():
            raise ValueError(f"TOC references missing file: {entry}")

    listed = {entry.casefold() for entry in entries if entry.lower().endswith(".lua")}
    unlisted = sorted(
        p.name for p in root.glob("*.lua")
        if p.is_file() and p.name.casefold() not in listed
    )
    if unlisted:
        raise ValueError("Unlisted Lua source files: " + ", ".join(unlisted))

    assets = collect_assets(root)
    duplicate_assets = sorted(
        asset for asset in assets if asset.casefold() in {entry.casefold() for entry in entries}
    )
    if duplicate_assets:
        raise ValueError("Asset files must not also be TOC load entries: " + ", ".join(duplicate_assets))

    return entries


def package(toc: Path, entries: list[str], output: Path) -> None:
    root = toc.resolve().parent
    assets = collect_assets(root)
    output.parent.mkdir(parents=True, exist_ok=True)

    files_to_package = [*entries, *assets]
    written_paths: set[str] = set()

    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.write(toc, f"{ADDON_FOLDER}/{toc.name}")
        written_paths.add(toc.name.casefold())

        for entry in files_to_package:
            folded = entry.casefold()
            if folded in written_paths:
                continue
            source = root / Path(*PurePosixPath(entry).parts)
            archive.write(source, f"{ADDON_FOLDER}/{entry}")
            written_paths.add(folded)

        bad = archive.testzip()
        if bad:
            raise ValueError(f"ZIP integrity check failed: {bad}")

        packaged_files = set(archive.namelist())
        missing_files = {
            f"{ADDON_FOLDER}/{entry}" for entry in files_to_package
        } - packaged_files
        if missing_files:
            raise ValueError("ZIP is missing required files: " + ", ".join(sorted(missing_files)))

        for asset in assets:
            member = f"{ADDON_FOLDER}/{asset}"
            if member not in packaged_files:
                raise ValueError(f"Runtime asset missing from ZIP: {member}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--toc", type=Path, default=Path("ForeverBetterChat.toc"))
    parser.add_argument("--package-output", type=Path)
    args = parser.parse_args()
    try:
        entries = validate(args.toc)
        asset_count = len(collect_assets(args.toc.resolve().parent))
        print(f"TOC validation passed: {len(entries)} load entries, {asset_count} runtime assets")
        if args.package_output:
            package(args.toc, entries, args.package_output)
            print(f"Package created: {args.package_output}")
    except (OSError, ValueError, zipfile.BadZipFile) as exc:
        print(f"Validation failed: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
