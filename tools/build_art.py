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


def index_pixels(image, transparent=False):
    result = bytearray()
    for red, green, blue, alpha in image.convert("RGBA").get_flattened_data():
        if transparent and alpha < 128:
            result.append(255)
        else:
            result.append(min(range(16), key=lambda i: (
                (red - PALETTE[i][0]) ** 2 + (green - PALETTE[i][1]) ** 2
                + (blue - PALETTE[i][2]) ** 2
            )))
    return result


def cutout(filename):
    image = Image.open(DOCS / filename).convert("RGBA")
    if filename == "coin-small.jpg":
        # The gray checker and silver rim touch in this image. Mask the rim
        # as a circle so clearing the checker cannot eat into the coin.
        alpha = Image.new("L", image.size)
        bounds = (0.103, 0.098, 0.912, 0.909)
        box = tuple(round(fraction * edge) for fraction, edge in zip(bounds, image.size * 2))
        ImageDraw.Draw(alpha).ellipse(box, fill=255)
        image.putalpha(alpha)
        return image.crop(image.getbbox())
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
    if filename == "bucket.png":
        # Make the wide source art a little taller so it reads at game size.
        artwork = artwork.resize((20, 16), Image.Resampling.LANCZOS)
    else:
        artwork.thumbnail((22, 22), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (24, 24))
    canvas.paste(artwork, ((24 - artwork.width) // 2, (24 - artwork.height) // 2))
    colors = index_pixels(canvas, transparent=True)
    if filename == "bucket.png":
        alpha = canvas.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
        outline = alpha.filter(ImageFilter.MaxFilter(3)).get_flattened_data()
        shadow = alpha.filter(ImageFilter.MaxFilter(5)).get_flattened_data()
        for i, (red, green, blue, opacity) in enumerate(canvas.get_flattened_data()):
            if opacity >= 128:
                light = (red + 2 * green + blue) // 4
                colors[i] = 11 if light >= 90 else 3 if light >= 45 else 1
            elif outline[i]:
                colors[i] = 15
            elif shadow[i]:
                colors[i] = 0
    elif filename == "bomb.jpg":
        alpha = canvas.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
        outline = alpha.filter(ImageFilter.MaxFilter(3))
        for i, value in enumerate(outline.get_flattened_data()):
            if value and colors[i] == 255:
                colors[i] = 7
    return colors


def make_backgrounds():
    with Image.open(DOCS / "playfield-background.jpg") as source:
        jungle = ImageOps.fit(source.convert("RGB"), (320, 200), Image.Resampling.LANCZOS)
    field = jungle.copy()
    ImageDraw.Draw(field).rectangle((0, 0, 319, 15), fill=PALETTE[0])

    menu = jungle.copy()
    draw = ImageDraw.Draw(menu)
    draw.rounded_rectangle((24, 42, 295, 171), radius=6,
                           fill=PALETTE[0], outline=PALETTE[6], width=2)
    ribbon = cutout("title-background.jpg")
    ribbon.thumbnail((180, 61), Image.Resampling.LANCZOS)
    menu.paste(ribbon, ((320 - ribbon.width) // 2, 19), ribbon)
    return menu, field


def pack_background(image):
    # Ordered dithering keeps the fine textures and avoids large flat patches.
    bayer = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    pixels = bytearray()
    for i, (red, green, blue) in enumerate(image.get_flattened_data()):
        x, y = i % 320, i // 320
        # Keep the flat lawn smooth and use restrained dithering at the edges.
        if 78 <= red <= 140 and 110 <= green <= 177 and green > red * 1.13 and blue < green * 0.58:
            pixels.append(2)
            continue
        shift = (bayer[y % 4][x % 4] - 7.5) * 1.7 if red or green or blue else 0
        pixels.append(min(range(16), key=lambda color: (
            (red + shift - PALETTE[color][0]) ** 2
            + (green + shift - PALETTE[color][1]) ** 2
            + (blue + shift - PALETTE[color][2]) ** 2
        )))
    return bytes((first << 4) | second for first, second in zip(pixels[::2], pixels[1::2]))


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
    (DOCS / "COINART.DAT").write_bytes(sprites + make_font())
    (DOCS / "MENU.DAT").write_bytes(pack_background(menu))
    (DOCS / "FIELD.DAT").write_bytes(pack_background(field))


if __name__ == "__main__":
    main()
