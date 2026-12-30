<picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="art/hero-mobile-dark.svg">
    <source media="(max-width: 600px)" srcset="art/hero-mobile-light.svg">
    <source media="(prefers-color-scheme: dark)" srcset="art/hero-dark.svg">
    <img src="art/hero-light.svg" width="860" alt="MOBA Waffle. Üç dakikan var: siparişi oku, waffle&#x27;ı yetiştir, müşteriyi kaçırma. iOS ve Android, yalnızca dokunarak. Noktalardan bir waffle; üstüne muz, çilek ve çikolata sosu geliyor.">
</picture>

# MOBA Waffle

Bir waffle tezgâhının arkasındasın. Müşteri geliyor, siparişini açıyorsun, hamuru döküp doğru malzemeleri diziyorsun. Bir tur üç dakika sürer; kazandığın parayla yeni malzeme açarsın.

<img src="docs/readme/servis.jpg" width="860" alt="Oyun ekranı: tezgâhta üç müşteri siparişleriyle bekliyor, malzemeler, içecekler ve waffle makinesi hazır">

<img src="docs/readme/hazirlik.jpg" width="57%" alt="Hazırlık süresi: geri sayım 13&#x27;te, ilk dokuz malzeme açık"> <img src="docs/readme/waffle.jpg" width="36%" alt="Yakından: makinede pişen waffle ve tahtada süslenmiş bir waffle ile çilekli limonata">

*Oyunun kendi ekranları: servis, hazırlık ve yakından tahta.*

**[Tarayıcıda oyna](https://cigdem-gokdas.github.io/MOBA-waffle/)**, telefonda yan çevir. Android için [APK](https://github.com/cigdem-gokdas/MOBA-waffle/releases) da var.

## Nasıl oynanır?

1. **Hazırlan.** İlk 15 saniyede malzemeleri doldur.
2. **Siparişi aç.** Yeni müşterinin siparişine 5 saniye içinde dokun, sonra 15 saniye sabrı var.
3. **Pişir.** Waffle 4 saniyede hazır olur.
4. **Süsle ve servis et.** Meyve, sos, süsleme ve istenmişse içecek tam olmalı.

| Oyunun sayıları | |
|---|---|
| Aynı anda müşteri | en çok 3 |
| Malzeme | 26; ilk 9'u açık, kalanı 150 ile 500 para arası |
| Doğru sipariş | 10 para, malzeme başına 2, hız için 10'a kadar ek |
| Tur sonu | her doğru sipariş için 5 ek, kaçan her müşteri için 8 eksik |
| Zorluk | iyi oynadıkça müşteriler sıklaşır: 7-11 saniyeden 3-5 saniyeye |

## Çalıştır

Flutter 3.47 ve bir iOS simülatörü, Android emülatörü ya da telefon gerekir.

```bash
git clone https://github.com/cigdem-gokdas/MOBA-waffle.git
cd MOBA-waffle
flutter pub get
flutter run
```

## Mimari

<picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="art/mimari-mobile-dark.svg">
    <source media="(max-width: 600px)" srcset="art/mimari-mobile-light.svg">
    <source media="(prefers-color-scheme: dark)" srcset="art/mimari-dark.svg">
    <img src="art/mimari-light.svg" width="860" alt="Flutter ekranları Flame sahnesini açar. Sahne, oyun oturumunu çizer; oturum sipariş, süre ve zorluk kurallarını kullanır, sayılar game_config&#x27;den gelir. Market ve sonuç ekranı parayı economy_service ile hesaplar, ilerleme shared_preferences ile saklanır.">
</picture>

Oyunun kuralları ekrandan ayrıdır: `lib/domain` Flutter ve Flame olmadan test edilir.

## Teknolojiler

| Bölüm | Teknoloji | Burada ne yapıyor? |
|---|---|---|
| Uygulama | Flutter, Dart | menü, market, sonuç ekranı |
| Oyun | Flame | tezgâh, müşteriler, animasyon |
| Kayıt | shared_preferences | para, açılan malzemeler, ayarlar |

## Klasörler

| Yol | İçinde |
|---|---|
| `lib/domain` | sipariş, sabır, zorluk ve ödül kuralları |
| `lib/game` | Flame sahnesi ve parçaları |
| `lib/screens` | menü, oyun, market, sonuç |
| `lib/data` | bütün sayılar ve malzeme listesi |
| `test` | kurallar, ekranlar ve ekran görüntüsü testi |

## Test

```bash
flutter test
```

187 test geçiyor. Ekran görüntülerini yeniden almak için: `MOBA_SCREENSHOTS=1 flutter test test/game/screenshot_test.dart`

## Durum

Geliştiriliyor, mağazada değil. Damla çikolata ve hindistan cevizi kutularında hâlâ geçici resim var. Tasarım notları [oyun tasarımı](WAFFLE_RUSH_GAME_DESIGN.md) dosyasında.

## Lisans

Henüz bir lisans seçilmedi. Lisans eklenene kadar bütün haklar saklıdır.
