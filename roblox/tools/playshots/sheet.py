"""Общий лист: sheet.py <папка> <файл> [колонок=2] <кадр[=подпись]>…"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def main():
    folder, out, rest = Path(sys.argv[1]), sys.argv[2], sys.argv[3:]
    columns = 2
    if rest and rest[0].isdigit():
        columns, rest = int(rest[0]), rest[1:]
    shots = [r.split("=", 1) for r in rest]
    images = [Image.open(folder / f"{s[0]}.png").convert("RGB") for s in shots]
    w, h = images[0].width * 3 // 4, images[0].height * 3 // 4
    bar = 30
    own = folder / "font.ttf"
    font = ImageFont.truetype(str(own), 17) if own.is_file() else ImageFont.load_default()
    rows = (len(images) + columns - 1) // columns
    sheet = Image.new("RGB", (w * columns, (h + bar) * rows), (24, 22, 28))
    draw = ImageDraw.Draw(sheet)
    for i, (shot, image) in enumerate(zip(shots, images)):
        x, y = w * (i % columns), (h + bar) * (i // columns)
        sheet.paste(image.resize((w, h), Image.LANCZOS), (x, y + bar))
        draw.text((x + 8, y + 5), shot[-1], fill=(240, 232, 212), font=font)
    sheet.save(folder / out if "/" not in out else out)


main()
