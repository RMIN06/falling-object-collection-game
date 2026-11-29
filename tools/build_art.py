"""Convert the supplied artwork to the game's 16-color DOS data file."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps


DOCS = Path(__file__).resolve().parents[1] / "docs"
PALETTE = [
    (0, 0, 0), (0, 0, 170), (0, 170, 0), (0, 170, 170),
    (170, 0, 0), (170, 0, 170), (170, 85, 0), (170, 170, 170),
    (85, 85, 85), (85, 85, 255), (85, 255, 85), (85, 255, 255),
    (255, 85, 85), (255, 85, 255), (255, 255, 85), (255, 255, 255),
]


def index_pixels(image, transparent=False, emphasize_green=False):
    result = bytearray()
    for red, green, blue, alpha in image.convert("RGBA").get_flattened_data():
        if transparent and alpha < 128:
            result.append(255)
        elif emphasize_green and green > red * 1.08 and green > blue * 1.3:
            result.append(10 if green > 180 else 2 if green > 70 else 0)
        else:
            result.append(min(range(16), key=lambda i: (
                (red - PALETTE[i][0]) ** 2 + (green - PALETTE[i][1]) ** 2
                + (blue - PALETTE[i][2]) ** 2
            )))
    return result


def cutout(filename):
    image = Image.open(DOCS / filename).convert("RGBA")
    pixels = image.load()
    # White and light gray belong to the supplied paper/checker backgrounds.
    # Their colors also occur inside the artwork, so only clear connected edges.
    width, height = image.size
    pending = [(x, y) for x in range(width) for y in (0, height - 1)]
    pending += [(x, y) for y in range(height) for x in (0, width - 1)]
    while pending:
        x, y = pending.pop()
        if 0 <= x < width and 0 <= y < height:
            r, g, b, alpha = pixels[x, y]
            if alpha and min(r, g, b) > 175 and max(r, g, b) - min(r, g, b) < 20:
                pixels[x, y] = (r, g, b, 0)
                pending.extend(((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
    return image.crop(image.getbbox())


def make_sprite(filename):
    artwork = cutout(filename)
    artwork.thumbnail((10, 20), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (12, 24))
    canvas.paste(artwork, ((12 - artwork.width) // 2, (24 - artwork.height) // 2))
    colors = index_pixels(canvas, transparent=True, emphasize_green=filename == "bucket.png")
    if filename in ("bomb.jpg", "bucket.png"):
        alpha = canvas.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
        outline = alpha.filter(ImageFilter.MaxFilter(3))
        color = 7 if filename == "bomb.jpg" else 10
        for i, value in enumerate(outline.get_flattened_data()):
            if value and colors[i] == 255:
                colors[i] = color
    return colors


def make_backgrounds():
    with Image.open(DOCS / "playfield-background.jpg") as source:
        field = ImageOps.fit(source.convert("RGB"), (160, 100), Image.Resampling.LANCZOS)
    ImageDraw.Draw(field).rectangle((0, 0, 159, 7), fill=PALETTE[0])

    menu = field.copy()
    draw = ImageDraw.Draw(menu)
    draw.rectangle((0, 0, 159, 7), fill=PALETTE[2])
    draw.rectangle((12, 21, 147, 84), fill=PALETTE[0], outline=PALETTE[6], width=2)
    ribbon = cutout("title-background.jpg")
    ribbon.thumbnail((120, 29), Image.Resampling.LANCZOS)
    menu.paste(ribbon, ((160 - ribbon.width) // 2, 10), ribbon)
    return index_pixels(menu, emphasize_green=True), index_pixels(field, emphasize_green=True)


def make_font():
    font = ImageFont.load_default(size=9)
    data = bytearray()
    for character in range(32, 127):
        canvas = Image.new("L", (8, 8))
        ImageDraw.Draw(canvas).text((1, -2), chr(character), font=font, fill=255)
        for y in range(8):
            bits = 0
            for x in range(8):
                bits = (bits << 1) | (canvas.getpixel((x, y)) >= 100)
            data.append(bits)
    return data


def main():
    menu, field = make_backgrounds()
    objects = ["coin-small.jpg", "coin-gold.jpg", "diamond.jpg", "bomb.jpg", "bucket.png"]
    sprites = b"".join(make_sprite(name) for name in objects)
    (DOCS / "COINART.DAT").write_bytes(menu + field + sprites + make_font())


if __name__ == "__main__":
    main()
