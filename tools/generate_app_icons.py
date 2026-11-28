"""Rebuild FixMyArea's original pin/house/check branding (requires Pillow)."""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024


def logo(transparent=False):
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    if not transparent:
        for y in range(SIZE):
            t = y / SIZE
            color = tuple(round(a + (b - a) * t) for a, b in
                          zip((64, 123, 255), (35, 78, 184)))
            draw.line((0, y, SIZE, y), fill=color)
    # Broad, memorable map pin. Everything stays within adaptive-icon safe bounds.
    draw.ellipse((278, 210, 746, 678), fill="white")
    draw.polygon([(301, 545), (723, 545), (512, 827)], fill="white")
    draw.rounded_rectangle((375, 414, 649, 594), radius=19, fill="#407BFF")
    draw.polygon([(348, 428), (512, 296), (676, 428)], fill="#407BFF")
    draw.rounded_rectangle((482, 482, 542, 594), radius=7, fill="white")
    draw.rounded_rectangle((410, 451, 452, 493), radius=7, fill="white")
    draw.rounded_rectangle((572, 451, 614, 493), radius=7, fill="white")
    draw.ellipse((623, 601, 813, 791), fill="#2453B5")
    draw.ellipse((638, 616, 798, 776), fill="#65E0BB")
    draw.line([(677, 694), (707, 723), (759, 667)],
              fill="#123C52", width=18, joint="curve")
    for x, y in [(677, 694), (759, 667)]:
        draw.ellipse((x - 9, y - 9, x + 9, y + 9), fill="#123C52")
    return image


def save(image, relative, size):
    path = ROOT / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.Resampling.LANCZOS).save(path)


master = logo().convert("RGB")
foreground = logo(transparent=True)
save(master, "assets/images/app_logo.png", 512)
for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96,
                      "xxhdpi": 144, "xxxhdpi": 192}.items():
    save(master, f"android/app/src/main/res/mipmap-{density}/ic_launcher.png", size)
save(foreground, "android/app/src/main/res/drawable-nodpi/ic_launcher_foreground.png", 432)
save(master, "android/app/src/main/res/drawable-nodpi/app_logo.png", 192)
for size in [192, 512]:
    save(master, f"web/icons/Icon-{size}.png", size)
    save(master, f"web/icons/Icon-maskable-{size}.png", size)
save(master, "web/favicon.png", 48)
ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for entry in json.loads((ios / "Contents.json").read_text())["images"]:
    size = round(float(entry["size"].split("x")[0]) *
                 float(entry["scale"].removesuffix("x")))
    save(master, str((ios / entry["filename"]).relative_to(ROOT)), size)
print("Generated Android, iOS, web, and in-app icons.")
