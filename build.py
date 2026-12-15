#!/usr/bin/env python3
"""Build every widget in widgets/ into build/<name>.plasmoid.

Icy widgets share code from common/: a widget that has
contents/config/general.xml gets the shared QML files copied into
contents/ui/ and its main.xml composed from common/config/appearance.xml
plus its own general.xml. Glass Dashboard is self-contained and is copied as is.

Usage: python3 build.py [widget-name ...]   (no names = build all)
"""
import json
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
COMMON = ROOT / "common"
WIDGETS = ROOT / "widgets"
OUT = ROOT / "build"
STAGE = OUT / "stage"

HEADER = """<?xml version="1.0" encoding="UTF-8"?>
<kcfg xmlns="http://www.kde.org/standards/kcfg/1.0"
      xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
      xsi:schemaLocation="http://www.kde.org/standards/kcfg/1.0 http://www.kde.org/standards/kcfg/1.0/kcfg.xsd">
  <kcfgfile name=""/>
"""


def build(widget: Path) -> Path:
    meta = json.loads((widget / "metadata.json").read_text())
    stage = STAGE / widget.name
    if stage.exists():
        shutil.rmtree(stage)
    shutil.copytree(widget, stage, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))

    general = stage / "contents" / "config" / "general.xml"
    if general.exists():
        appearance = (COMMON / "config" / "appearance.xml").read_text()
        (stage / "contents" / "config" / "main.xml").write_text(
            HEADER + general.read_text() + appearance + "</kcfg>\n")
        general.unlink()
        for f in sorted((COMMON / "ui").glob("*.qml")) + sorted((COMMON / "ui").glob("*.js")):
            shutil.copy(f, stage / "contents" / "ui" / f.name)

    OUT.mkdir(exist_ok=True)
    target = OUT / f"{widget.name}.plasmoid"
    target.unlink(missing_ok=True)
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(stage.rglob("*")):
            if f.is_file():
                z.write(f, f.relative_to(stage))
    print(f"built {target.relative_to(ROOT)}  ({meta['KPlugin']['Id']} v{meta['KPlugin']['Version']})")
    return target


def main():
    names = sys.argv[1:]
    widgets = sorted(p for p in WIDGETS.iterdir() if (p / "metadata.json").exists())
    if names:
        widgets = [w for w in widgets if w.name in names]
    for w in widgets:
        build(w)


if __name__ == "__main__":
    main()
