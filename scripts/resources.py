#!/usr/bin/env python3
"""Project resource admission and task-owned machine evidence lifecycle."""
import argparse
import os
from pathlib import Path, PurePosixPath
import stat
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
ARTIFACTS = ROOT / "artifacts"
# The native tools select their own env/profile-specific subdirectories.
BUILD_OVERRIDES = ("MIX_BUILD_PATH", "MIX_DEPS_PATH", "CARGO_TARGET_DIR", "CARGO_BUILD_TARGET_DIR")
# Machine evidence currently consumed by project tasks. Application packages,
# source trees, databases, caches and arbitrary archives are not evidence.
EVIDENCE_SUFFIXES = frozenset({
    ".json", ".jsonl", ".ndjson", ".log", ".txt", ".md", ".csv", ".har",
    ".png", ".jpg", ".jpeg", ".webp", ".html", ".xml", ".stdout", ".stderr",
    ".exit-code",
})
FORBIDDEN_DIRS = frozenset({
    ".git", ".history", "artifacts", "_build", "deps", "node_modules",
    "target", "dist", "dist-ssr", "apps", "frontend",
})


def reject(message):
    raise ValueError(message)


def check_build_paths():
    for name in BUILD_OVERRIDES:
        if os.environ.get(name):
            reject(f"{name} must be unset; use the existing project build paths")


def check_build_layout():
    # The root target belonged to the retired mutation runner, not Cargo.
    # Only the actual Umbrella envs and desktop's native target are in use.
    build = ROOT / "_build"
    if build.exists() or build.is_symlink():
        assert_directory(build)
        for path in build.iterdir():
            if path.name == ".DS_Store" and path.is_file() and not path.is_symlink():
                continue
            if path.name not in {"dev", "test", "prod"}:
                reject(f"noncanonical Mix build environment: {path}")
            assert_directory(path)
    desktop_target = ROOT / "frontend" / "src-tauri" / "target"
    if desktop_target.exists() or desktop_target.is_symlink():
        assert_directory(desktop_target)
    obsolete = [
        ROOT / "target",
        ROOT / "spikes" / "fts_chinese_search",
        ROOT / "frontend" / "src-tauri" / "target" / "process-owner",
        ROOT / "frontend" / "src-tauri" / "target" / "debug" / "sidecar",
        ROOT / "frontend" / "src-tauri" / "target" / "debug" / "sidecar.tar.gz",
    ]
    if os.environ.get("GITHUB_ACTIONS") != "true":
        obsolete.append(ROOT / "frontend" / "src-tauri" / "target" / "release")
    for path in obsolete:
        if path.exists() or path.is_symlink():
            reject(f"retired or unauthorized local build output: {path}")


def tracked_tasks():
    raw = subprocess.check_output(
        ["git", "-C", str(ROOT), "ls-files", "-z", "--", "tasks"],
    )
    tasks = {}
    for path in os.fsdecode(raw).split("\0"):
        doc = PurePosixPath(path)
        if doc.suffix == ".md" and doc.stem not in {"README", "NEXT"}:
            tasks.setdefault(doc.stem, []).append(path)
    return tasks


def assert_directory(path):
    if path.is_symlink() or not path.is_dir():
        reject(f"not an owned directory: {path}")


def check_task_dir(path):
    assert_directory(path)
    # Validate names/types before any lifecycle action; never follow symlinks.
    files = []
    def walk_error(error):
        raise error

    for directory, dirs, names in os.walk(path, onerror=walk_error, followlinks=False):
        parent = Path(directory)
        for name in dirs:
            child = parent / name
            assert_directory(child)
            if name.lower() in FORBIDDEN_DIRS or child.suffix.lower() == ".app":
                reject(f"runtime/source/cache directory cannot be evidence: {child}")
        for name in names:
            child = parent / name
            info = child.lstat()
            if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
                reject(f"evidence must be an owned regular file: {child}")
            if child.suffix.lower() not in EVIDENCE_SUFFIXES:
                reject(f"not a supported evidence file: {child}")
            files.append(child)
    return files


def check_artifacts():
    if not ARTIFACTS.exists() and not ARTIFACTS.is_symlink():
        return
    assert_directory(ARTIFACTS)
    tasks = tracked_tasks()
    for path in ARTIFACTS.iterdir():
        if len(tasks.get(path.name, [])) != 1:
            reject(f"artifacts owner must be a unique tracked task: {path}")
        check_task_dir(path)


def task_dir(document):
    doc = PurePosixPath(document)
    if doc.is_absolute() or ".." in doc.parts:
        reject("task must be a project-relative tracked task document")
    tasks = tracked_tasks()
    if tasks.get(doc.stem) != [doc.as_posix()]:
        reject(f"not a unique tracked task document: {document}")
    return ARTIFACTS / doc.stem


def open_task(document):
    path = task_dir(document)
    check_artifacts()
    path.mkdir(parents=True, exist_ok=True)
    print(path)


def finish_task(document, keep):
    path = task_dir(document)
    if ARTIFACTS.exists() or ARTIFACTS.is_symlink():
        assert_directory(ARTIFACTS)
    if path.is_symlink():
        reject(f"not an owned directory: {path}")
    if not path.exists():
        if keep:
            reject(f"task has no evidence: {document}")
        return
    files = check_task_dir(path)
    retained = set()
    for name in keep:
        relative = PurePosixPath(name)
        if relative.is_absolute() or ".." in relative.parts:
            reject(f"retained evidence must be relative to its owner: {name}")
        item = path.joinpath(*relative.parts)
        if item not in files:
            reject(f"retained evidence does not exist: {name}")
        retained.add(item)
    for item in files:
        if item not in retained:
            item.unlink()
    for directory, _, _ in os.walk(path, topdown=False):
        owned = Path(directory)
        if not any(owned.iterdir()):
            owned.rmdir()
    remaining = set(check_task_dir(path)) if path.exists() else set()
    if remaining != retained:
        reject(f"resource owner is still writing or cleanup is incomplete: {path}")
    if not any(ARTIFACTS.iterdir()):
        ARTIFACTS.rmdir()
    print(f"reclaimed={len(files) - len(retained)} retained={len(retained)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("check")
    opened = sub.add_parser("open")
    opened.add_argument("task")
    finished = sub.add_parser("finish")
    finished.add_argument("task")
    finished.add_argument("--keep", action="append", default=[])
    args = parser.parse_args()
    if args.command == "check":
        check_build_paths()
        check_build_layout()
        check_artifacts()
    elif args.command == "open":
        open_task(args.task)
    else:
        finish_task(args.task, args.keep)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        print(f"[resources] {error}", file=sys.stderr)
        sys.exit(65)
