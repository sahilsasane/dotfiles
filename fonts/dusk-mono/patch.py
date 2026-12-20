import argparse
import json
import re
import shutil
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from copy import deepcopy
from pathlib import Path

import build
from fontTools.ttLib import TTFont

PATCHER_ARGUMENTS = ("--complete", "--careful", "--no-progressbars", "--quiet")
UNCHANGED_TABLES = ("GSUB", "GPOS", "GDEF", "cvt ", "fpgm", "prep", "gasp", "name")
ICON_SAMPLE = (0xE0B0, 0xE0A0, 0xE5FA, 0xF179, 0xF015, 0xF0262, 0xF0085, 0xF313)


def run_patcher(patcher_root, source, destination):
    command = [
        "fontforge",
        "-script",
        str(patcher_root / "font-patcher"),
        *PATCHER_ARGUMENTS,
        "--outputdir",
        str(destination),
        str(source),
    ]
    subprocess.run(
        command,
        cwd=patcher_root,
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    produced = sorted(destination.glob("*.ttf"))
    if len(produced) != 1:
        raise ValueError(f"{source.name}: patcher produced {len(produced)} fonts")
    return produced[0]


def graft(base_path, patched_path, output):
    base, patched = TTFont(base_path), TTFont(patched_path)
    base_cmap, patched_cmap = base.getBestCmap(), patched.getBestCmap()
    added = {cp: name for cp, name in patched_cmap.items() if cp not in base_cmap}
    order = list(base.getGlyphOrder())
    taken = set(order)
    renamed = {}
    glyf = base["glyf"]

    def copy(name):
        if name in renamed:
            return renamed[name]
        new = f"nf.{name}"
        if new in taken:
            raise ValueError(f"{base_path.name}: glyph name clash {new}")
        taken.add(new)
        renamed[name] = new
        glyph = deepcopy(patched["glyf"][name])
        if glyph.isComposite():
            for component in glyph.components:
                component.glyphName = copy(component.glyphName)
        glyf[new] = glyph
        base["hmtx"].metrics[new] = patched["hmtx"].metrics[name]
        order.append(new)
        return new

    targets = {cp: copy(name) for cp, name in sorted(added.items())}
    base.setGlyphOrder(order)
    for table in base["cmap"].tables:
        for cp, name in targets.items():
            if table.format == 4 and cp > 0xFFFF:
                continue
            table.cmap[cp] = name
    ranges = base["OS/2"]
    before = set(ranges.getUnicodeRanges())
    ranges.recalcUnicodeRanges(base)
    ranges.setUnicodeRanges(before | set(ranges.getUnicodeRanges()))
    base.save(output)
    base.close()
    patched.close()
    return len(added), len(renamed)


def verify(base_path, output):
    original, result = TTFont(base_path), TTFont(output)
    for tag in UNCHANGED_TABLES:
        if original.reader[tag] != result.reader[tag]:
            raise AssertionError(f"{output.name}: {tag} changed")
    original_outlines, result_outlines = (
        build.outlines(original),
        build.outlines(result),
    )
    for name in original.getGlyphOrder():
        if original_outlines[name] != result_outlines[name]:
            raise AssertionError(f"{output.name}: original glyph {name} changed")
    base_cmap, result_cmap = original.getBestCmap(), result.getBestCmap()
    for cp, name in base_cmap.items():
        if result_cmap.get(cp) != name:
            raise AssertionError(f"{output.name}: mapping for U+{cp:04X} changed")
    for old, new in zip(original["cmap"].tables, result["cmap"].tables):
        for cp, name in old.cmap.items():
            if new.cmap.get(cp) != name:
                raise AssertionError(f"{output.name}: cmap subtable mapping changed")
    advance = original["hmtx"].metrics[base_cmap[ord("a")]][0]
    added = [cp for cp in result_cmap if cp not in base_cmap]
    for cp in added:
        if result["hmtx"].metrics[result_cmap[cp]][0] != advance:
            raise AssertionError(f"{output.name}: U+{cp:04X} does not advance one cell")
    missing = [cp for cp in ICON_SAMPLE if cp not in result_cmap]
    if missing:
        raise AssertionError(
            f"{output.name}: missing icons {[hex(c) for c in missing]}"
        )
    base_font, result_font = build.hbfont(base_path), build.hbfont(output)
    base_order, result_order = original.getGlyphOrder(), result.getGlyphOrder()
    cases = (
        [chr(cp) for cp in sorted(base_cmap)]
        + list(build.EXAMPLES)
        + list(build.ASCII_PAIRS)
    )
    features = {"calt": True}
    for language in build.LANGUAGES:
        for text in cases:
            expected = build.shape(base_font, base_order, text, features, language)
            actual = build.shape(result_font, result_order, text, features, language)
            if expected != actual:
                raise AssertionError(
                    f"{output.name}: shaping changed {language=} {text!r}"
                )
    icon_text = "".join(chr(cp) for cp in ICON_SAMPLE)
    shaped = build.shape(result_font, result_order, icon_text, features, None)
    if len(shaped) != len(ICON_SAMPLE) or any(
        g[0] == ".notdef" or g[2] != advance for g in shaped
    ):
        raise AssertionError(f"{output.name}: icon shaping failed {shaped}")
    summary = {
        "output": output.name,
        "base_sha256": build.sha(base_path),
        "sha256": build.sha(output),
        "added_codepoints": len(added),
        "added_glyphs": len(result_order) - len(original.getGlyphOrder()),
        "original_glyphs_unchanged": len(original.getGlyphOrder()),
        "shaping_cases": len(cases) * len(build.LANGUAGES),
        "mismatches": 0,
        "advance": advance,
    }
    original.close()
    result.close()
    return summary


def patch_face(patcher_root, base_path, destination):
    with tempfile.TemporaryDirectory() as scratch:
        patched = run_patcher(patcher_root, base_path, Path(scratch))
        output = destination / base_path.name
        graft(base_path, patched, output)
    return verify(base_path, output)


def patcher_details(patcher_root):
    text = (patcher_root / "font-patcher").read_text()
    version = re.search(r'^script_version = "([^"]+)"', text, re.MULTILINE)
    commit = subprocess.check_output(
        ["git", "-C", str(patcher_root), "rev-parse", "HEAD"], text=True
    ).strip()
    tag = subprocess.check_output(
        ["git", "-C", str(patcher_root), "describe", "--tags", "--exact-match"],
        text=True,
    ).strip()
    return {
        "tag": tag,
        "commit": commit,
        "patcher_script_version": version.group(1) if version else None,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--patcher-root", type=Path, required=True)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--jobs", type=int, default=4)
    args = parser.parse_args()
    patcher_root = args.patcher_root.resolve()
    source, destination = args.input.resolve(), args.output.resolve()
    if shutil.which("fontforge") is None:
        raise SystemExit("fontforge is required")
    faces = sorted(source.glob("DuskMono-*.ttf"))
    if len(faces) != 16:
        raise ValueError(f"Expected 16 built faces, found {len(faces)}")
    destination.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = []
        for summary in pool.map(
            lambda face: patch_face(patcher_root, face, destination), faces
        ):
            results.append(summary)
            print(
                f"PASS {summary['output']} (+{summary['added_codepoints']} icons)",
                flush=True,
            )
    report = json.loads((source / "manifest.json").read_text())
    report["nerd_fonts"] = {
        **patcher_details(patcher_root),
        "source": "https://github.com/ryanoasis/nerd-fonts",
        "arguments": list(PATCHER_ARGUMENTS),
        "method": "patch a copy with font-patcher, then graft only the added glyphs, "
        "cmap entries and Unicode range bits onto the verified build",
        "faces": results,
    }
    shutil.copy2(source / "OFL.txt", destination / "OFL.txt")
    (destination / "manifest.json").write_text(json.dumps(report, indent=2) + "\n")
    total = sum(f["shaping_cases"] for f in results)
    print(
        f"Validated {total:,} shaping cases; manifest: {destination / 'manifest.json'}",
        flush=True,
    )


if __name__ == "__main__":
    main()
