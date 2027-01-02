# ruff: noqa
"""README resimlerini çizer: READMATH=<readmath>/skills/readmath/scripts python3 tools/readme_art.py"""
import sys; from pathlib import Path
sys.path.insert(0, str(Path.home() / ".readmath"))      # the drawing style stays on the author's computer, see github.com/cigdem-gokdas/readmath
from readme_style import *
from readmath.maths import Scene, bezier, box, circle, ellipse, polygon, segment


def waffle(t=1):
    """A waffle that gets its fruit and its sauce."""
    s = Scene((-1, -1, 1, .95), gap=.0); s.put(ellipse(.95, .2, 0, -.72), 9, .12)
    s.put(circle(.84, 0, .04), 1, .16)
    for i in range(-2, 3):
        for j in range(-2, 3):
            x, y = i * .28, j * .28 + .02
            if math.hypot(x, y - .02) < .66: s.put(box(.19, .19, x, y, .04), 8, shade=.15)
    if t > .2:
        for x, y in ((-.4, .3), (.42, -.24)): s.put(circle(.19, x, y), 6, .1); s.put(circle(.05, x, y), 1, shade=.3)
    if t > .45:
        for x, y in ((.28, .36), (-.3, -.32)):
            s.put(polygon([(x - .15, y + .1), (x, y + .15), (x + .15, y + .1), (x + .1, y - .08), (x, y - .18), (x - .1, y - .08)], .04), 0, .12)
            s.put(polygon([(x - .11, y + .13), (x, y + .23), (x + .11, y + .13), (x, y + .09)], .01), 3, .05)
    if t > .7:
        z = [(-.62, .2), (-.3, .52), (-.24, -.36), (.04, .46), (.14, -.42), (.36, .3), (.6, -.12)]
        for a, b in list(zip(z, z[1:]))[:round((t - .5) * 12)]: s.put(segment(*a, *b, .032), 7, shade=0)
    return s


save(hero("MOBA Waffle", "Üç dakikan var. Siparişi oku, waffle'ı yetiştir, müşteriyi kaçırma.", waffle, "iOS ve Android, yalnızca dokunarak", frames=6), "hero", (860, 300), (440, 480),
     "MOBA Waffle. Üç dakikan var: siparişi oku, waffle'ı yetiştir, müşteriyi kaçırma. iOS ve Android, yalnızca dokunarak. Noktalardan bir waffle; üstüne muz, çilek ve çikolata sosu geliyor.")
pic("docs/readme/servis.jpg", "servis", "Oyun ekranı: tezgâhta üç müşteri siparişleriyle bekliyor, malzemeler, içecekler ve waffle makinesi hazır")
pic("docs/readme/hazirlik.jpg", "hazirlik", "Hazırlık süresi: geri sayım 13'te, ilk dokuz malzeme açık", "57%"); pic("docs/readme/waffle.jpg", "waffle", "Yakından: makinede pişen waffle ve tahtada süslenmiş bir waffle ile çilekli limonata", "36%")
save(architecture({"s": ("phone", "Ekranlar", "Flutter", 0, 0), "g": ("cube", "Sahne", "Flame, waffle_game", 1, 0), "o": ("gear", "Oyun oturumu", "game_session", 2, 0), "r": ("rules", "Kurallar", "sipariş, süre, zorluk", 3, 0), "d": ("book", "Ayarlar", "game_config", 3, 1), "e": ("coin", "Para ve market", "economy_service", 1, 1), "k": ("data", "Kayıt", "shared_preferences", 2, 1)},
                  [("s", "g"), ("g", "o"), ("o", "r"), ("d", "r"), ("s", "e"), ("e", "k")]), "mimari", (860, 330), (440, 560),
     "Flutter ekranları Flame sahnesini açar. Sahne, oyun oturumunu çizer; oturum sipariş, süre ve zorluk kurallarını kullanır, sayılar game_config'den gelir. Market ve sonuç ekranı parayı economy_service ile hesaplar, ilerleme shared_preferences ile saklanır.")
