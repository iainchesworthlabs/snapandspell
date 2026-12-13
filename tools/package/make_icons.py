# SPDX-License-Identifier: GPL-3.0-or-later
"""Write every application icon from the three vector masters in assets/icon.

    python tools/package/make_icons.py

Needs Pillow (`pip install pillow`) and a Chromium browser, Edge or Chrome, to read
the SVG (set BROWSER to its path when it is not found). The results are committed,
so only a person who changes a master runs it; no build runs it.

The masters, all 1024 x 1024 and from docs/design/lagoon/icon (DESIGN.md, section 12):

    icon.svg                     Pip on the lagoon, square, every pixel opaque
    icon-android-foreground.svg  Pip alone, inside an adaptive icon's safe zone
    icon-macos.svg               the rounded tile with the margin macOS icons have

What it writes:

    assets/icon/app-1024.png     the square picture
    assets/icon/app.png, app-256.png, app-64.png, app.ico
                                 rounded corners, for the window, Linux, Windows,
                                 the installer, the web page and the website
    assets/icon/web-192.png, web-512.png
                                 the web manifest's rounded icons
    assets/icon/web-maskable-512.png
                                 square, Pip inside the safe zone, for a launcher
                                 that cuts its own shape
    docs/assets/img/icon.png     the product website's icon
    libs/platforms/ios/.../AppIcon-1024.png
                                 square, no alpha channel (App Store Connect refuses one)
    libs/platforms/macos/packaging/AppIcon.icns
    libs/platforms/android/.../ic_launcher_foreground.png
                                 432 pixels, which is 108 dp at the highest density; the
                                 background is the colour sns_icon_background
    assets/store/play-icon-512.png, play-feature-graphic.png
                                 the two pictures Google Play's listing asks for
"""

import io
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ICONS = ROOT / "assets/icon"
STORE = ROOT / "assets/store"
IOS_ICON = ROOT / "libs/platforms/ios/packaging/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
MACOS_ICNS = ROOT / "libs/platforms/macos/packaging/AppIcon.icns"
ANDROID_FOREGROUND = (
    ROOT / "libs/platforms/android/packaging/package-source/res/mipmap-xxxhdpi/ic_launcher_foreground.png"
)
SITE_ICON = ROOT / "docs/assets/img/icon.png"
FONT = ROOT / "assets/fonts"

SIDE = 1024
CORNER = 0.22  # of the side: the rounding of the desktop and web icons
ICO_SIDES = (16, 20, 24, 32, 40, 48, 64, 128, 256)
# The .icns chunk types that hold a PNG, by the side of the picture.
ICNS_CHUNKS = (
    ("icp4", 16), ("icp5", 32), ("icp6", 64), ("ic07", 128), ("ic08", 256),
    ("ic09", 512), ("ic10", 1024), ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512),
)

BROWSERS = (
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
)


def browser() -> str:
    if os.environ.get("BROWSER"):
        return os.environ["BROWSER"]
    for path in BROWSERS:
        if os.path.exists(path):
            return path
    for name in ("msedge", "chromium", "chromium-browser", "google-chrome"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("make_icons.py: no Chromium browser found; set BROWSER")


def render(html: str, width: int, height: int) -> Image.Image:
    """A page of the given size, as a picture with its transparency."""
    exe = browser()
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page = Path(tmp) / "page.html"
        page.write_text(
            "<!doctype html><meta charset='utf-8'><style>html,body{margin:0;padding:0;"
            "background:transparent;overflow:hidden}img{display:block}</style>" + html,
            encoding="utf-8",
        )
        shot = Path(tmp) / "shot.png"
        for _attempt in range(3):
            # The window is larger than the picture (a headless browser keeps some of the
            # height for itself); the page sits at the top left and the rest is cut off.
            subprocess.run(
                [exe, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                 f"--user-data-dir={tmp}/profile", "--force-device-scale-factor=1",
                 "--default-background-color=00000000", f"--window-size={max(width, 500) + 40},{height + 200}",
                 "--virtual-time-budget=3000", f"--screenshot={shot}", page.as_uri()],
                capture_output=True, timeout=90, check=False,
            )
            if shot.exists() and shot.stat().st_size:
                with Image.open(shot) as picture:
                    return picture.convert("RGBA").crop((0, 0, width, height))
    sys.exit(f"make_icons.py: {exe} made no picture")


def master(name: str) -> Image.Image:
    source = ICONS / name
    return render(f"<img src='{source.as_uri()}' width='{SIDE}' height='{SIDE}'>", SIDE, SIDE)


def scaled(picture: Image.Image, side: int) -> Image.Image:
    # Resampled with the colour multiplied by the alpha, so a transparent edge does not darken.
    return picture.convert("RGBa").resize((side, side), Image.Resampling.LANCZOS).convert("RGBA")


def rounded(picture: Image.Image) -> Image.Image:
    over = 4
    mask = Image.new("L", (SIDE * over, SIDE * over), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, SIDE * over - 1, SIDE * over - 1), SIDE * over * CORNER, fill=255)
    out = picture.copy()
    out.putalpha(mask.resize((SIDE, SIDE), Image.Resampling.LANCZOS))
    return out


def save(picture: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    picture.save(path, optimize=True)
    print(f"{path.relative_to(ROOT).as_posix()}: {picture.width}x{picture.height} {picture.mode}")


def write_icns(tile: Image.Image) -> None:
    body = b""
    for kind, side in ICNS_CHUNKS:
        data = io.BytesIO()
        scaled(tile, side).save(data, format="PNG", optimize=True)
        body += kind.encode("ascii") + struct.pack(">I", 8 + data.tell()) + data.getvalue()
    MACOS_ICNS.write_bytes(b"icns" + struct.pack(">I", 8 + len(body)) + body)
    print(f"{MACOS_ICNS.relative_to(ROOT).as_posix()}: {MACOS_ICNS.stat().st_size} bytes")


def maskable(foreground: Image.Image) -> Image.Image:
    """The lagoon, edge to edge, with the foreground's Pip: the gradient is icon.svg's."""
    sea = render(
        f"<div style='width:{SIDE}px;height:{SIDE}px;background:linear-gradient(#149AA6,#0B5568)'></div>",
        SIDE, SIDE,
    )
    sea.alpha_composite(foreground)
    return sea.convert("RGB")


def feature_graphic(foreground: Image.Image, work: Path) -> Image.Image:
    """Google Play's 1024 x 500 banner: Pip and the name."""
    pip = work / "pip.png"
    foreground.crop((128, 128, 896, 896)).save(pip)
    html = (
        f"<style>@font-face{{font-family:Fredoka;font-weight:700;src:url('{(FONT / 'Fredoka-Bold.ttf').as_uri()}')}}"
        "</style>"
        "<div style='width:1024px;height:500px;background:linear-gradient(#149AA6,#0B5568);display:flex;"
        "align-items:center;font-family:Fredoka;font-weight:700;color:#fff'>"
        f"<img src='{pip.as_uri()}' width='440' height='440' style='margin-left:60px'>"
        "<div style='margin-left:40px;font-size:104px;line-height:1.05;text-shadow:0 6px 0 rgba(4,36,46,.35)'>"
        "Snap and<br>Spell</div></div>"
    )
    return render(html, 1024, 500).convert("RGB")


def main() -> int:
    square = master("icon.svg")
    foreground = master("icon-android-foreground.svg")
    tile = master("icon-macos.svg")
    desktop = rounded(square)
    mask_safe = maskable(foreground)

    save(square.convert("RGB"), ICONS / "app-1024.png")
    save(scaled(desktop, 512), ICONS / "app.png")
    save(scaled(desktop, 256), ICONS / "app-256.png")
    save(scaled(desktop, 64), ICONS / "app-64.png")
    frames = [scaled(desktop, side) for side in ICO_SIDES]
    frames[-1].save(ICONS / "app.ico", format="ICO", sizes=[(s, s) for s in ICO_SIDES], append_images=frames[:-1])
    print(f"assets/icon/app.ico: {', '.join(map(str, ICO_SIDES))}")
    save(scaled(desktop, 192), ICONS / "web-192.png")
    save(scaled(desktop, 512), ICONS / "web-512.png")
    save(mask_safe.resize((512, 512), Image.Resampling.LANCZOS), ICONS / "web-maskable-512.png")
    save(scaled(desktop, 512), SITE_ICON)

    save(square.convert("RGB"), IOS_ICON)
    write_icns(tile)
    save(scaled(foreground, 432), ANDROID_FOREGROUND)

    # Play's icon is a full square with an alpha channel; the store cuts the corners itself.
    save(scaled(square, 512), STORE / "play-icon-512.png")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work:
        save(feature_graphic(foreground, Path(work)), STORE / "play-feature-graphic.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
