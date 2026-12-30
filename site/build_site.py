"""template.html + ekran/ + yazitipi/ -> tek dosya index.html (her şey gömülü).

Kullanım: pip install segno && python3 site/build_site.py
"""
import base64
import os
import re
import urllib.parse

import segno

HERE = os.path.dirname(os.path.abspath(__file__))
APK_LINK = "https://github.com/Muhammedokbi/UygulamaSinavi/raw/main/site/mentality_fit.apk"

GALLERY = [
    ("antrenman", "Antrenman"),
    ("arama", "Anlatarak arama"),
    ("hareketler", "Ev ve salon hareketleri"),
    ("hareket", "3D hareket sayfası"),
    ("haftalik", "Haftalık liste"),
    ("bildirim", "Antrenman bildirimi"),
    ("sen", "Sen"),
    ("birlikte-mi", "Birlikte mi, tek başına mı?"),
    ("yemek", "Yemek"),
    ("tarifler", "Tarifler"),
    ("mutfagim", "Mutfağım"),
    ("koc", "MF Koç"),
    ("oyun-ejderha", "My Fit Arena"),
    ("oyun-dukkan", "Ejderha dükkanı"),
    ("oyun-zafer", "Maç sonu"),
    ("siralama", "Sıralama"),
    ("medya", "Medya"),
    ("medya-profil", "Profil"),
    ("mesajlar", "Mesajlar"),
    ("kamera", "Kamera"),
    ("buzdolabi", "Buzdolabı"),
    ("fis", "Market fişi"),
    ("ogretici", "Bölüm öğreticisi"),
    ("widgetlar", "Ana ekran widget'ları"),
    ("antrenman-karanlik", "Karanlık tema"),
]
SQUAD = ["Erdem Akçay", "Ekber Alp Balcı", "Miraç Özer", "Muhammed Okbi"]
TRAIN = ["Said", "Yiğit", "Devrim", "Eymen"]  # Antrenman, set ve hareketler
FOOD = ["Alperen", "Bilal", "Asım", "Emirhan"]  # Yemek sekmesi
CAM = ["Ömer", "Ozan", "Berat", "Zeynep"]  # Kamera bölümü
GAME = ["Miraç Ali", "Berk", "Kadir", "Bertuğ"]  # Oyun bölümü
# Her kadronun yaptığı bölümden üç ekran
TRIO = {
    "SQUAD": ("Uygulama kadrosunun yaptığı ekranlar", [("sen", "Sen"), ("koc", "MF Koç"), ("medya", "Medya")]),
    "SQUAD_TRAIN": ("Antrenman kadrosunun yaptığı ekranlar", [("hareket", "3D hareket"), ("hareket-hatalar", "Sık yapılan hatalar"), ("hareket-listesi", "Hareket listesi")]),
    "SQUAD_FOOD": ("Yemek sekmesi kadrosunun yaptığı ekranlar", [("yemek", "Keşfet"), ("tarifler", "Tarifler"), ("mutfagim", "Mutfağım")]),
    "SQUAD_CAM": ("Kamera kadrosunun yaptığı ekranlar", [("kamera", "Tabak tarama"), ("buzdolabi", "Buzdolabı"), ("fis", "Market fişi")]),
    "SQUAD_GAME": ("Oyun kadrosunun yaptığı ekranlar", [("oyun-ejderha", "Büyüyen ejderha"), ("oyun-dukkan", "Dükkan"), ("oyun-savas", "Savaş")]),
}
TR = "U+011E,U+011F,U+0130,U+0131,U+015E,U+015F"


def b64(*path):
    with open(os.path.join(HERE, *path), "rb") as f:
        return base64.b64encode(f.read()).decode()


def font(family, name, weight, style):
    def face(sub, rng):
        return (
            f'@font-face{{font-family:"{family}";font-weight:{weight};font-style:{style};font-display:swap;'
            f'src:url(data:font/woff2;base64,{b64("yazitipi", f"{name}-{sub}-{weight}-{style}.woff2")}) format("woff2"){rng}}}'
        )
    return face("latin", "") + "\n" + face("latin-ext", f";unicode-range:{TR}")


def logo(m, f):
    return (
        '<svg viewBox="0 118 512 276" aria-hidden="true">'
        f'<path fill="{m}" d="M6.0 387.3L71.5 124.7L133.3 124.7L170.5 230.9L260.7 124.7L322.5 124.7L235.2 227.0L145.0 333.2L106.3 225.1L65.9 387.3Z"/>'
        f'<path fill="{f}" d="M208.8 387.3L248.3 229.0L338.0 124.7L506.0 124.7L468.9 180.7L353.0 180.7L310.1 229.0L420.1 229.0L385.4 283.0L296.6 283.0L270.6 387.3Z"/></svg>'
    )


ICON = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><rect width="512" height="512" rx="112"/>'
    '<path d="M51.0 363.7L104.7 148.3L155.4 148.3L185.9 235.4L259.9 148.3L310.6 148.3L239.0 232.2L165.0 319.3L133.3 230.7L100.1 363.7Z" fill="#fff"/>'
    '<path d="M217.3 363.7L249.7 233.8L323.2 148.3L461.0 148.3L430.5 194.2L335.5 194.2L300.3 233.8L390.6 233.8L362.1 278.2L289.3 278.2L267.9 363.7Z" fill="#D30000"/></svg>'
)
DL = ('<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" '
      'stroke-linejoin="round" aria-hidden="true"><path d="M12 3v12m0 0-5-5m5 5 5-5M4 20h16"/></svg>')


def player(i, name):
    parts = name.split()
    first, last = " ".join(parts[:-1]), parts[-1]
    body, trim = (("#D30000", "#000"), ("#000", "#D30000"))[i % 2]
    return (
        '    <li><svg viewBox="0 0 200 190" aria-hidden="true">'
        f'<path fill="{body}" d="M66 8 28 24 4 74l34 18 12-20v112h100V72l12 20 34-18-24-50-38-16c-6 14-20 20-34 20S72 22 66 8z"/>'
        f'<path fill="{trim}" d="M4 74l34 18 5-9L9 64zM196 74l-34 18-5-9 34-19zM66 8c6 14 20 20 34 20s28-6 34-20l-8-3c-5 10-15 15-26 15S79 15 74 5z"/>'
        f'<text x="100" y="128" text-anchor="middle" fill="#fff" font-family="Kanit,sans-serif" font-style="italic" font-weight="800" font-size="62">{first[0]}{last[0]}</text>'
        f'</svg><h3>{first}<br>{last}</h3></li>'
    )


def lifter(i, name):
    body, trim = (("#D30000", "#000"), ("#000", "#D30000"))[i % 2]
    return (
        '    <li><svg viewBox="0 0 200 190" aria-hidden="true">'
        f'<path fill="none" stroke="{trim}" stroke-width="17" stroke-linejoin="round" d="M64 88 56 32q-2-16 14-16h60q16 0 14 16l-8 56"/>'
        f'<path fill="{body}" d="M100 58c40 0 66 28 66 64 0 27-14 48-32 62H66c-18-14-32-35-32-62 0-36 26-64 66-64z"/>'
        f'<text x="98" y="143" text-anchor="middle" fill="#fff" font-family="Kanit,sans-serif" font-style="italic" font-weight="800" font-size="62">{name[0]}</text>'
        f'</svg><h3>{name}</h3></li>'
    )


def cook(i, name):
    body, trim = (("#000", "#D30000"), ("#D30000", "#000"))[i % 2]
    return (
        '    <li><svg viewBox="0 0 200 190" aria-hidden="true">'
        f'<path fill="none" stroke="{trim}" stroke-width="8" d="M74 44V28a26 22 0 0 1 52 0v16M50 92 22 104M150 92l28 12"/>'
        f'<path fill="{body}" d="M70 40h60c0 26 8 42 26 50v84c0 6-4 10-10 10H54c-6 0-10-4-10-10V90c18-8 26-24 26-50z"/>'
        f'<path fill="none" stroke="{trim}" stroke-width="5" d="M66 146h68v24H66z"/>'
        f'<text x="100" y="128" text-anchor="middle" fill="#fff" font-family="Kanit,sans-serif" font-style="italic" font-weight="800" font-size="62">{name[0]}</text>'
        f'</svg><h3>{name}</h3></li>'
    )


def shooter(i, name):
    body, trim = (("#000", "#D30000"), ("#D30000", "#000"))[i % 2]
    return (
        '    <li><svg viewBox="0 0 200 150" aria-hidden="true">'
        f'<path fill="{trim}" d="M66 12h68l12 24H54zM24 24h24v14H24z"/>'
        f'<rect fill="{body}" x="10" y="34" width="180" height="108" rx="20"/>'
        f'<circle cx="100" cy="88" r="44" fill="{trim}" stroke="#fff" stroke-width="6"/><circle cx="168" cy="54" r="7" fill="#fff"/>'
        f'<text x="98" y="107" text-anchor="middle" fill="#fff" font-family="Kanit,sans-serif" font-style="italic" font-weight="800" font-size="54">{name[0]}</text>'
        f'</svg><h3>{name}</h3></li>'
    )


def gamer(i, name):
    body, trim = (("#D30000", "#000"), ("#000", "#D30000"))[i % 2]
    return (
        '    <li><svg viewBox="0 0 200 150" aria-hidden="true">'
        f'<path fill="{trim}" d="M46 22h32v16H46zM122 22h32v16h-32z"/>'
        f'<path fill="{body}" d="M58 30h84c24 0 38 16 43 42l9 44c4 24-24 32-38 14l-16-22H60l-16 22c-14 18-42 10-38-14l9-44c5-26 19-42 43-42z"/>'
        '<path stroke="#fff" stroke-width="9" stroke-linecap="round" d="M46 56v24M34 68h24"/>'
        '<g fill="#fff"><circle cx="154" cy="56" r="6"/><circle cx="154" cy="80" r="6"/><circle cx="142" cy="68" r="6"/><circle cx="166" cy="68" r="6"/></g>'
        f'<text x="98" y="92" text-anchor="middle" fill="#fff" font-family="Kanit,sans-serif" font-style="italic" font-weight="800" font-size="58">{name[0]}</text>'
        f'</svg><h3>{name}</h3></li>'
    )


def trio(label, shots):
    return f'    <div class="trio" tabindex="0" role="group" aria-label="{label}">\n' + "\n".join(
        f'      <figure><div class="phone"><img src="{{{{IMG:{f}}}}}" width="780" height="1688" loading="lazy" alt="{c} ekranı"></div>'
        f"<figcaption>{c}</figcaption></figure>" for f, c in shots) + "\n    </div>" if shots else ""


BAR = "<span>Sponsor <b>Tarif Kutusu</b></span><span>Sponsor <b>Oyun</b></span><span>Sponsor <b>Antrenman</b></span><span>Sponsor <b>VitaFit</b></span>" * 3
qr = segno.make(APK_LINK, error="m", micro=False)
qr_svg = qr.svg_inline(border=0, dark="#000", omitsize=True).replace(
    "<svg ", '<svg role="img" aria-label="APK indirme karekodu" ', 1)
size = f"{os.path.getsize(os.path.join(HERE, 'mentality_fit.apk')) / 1024 / 1024:.0f} MB"
film_size = f"{os.path.getsize(os.path.join(HERE, 'fragman.mp4')) / 1024 / 1024:.0f} MB"

html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read()
for key, value in {
    "FONTS": "\n".join([font("Kanit", "kanit", 800, "italic"), font("Barlow", "barlow", 400, "normal"),
                        font("Barlow", "barlow", 600, "normal")]),
    "ICON": "data:image/svg+xml," + urllib.parse.quote(ICON),
    "LOGO_CARD": logo("#000", "#D30000"),
    "LOGO_RED": logo("#fff", "#000"),
    "GALLERY": "\n".join(
        f'    <figure><div class="phone"><img src="{{{{IMG:{f}}}}}" width="780" height="1688" loading="lazy" alt="{c} ekranı"></div>'
        f"<figcaption>{c}</figcaption></figure>" for f, c in GALLERY),
    **{f"TRIO_{k}": trio(*v) for k, v in TRIO.items()},
    "SQUAD": "\n".join(player(i, n) for i, n in enumerate(SQUAD)),
    "SQUAD_TRAIN": "\n".join(lifter(i, n) for i, n in enumerate(TRAIN)),
    "SQUAD_FOOD": "\n".join(cook(i, n) for i, n in enumerate(FOOD)), "SQUAD_CAM": "\n".join(shooter(i, n) for i, n in enumerate(CAM)), "SQUAD_GAME": "\n".join(gamer(i, n) for i, n in enumerate(GAME)), "BAR": BAR,
    "QR": qr_svg, "DL": DL, "APK_LINK": APK_LINK, "APK_SIZE": size,
    "FILM_SIZE": film_size,
}.items():
    html = html.replace("{{" + key + "}}", value)
# Aynı resim sayfaya bir kez gömülür, tekrarları açılışta ilkinden kopyalanır.
seen = set()


def once(m):
    k = m[1]
    if k in seen:
        return f'data-ayni="{k}"'
    seen.add(k)
    return f'data-ilk="{k}" src="{{{{IMG:{k}}}}}"'


html = re.sub(r'src="\{\{IMG:([\w-]+)\}\}"', once, html)
html = re.sub(r"\{\{IMG:([\w-]+)\}\}", lambda m: "data:image/webp;base64," + b64("ekran", m[1] + ".webp"), html)
assert "{{" not in html, "doldurulmamış alan var"
with open(os.path.join(HERE, "index.html"), "w", encoding="utf-8") as f:
    f.write(html)
print("index.html", round(len(html) / 1024), "KB, apk", size)
