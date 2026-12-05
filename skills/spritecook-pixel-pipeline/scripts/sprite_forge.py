#!/usr/bin/env python3
"""Batch-oriented pixel-art intake for the SpriteCook pipeline.

Manual work stays small: start a batch, paste one short prompt into Gemini,
download candidates into art/incoming/, then ingest and clean them locally.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path


BUILTIN_SPECS = {
    "dog": {"size": (40, 48), "anchor": (20, 48), "dest": "assets/sprites/dog/idle_0.png"},
    "rabbit": {"size": (18, 16), "anchor": (9, 16), "dest": "assets/sprites/rabbit/idle_0.png"},
    "rowan": {"size": (48, 56), "anchor": (24, 52), "dest": "assets/sprites/rowan/idle_0.png"},
    "crawler": {"size": (24, 20), "anchor": (12, 20), "dest": "assets/sprites/spiders/crawler_0.png"},
    "runner": {"size": (24, 20), "anchor": (12, 20), "dest": "assets/sprites/spiders/runner_0.png"},
    "armored": {"size": (24, 20), "anchor": (12, 20), "dest": "assets/sprites/spiders/armored_0.png"},
    "boss": {"size": (48, 40), "anchor": (24, 40), "dest": "assets/sprites/spiders/boss_0.png"},
    "tower_arrow": {"size": (128, 192), "anchor": (64, 156), "dest": "assets/sprites/tower_arrow/lv{tier}_0.png"},
    "tower_bramble": {"size": (128, 128), "anchor": (64, 88), "dest": "assets/sprites/tower_bramble/lv{tier}_0.png"},
    "tower_brazier": {"size": (128, 176), "anchor": (64, 136), "dest": "assets/sprites/tower_brazier/lv{tier}_0.png"},
}


def now_iso() -> str:
    return datetime.now(timezone.utc).astimezone().isoformat(timespec="seconds")


def sha12(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()[:12]


def safe_name(value: str) -> str:
    return re.sub(r"[^A-Za-z0-9_.-]+", "-", value).strip("-").lower()


def find_root(start: Path) -> Path:
    start = start.resolve()
    for candidate in (start, *start.parents):
        if (candidate / "project.godot").is_file():
            return candidate
    return start


def parse_size(value: str) -> tuple[int, int]:
    match = re.fullmatch(r"\s*(\d+)\s*[xX,]\s*(\d+)\s*", value)
    if not match:
        raise argparse.ArgumentTypeError("expected WxH, for example 128x128")
    width, height = (int(match.group(1)), int(match.group(2)))
    if width <= 0 or height <= 0:
        raise argparse.ArgumentTypeError("width and height must be positive")
    return width, height


def parse_point(value: str) -> tuple[int, int]:
    match = re.fullmatch(r"\s*(\d+)\s*,\s*(\d+)\s*", value)
    if not match:
        raise argparse.ArgumentTypeError("expected X,Y, for example 64,88")
    return (int(match.group(1)), int(match.group(2)))


def parse_asset(value: str) -> tuple[str, int | None]:
    value = value.strip().lower().replace("/lv", ":")
    value = re.sub(r"_t(\d+)$", r":\1", value)
    match = re.fullmatch(r"([a-z0-9_]+?)(?::(\d+))?", value)
    if not match:
        raise argparse.ArgumentTypeError("expected asset or asset:tier, for example tower_bramble:3")
    family = match.group(1)
    tier = int(match.group(2)) if match.group(2) else None
    return family, tier


def read_project_name(root: Path) -> str:
    project = root / "project.godot"
    if project.is_file():
        for line in project.read_text(encoding="utf-8", errors="replace").splitlines():
            match = re.match(r'\s*config/name="(.*)"\s*$', line)
            if match:
                return match.group(1)
    return "this game"


def clipboard_copy(text: str) -> bool:
    commands = []
    if sys.platform == "darwin":
        commands = [["pbcopy"]]
    elif sys.platform.startswith("linux"):
        commands = [["wl-copy"], ["xclip", "-selection", "clipboard"]]
    elif sys.platform == "win32":
        commands = [["clip"]]
    for command in commands:
        try:
            proc = subprocess.run(command, input=text.encode("utf-8"), check=False)
            if proc.returncode == 0:
                return True
        except FileNotFoundError:
            continue
    return False


def open_target(target: Path | str) -> None:
    try:
        if sys.platform == "darwin":
            subprocess.Popen(["open", str(target)])
        elif sys.platform.startswith("linux"):
            subprocess.Popen(["xdg-open", str(target)])
        elif sys.platform == "win32":
            os.startfile(str(target))  # type: ignore[attr-defined]
    except OSError:
        pass


def art_layout(root: Path) -> dict[str, Path]:
    art = root / "art"
    layout = {
        "art": art,
        "incoming": art / "incoming",
        "batches": art / "batches",
        "candidates": art / "candidates",
        "final": art / "final",
        "backups": art / "backups",
    }
    for path in layout.values():
        path.mkdir(parents=True, exist_ok=True)
    ignore = art / ".gitignore"
    if not ignore.exists():
        ignore.write_text(
            "incoming/*\nbatches/*\ncandidates/*\nfinal/*\nbackups/*\n",
            encoding="utf-8",
        )
    return layout


def latest_batch(root: Path, requested: str | None = None) -> Path:
    if requested:
        path = Path(requested)
        if not path.is_absolute():
            path = root / path
        return path.resolve()
    batches = sorted(
        [p for p in (root / "art" / "batches").glob("*") if (p / "batch.json").is_file()],
        key=lambda p: (p / "batch.json").stat().st_mtime,
        reverse=True,
    )
    if not batches:
        raise SystemExit("No sprite-forge batches found. Run `start` first.")
    return batches[0]


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def write_json(path: Path, data: dict) -> None:
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def command_start(args: argparse.Namespace) -> int:
    root = find_root(Path(args.project))
    layout = art_layout(root)
    family, tier = parse_asset(args.asset)
    spec = BUILTIN_SPECS.get(family, {})
    size = parse_size(args.size) if args.size else spec.get("size")
    if not size:
        raise SystemExit("No built-in size for this asset. Pass --size WxH.")
    anchor = parse_point(args.anchor) if args.anchor else spec.get("anchor")
    asset_id = f"{family}_t{tier}" if tier is not None else family
    if args.subject:
        subject = args.subject
    elif tier is not None and family.startswith("tower_"):
        subject = f"tier-{tier} {family.removeprefix('tower_')} tower"
    elif tier is not None:
        subject = f"tier-{tier} {family.replace('_', ' ')}"
    else:
        subject = family.replace("_", " ")
    game_name = args.game_name or read_project_name(root)
    gemini_skill = args.gemini_skill
    if not gemini_skill and "ember" in game_name.lower():
        gemini_skill = "ember-fang-sprite-forge"

    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    batch = layout["batches"] / f"{stamp}_{safe_name(asset_id)}"
    batch.mkdir(parents=True, exist_ok=False)
    (batch / "raw").mkdir()
    variant_hints = [
        "Use a broad, low, stable silhouette with a strong horizontal footprint.",
        "Use a taller, more vertical silhouette with a stronger top profile.",
        "Use an asymmetric silhouette with one dominant focal feature.",
        "Use a compact silhouette with fewer, larger readable shapes.",
    ]
    prompts = []
    for index in range(args.variants):
        letter = chr(ord("a") + index)
        prefix = f"/{gemini_skill} " if gemini_skill else ""
        prompts.append(
            f"{prefix}Generate candidate {letter.upper()} for the {subject} in {game_name}. "
            "Use the attached reference images and the established style lock. "
            f"{variant_hints[index % len(variant_hints)]} "
            "One subject only, flat solid magenta #FF00FF background, no scene, text, UI, shadow, or frame. "
            f"Target canvas: {size[0]}x{size[1]} pixels."
        )

    destination = args.dest
    if not destination:
        template = spec.get("dest")
        if template:
            destination = template.format(tier=tier if tier is not None else 1)
        else:
            destination = f"assets/sprites/{family}/{family}.png"

    batch_data = {
        "version": 1,
        "created_at": now_iso(),
        "created_ts": time.time(),
        "status": "awaiting_downloads",
        "project": str(root),
        "asset": family,
        "tier": tier,
        "asset_id": asset_id,
        "subject": subject,
        "size": list(size),
        "anchor": list(anchor) if anchor else None,
        "destination": destination,
        "variants": args.variants,
        "prompts": prompts,
        "candidates": [],
    }
    write_json(batch / "batch.json", batch_data)
    (batch / "prompts.txt").write_text("\n\n".join(prompts) + "\n", encoding="utf-8")

    copied = clipboard_copy(prompts[0])
    if args.open:
        open_target("https://gemini.google.com/app")

    print(f"Batch: {batch}")
    print(f"Incoming folder: {layout['incoming']}")
    print(f"Clipboard: {'first prompt copied' if copied else 'copy prompts.txt manually'}")
    print("")
    print("1. Paste the first prompt into Gemini.")
    print("2. Generate and download each candidate into the incoming folder.")
    print("3. Run `sprite_forge.py ingest`.")
    print("")
    print((batch / "prompts.txt").read_text(encoding="utf-8").strip())
    return 0


def load_pillow():
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ModuleNotFoundError as exc:
        raise SystemExit(
            "Pillow is required for ingest. Run this skill through scripts/run.sh, "
            "or install it with `python3 -m pip install pillow`."
        ) from exc
    return Image, ImageDraw, ImageFont


def remove_magenta(img) -> int:
    pixels = img.load()
    width, height = img.size
    removed = 0
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if not a:
                continue
            if r >= 170 and b >= 130 and g <= 115 and (r - g) >= 70 and (b - g) >= 40:
                pixels[x, y] = (0, 0, 0, 0)
                removed += 1
    return removed


def remove_corner_sparkle(img) -> int:
    pixels = img.load()
    width, height = img.size
    x0 = int(width * 0.90)
    y0 = int(height * 0.90)
    removed = 0
    for y in range(y0, height):
        for x in range(x0, width):
            if pixels[x, y][3] > 0:
                pixels[x, y] = (0, 0, 0, 0)
                removed += 1
    return removed


def remove_magenta_residue(img) -> int:
    """Remove magenta pixels left by the generated background after downscaling."""
    pixels = img.load()
    width, height = img.size
    removed = 0
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if not a:
                continue
            if (
                r >= 90
                and b >= 90
                and g <= 80
                and (r - g) >= 45
                and (b - g) >= 45
            ):
                pixels[x, y] = (0, 0, 0, 0)
                removed += 1
    return removed


def make_silhouette(img, Image):
    silhouette = Image.new("RGBA", img.size, (0, 0, 0, 0))
    source = img.load()
    target = silhouette.load()
    width, height = img.size
    for y in range(height):
        for x in range(width):
            if source[x, y][3] > 0:
                target[x, y] = (0, 0, 0, 255)
    return silhouette


def make_contact_sheet(candidates, output_path, Image, ImageDraw, ImageFont):
    if not candidates:
        return
    zoom = 4
    label_h = 28
    pad = 18
    tile_w = max(img.width for _, img, _ in candidates) * zoom
    tile_h = max(img.height for _, img, _ in candidates) * zoom
    width = pad + len(candidates) * (tile_w + pad)
    height = label_h + tile_h + pad * 2
    sheet = Image.new("RGBA", (width, height), (24, 18, 30, 255))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()
    for index, (label, img, _) in enumerate(candidates):
        x = pad + index * (tile_w + pad)
        draw.text((x, pad), label, fill=(246, 226, 176, 255), font=font)
        enlarged = img.resize((img.width * zoom, img.height * zoom), Image.Resampling.NEAREST)
        y = pad + label_h
        sheet.alpha_composite(enlarged, (x, y))
    sheet.save(output_path)


def process_candidate(source: Path, output_dir: Path, size: tuple[int, int], Image, sparkle_clean: bool) -> dict:
    output_dir.mkdir(parents=True, exist_ok=True)
    original = Image.open(source).convert("RGBA")
    source_path = output_dir / "source.png"
    original.save(source_path)

    working = original.copy()
    magenta_removed = remove_magenta(working)
    sparkle_removed = remove_corner_sparkle(working) if sparkle_clean else 0
    bbox = working.getbbox()
    if not bbox:
        raise SystemExit(f"No visible pixels left after background removal: {source}")
    cropped = working.crop(bbox)
    scale = min(size[0] / cropped.width, size[1] / cropped.height)
    scaled_size = (
        max(1, round(cropped.width * scale)),
        max(1, round(cropped.height * scale)),
    )
    resized = cropped.resize(scaled_size, Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    offset = ((size[0] - scaled_size[0]) // 2, (size[1] - scaled_size[1]) // 2)
    canvas.alpha_composite(resized, offset)
    fringe_removed = remove_magenta_residue(canvas)
    working_path = output_dir / "working.png"
    canvas.save(working_path)
    silhouette_path = output_dir / "silhouette.png"
    make_silhouette(canvas, Image).save(silhouette_path)

    return {
        "source": str(source_path),
        "source_sha12": sha12(source_path),
        "working": str(working_path),
        "working_sha12": sha12(working_path),
        "silhouette": str(silhouette_path),
        "original_size": list(original.size),
        "content_bbox": list(bbox),
        "target_size": list(size),
        "scaled_size": list(scaled_size),
        "offset": list(offset),
        "magenta_pixels_removed": magenta_removed,
        "sparkle_pixels_removed": sparkle_removed,
        "fringe_pixels_removed": fringe_removed,
    }


def command_ingest(args: argparse.Namespace) -> int:
    Image, ImageDraw, ImageFont = load_pillow()
    root = find_root(Path(args.project))
    layout = art_layout(root)
    batch = latest_batch(root, args.batch)
    data = load_json(batch / "batch.json")
    if data.get("status") not in {"awaiting_downloads", "ingested"}:
        raise SystemExit(f"Batch is not waiting for downloads: {data.get('status')}")
    incoming = Path(args.incoming).resolve() if args.incoming else layout["incoming"]
    incoming.mkdir(parents=True, exist_ok=True)
    already = {item.get("original_download_name", "") for item in data.get("candidates", [])}
    created_ts = float(data.get("created_ts", 0))
    files = []
    for path in incoming.iterdir():
        if not path.is_file() or path.suffix.lower() not in {".png", ".webp", ".jpg", ".jpeg"}:
            continue
        if path.name in already:
            continue
        if path.stat().st_mtime + 2 < created_ts:
            continue
        files.append(path)
    files.sort(key=lambda p: p.stat().st_mtime)
    variants = int(data.get("variants", 2))
    files = files[:variants]
    if len(files) < variants:
        raise SystemExit(
            f"Expected {variants} new candidate downloads in {incoming}, found {len(files)}. "
            "Download the remaining candidates or use `--batch` to select the right batch."
        )

    size = tuple(data["size"])
    batch_candidates = layout["candidates"] / batch.name
    batch_candidates.mkdir(parents=True, exist_ok=True)
    candidates = data.get("candidates", [])
    sheet_items = []
    for index, source in enumerate(files):
        letter = chr(ord("a") + index)
        candidate_dir = batch_candidates / letter
        info = process_candidate(source, candidate_dir, size, Image, not args.no_sparkle_clean)
        info["variant"] = letter
        info["original_download_name"] = source.name
        info["label"] = f"Candidate {letter.upper()}"
        info["created_at"] = now_iso()
        write_json(candidate_dir / "candidate.json", info)
        candidates.append(info)
        sheet_items.append((info["label"], Image.open(info["working"]).convert("RGBA"), info))
        raw_name = f"{letter}_{source.name}"
        raw_path = batch / "raw" / raw_name
        shutil.move(str(source), raw_path)
        info["raw_source"] = str(raw_path)
        write_json(candidate_dir / "candidate.json", info)

    contact = batch_candidates / "contact-sheet.png"
    make_contact_sheet(sheet_items, contact, Image, ImageDraw, ImageFont)
    data["status"] = "ingested"
    data["ingested_at"] = now_iso()
    data["candidates"] = candidates
    data["contact_sheet"] = str(contact)
    write_json(batch / "batch.json", data)

    print(f"Batch: {batch}")
    for item in candidates:
        print(f"  {item['variant'].upper()}: {item['working']}")
    print(f"  Contact sheet: {contact}")
    print("")
    print("Open the chosen working.png in Aseprite, clean it, save the .aseprite source,")
    print("export the cleaned PNG, then run `sprite_forge.py finish --pick a|b`.")
    if args.open:
        open_target(batch_candidates)
    return 0


def command_finish(args: argparse.Namespace) -> int:
    root = find_root(Path(args.project))
    batch = latest_batch(root, args.batch)
    data = load_json(batch / "batch.json")
    if data.get("status") not in {"ingested", "finished"}:
        raise SystemExit(f"Batch has not been ingested yet: {data.get('status')}")
    picked = args.pick.lower()
    candidate_dir = root / "art" / "candidates" / batch.name / picked
    if args.source:
        source = Path(args.source)
        if not source.is_absolute():
            source = (root / source).resolve()
    else:
        source = candidate_dir / "working.png"
    if not source.is_file():
        raise SystemExit(f"Cleaned source not found: {source}")

    Image, _, _ = load_pillow()
    with Image.open(source) as image:
        actual = image.size
    expected = tuple(data["size"])
    if actual != expected:
        raise SystemExit(f"Cleaned source is {actual}, expected {expected}. Resize before finishing.")

    staged = root / "art" / "final" / f"{data['asset_id']}.png"
    staged.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, staged)
    aseprite = source.with_suffix(".aseprite")
    if aseprite.is_file():
        shutil.copy2(aseprite, staged.with_suffix(".aseprite"))
    data["status"] = "finished"
    data["picked_variant"] = picked
    data["finished_at"] = now_iso()
    data["staged"] = str(staged)
    write_json(batch / "batch.json", data)

    print(f"Staged: {staged}")
    if args.install:
        destination = Path(args.dest or data["destination"])
        if not destination.is_absolute():
            destination = (root / destination).resolve()
        destination.parent.mkdir(parents=True, exist_ok=True)
        if destination.exists():
            backup = root / "art" / "backups" / f"{datetime.now().strftime('%Y%m%d-%H%M%S')}_{destination.name}"
            backup.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(destination, backup)
            print(f"Backup: {backup}")
        shutil.copy2(staged, destination)
        if aseprite.is_file():
            source_dest = destination.with_suffix(".aseprite")
            if source_dest.exists():
                source_backup = root / "art" / "backups" / f"{datetime.now().strftime('%Y%m%d-%H%M%S')}_{source_dest.name}"
                shutil.copy2(source_dest, source_backup)
            shutil.copy2(aseprite, source_dest)
            print(f"Source installed: {source_dest}")
        else:
            print("Warning: no .aseprite source was found beside the cleaned PNG.")
        data["installed"] = str(destination)
        write_json(batch / "batch.json", data)
        print(f"Installed: {destination}")

    if args.test:
        test = subprocess.run(
            ["./run.sh", "--headless", "res://tests/test_runner.tscn"],
            cwd=root,
            text=True,
        )
        if test.returncode != 0:
            return test.returncode
    elif not args.install:
        print("Next: inspect in Godot, then rerun with `--install --test` when approved.")
    return 0


def command_status(args: argparse.Namespace) -> int:
    root = find_root(Path(args.project))
    batch = latest_batch(root, args.batch)
    data = load_json(batch / "batch.json")
    print(json.dumps({
        "batch": str(batch),
        "status": data.get("status"),
        "asset_id": data.get("asset_id"),
        "size": data.get("size"),
        "destination": data.get("destination"),
        "candidates": [
            {"variant": item.get("variant"), "working": item.get("working")}
            for item in data.get("candidates", [])
        ],
    }, indent=2))
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    start = sub.add_parser("start", help="Create a batch and short Gemini prompts")
    start.add_argument("asset", help="asset or asset:tier, for example tower_bramble:3")
    start.add_argument("--project", default=".", help="Godot project root or a child directory")
    start.add_argument("--subject", help="human description used in prompts")
    start.add_argument("--game-name", help="name used in prompts")
    start.add_argument("--size", help="target WxH; built-in sizes are used when possible")
    start.add_argument("--anchor", help="optional X,Y anchor recorded for later alignment")
    start.add_argument("--dest", help="destination PNG path relative to the project")
    start.add_argument("--variants", type=int, default=2, choices=range(1, 9))
    start.add_argument("--gemini-skill", help="Gemini skill handle, for example ember-fang-sprite-forge")
    start.add_argument("--open", action="store_true", help="open Gemini after copying the prompt")
    start.set_defaults(func=command_start)

    ingest = sub.add_parser("ingest", help="Clean and normalize new downloads")
    ingest.add_argument("--project", default=".")
    ingest.add_argument("--batch")
    ingest.add_argument("--incoming")
    ingest.add_argument("--open", action="store_true", help="open the candidate folder")
    ingest.add_argument("--no-sparkle-clean", action="store_true")
    ingest.set_defaults(func=command_ingest)

    finish = sub.add_parser("finish", help="Stage or install the chosen candidate")
    finish.add_argument("--project", default=".")
    finish.add_argument("--batch")
    finish.add_argument("--pick", required=True, choices=["a", "b", "c", "d", "e", "f", "g", "h"])
    finish.add_argument("--source", help="cleaned PNG; defaults to the candidate's working.png")
    finish.add_argument("--dest", help="override the destination remembered in batch.json")
    finish.add_argument("--install", action="store_true", help="copy into the project after backup")
    finish.add_argument("--test", action="store_true", help="run the Godot test runner")
    finish.set_defaults(func=command_finish)

    status = sub.add_parser("status", help="Show the latest batch")
    status.add_argument("--project", default=".")
    status.add_argument("--batch")
    status.set_defaults(func=command_status)
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
