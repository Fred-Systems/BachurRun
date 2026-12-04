import os

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def make(name, line1, line2, accent):
    img = Image.new("RGBA", (512, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((4, 4, 508, 124), radius=18, fill=(10, 26, 48, 235), outline=accent, width=6)
    f1 = ImageFont.truetype(FONT, 54)
    f2 = ImageFont.truetype(FONT, 30)
    b1 = d.textbbox((0, 0), line1, font=f1)
    b2 = d.textbbox((0, 0), line2, font=f2)
    d.text(((512 - (b1[2] - b1[0])) / 2, 12), line1, font=f1, fill=accent)
    d.text(((512 - (b2[2] - b2[0])) / 2, 78), line2, font=f2, fill=(245, 240, 220, 255))
    img.save(os.path.join(OUT, name), optimize=True)


make("hebrew_sign.png", "ברוך הבא", "BACHUR RUN", (255, 205, 90, 255))
make("tank_sign.png", "מיצווה טאנק", "MITZVAH TANK", (255, 220, 120, 255))
make("bus_sign.png", "אוטובוס", "BACHUR EXPRESS", (255, 215, 100, 255))
print("generated hebrew signage")
