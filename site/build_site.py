# template.html + ekran görüntüleri -> tek dosya index.html (resimler gömülü)
import base64, io, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(HERE, "..", "mentality_fit")
SHOTS = os.path.join(APP, "ekran")


def b64(path, width=540, fmt="JPEG"):
    im = Image.open(path)
    if fmt == "JPEG":
        im = im.convert("RGB")
    if im.width > width:
        im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, fmt, quality=82, optimize=True)
    mime = "image/jpeg" if fmt == "JPEG" else "image/png"
    return f"data:{mime};base64," + base64.b64encode(buf.getvalue()).decode()


def shot(name, width=540):
    return b64(os.path.join(SHOTS, name), width)


gallery = [
    ("v3_home.png", "Antrenman"),
    ("v2_hareket.png", "Hareket sayfası"),
    ("v3_birlikte.png", "Birlikte yapalım"),
    ("v3_tanisalim.png", "Sizi biraz tanıyalım"),
    ("v3_oneriler.png", "Bugün bunları yap"),
    ("v5_widget.png", "Ana ekran widget'ı"),
    ("v2_kilitli_sekme.png", "Yakında gelecekler"),
]
gallery_html = "\n".join(
    f'      <figure><img src="{shot(f, 460)}" alt="{c} ekranı" loading="lazy"><figcaption>{c}</figcaption></figure>'
    for f, c in gallery
)

squad = ["Erdem Akçay", "Ekber Alp Balcı", "Miraç Özer", "Muhammed Okbi"]


def initials(name):
    parts = name.split()
    return (parts[0][0] + parts[-1][0]).upper()


squad_html = "\n".join(
    f'        <div class="player"><div class="avatar" aria-hidden="true">{initials(n)}</div>'
    f"<h3>{n}</h3><p>Ekip üyesi</p></div>"
    for n in squad
)

apk = os.path.join(HERE, "mentality_fit.apk")
size = f"{os.path.getsize(apk) / 1024 / 1024:.0f} MB" if os.path.exists(apk) else "APK"

html = open(os.path.join(HERE, "template.html"), encoding="utf-8-sig").read()
html = (
    html.replace("{{LOGO}}", b64(os.path.join(APP, "assets", "logo.png"), 128, "PNG"))
    .replace("{{IMG_HOME}}", shot("v4_logo_ana.png", 600))
    .replace("{{IMG_EXERCISE}}", shot("v2_hareket.png"))
    .replace("{{IMG_CAMERA}}", shot("v3_birlikte.png"))
    .replace("{{IMG_PLAN}}", shot("v3_oneriler.png"))
    .replace("{{IMG_WIDGET}}", shot("v5_widget.png"))
    .replace("{{GALLERY}}", gallery_html)
    .replace("{{SQUAD}}", squad_html)
    .replace("{{APK_SIZE}}", size)
    .replace("{{APK_LINK}}", sys.argv[1] if len(sys.argv) > 1 else "")
)
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8").write(html)
print("index.html", round(len(html) / 1024), "KB, apk", size)

