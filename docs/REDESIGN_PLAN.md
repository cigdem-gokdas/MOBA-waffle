# Oyun Sahnesi Yeniden Tasarım Planı + İstenen Mekanik Değişiklikleri

> Durum: **ONAY BEKLİYOR.** Bu dosyadaki hiçbir değişiklik koda uygulanmadı.
> Referanslar: `~/Downloads/WhatsApp Image 2026-12-01 at 22.57.27.jpeg` (Ref-A) ve `... 22.57.27 (1).jpeg` (Ref-B).

## 1. Referans görsellerin analizi

**Kompozisyon:** Her iki referans da dükkânın içinden, tezgâhın arkasındaki çalışanın gözünden çekilmiş tek bir sahne. Kamera hafif yukarıdan (yaklaşık 3/4 önden) bakıyor. Ekran yatay olarak iki ana bölüme ayrılıyor:
- **Üst %45 – dükkânın arka duvarı / müşteri alanı:** Duvarın önünde, arka rafta Çay (semaver/çaydanlık) ve Kahve makinesi solda, müşteri ortada tezgâhın arkasında belden yukarısı görünür şekilde, İçecekler dolabı sağda (cam kapaklı, içindeki şişeler görünüyor).
- **Alt %55 – tezgâh:** Ekranın tüm genişliğini kaplayan, perspektifli (üst yüzeyi açık, ön kenarı koyu, yuvarlatılmış köşeli) tek bir tezgâh. Ref-B'de yanlarda cam bölmeler ve ahşap çerçeve sahneyi "kutu" gibi kapatıyor.

**Tezgâh üstü yerleşimi (soldan sağa):** Hamur kabı (büyük metal kap + kepçe) → tezgâha gömülü gastronom kaplarında meyveler/süslemeler (3×2 / 3×3 grid, her kabın altında küçük etiket plakası) → MOBA WAFFLE kapları → ortada waffle makinesi (yükseltilmiş, en belirgin obje) ve hemen önünde kesme tahtası → sağda sos şişeleri rafta → en sağda Çikolata teknesi.

**Görsel hiyerarşi:** En büyük ve en kontrastlı öğeler: müşteri + sipariş balonu, waffle makinesi, hamur kabı. Malzeme kapları birbirine yapışık ve tezgâhın bir parçası gibi; ayrı ayrı kart/buton değiller.

**Sipariş:** Müşterinin başının yanında bir konuşma/düşünce balonu; içinde siparişin görseli; hemen altında sabır çubuğu. Kart müşteriye fiziksel olarak bağlı.

**HUD:** Üstte tek bir şerit: duraklat, para (ikon + değer), süre (kronometre ikonu + MM:SS). Hepsi aynı stil (kalın kahverengi kontur, yuvarlak köşeler, ikon solda).

**Derinlik:** Her objenin altında yumuşak gölge, kaplar tezgâha gömülü (iç gölge), arka plan bulanık/soluk, ön plan doygun. Tüm objeler aynı kalın koyu kontur stilinde.

## 2. Mevcut ekran neden oyun hissi vermiyor?

1. **Her obje kendi kartında:** Hazneler, soslar, içecekler, çay istasyonu ayrı ayrı açık renkli kutuların (panel) içine yerleştirilmiş. Bu bir envanter/katalog ızgarası görüntüsü veriyor.
2. **Mekân yok:** Arka plan iki düz renk bloğu (üst bej, alt turuncu). Duvar, tezgâh kenarı, raf, dolap gibi mimari öğeler yok, perspektif yok.
3. **Yanlış hiyerarşi:** Waffle makinesi kenarda ve küçük; Hamur kabı ise boş bir dikdörtgen. Gözün ilk gittiği yer belli değil.
4. **Müşteri alanı boş ve küçük:** Müşteri ~140 px, ekranın üst yarısının büyük kısmı boş krem rengi. Fiş müşteriden kopuk bir kutu.
5. **HUD kopuk:** Süre tek başına yüzen bir hap; para göstergesi yok.
6. **Ekran verimsiz:** 16:9 sabit çözünürlük yüzünden iPhone'larda iki yanda kalın siyah şerit var.
7. **Derinlik yok:** Gölge, katman, kontur tutarlılığı yok; görseller farklı stillerde ve arka planlarına "yapıştırılmış" gibi.

## 3. Yeni sahne tasarımı

**Kamera / ölçek:** Sabit **yükseklik 900** mantıksal birim, genişlik cihaza göre değişken (≈1600–2000). Sahne öğeleri yatayda ortaya hizalanır, duvar ve tezgâh yanlara doğru uzar → siyah şerit kalmaz. SafeArea içinde HUD.

**Katmanlar (arkadan öne):**
| Katman | İçerik | Kaynak |
|---|---|---|
| L0 Duvar | Sıcak tonlu duvar degrade + alt lambri + üstte ahşap çerçeve/tente | kodla çizilir |
| L1 Arka raf | Sol: ahşap raf üzerinde `station_cay` + `station_kahve` (kahve kilitliyse yeri boş raf) | mevcut PNG |
| L2 Müşteriler | 3 müşteri yuvası tezgâh arkasında; sprite'ın alt kısmı tezgâhın arkasında kalır (belden yukarısı görünür). Boyut ≈ 300–340 px | `customers/*.png` |
| L2b Sipariş balonu | Her müşterinin sağ üstünde konuşma balonu (beyaz, kalın kontur, kuyruk müşteriye bakar); içinde istenen malzeme ikonları + adları, altında sabır çubuğu; seçili müşteride turuncu parıltı | kodla çizilir + malzeme PNG |
| L3 İçecek dolabı | Sağda cam kapaklı dolap (kodla), raflarında açık içeceklerin sprite'ları — her biri ayrı dokunma alanı; üstte "İÇECEKLER" tabelası | kodla + `drinks/*.png` |
| L4 Tezgâh | Tüm genişlikte perspektifli tezgâh: açık üst yüzey (trapezoid), koyu ön kenar şeridi, altta gölge | kodla |
| L5 Tezgâh üstü | Sol: Hamur kabı (kodla metal kap + kepçe). Sol-orta: gastronom kaplarında meyve/süsleme haznesi (mevcut tepsi PNG'leri, tezgâha gömülü gibi iç gölgeli, aralarında 4–6 px metal çerçeve), altlarında etiket plakası. Orta: **waffle makinesi** (en büyük obje, ≈380 px), önünde kesme tahtası + waffle + katmanlar + yanında seçilen içecek. Sağ-orta: sos rafı (kodla metal raf, üzerinde şişeler). Sağ: Çöp kovası ve Servis zili/butonu tezgâh üstünde objeler olarak. | mevcut PNG + kodla |
| L6 HUD | Üst şerit: sol duraklat, ortada para (Altın ikonu + değer), sağda kronometre + süre; son 30 sn kırmızı nabız | kodla |
| L7 Efektler | ✓ / ✗, sallanma, "+Altın" uçan yazı, pişirme buharı | kodla |

**Gölge/kontur:** Her objenin altına yumuşak elips gölge; kodla çizilen tüm öğeler mevcut görsellerle aynı koyu kahve (#3B2414) kalın konturla.

**Dokunma:** Tüm dokunma alanları ≥120 birim (mevcut test korunur), objeler çakışmaz. Görsel kap ile dokunma alanı aynı kalır.

**Kod değişikliği kapsamı:** Yalnızca `lib/game/layout.dart`, `lib/game/components/*` (çizim kısımları), `lib/game/waffle_game.dart` (kamera). `lib/domain/**` ve oyun kuralları **değişmez**. Asset yeniden üretilmez.

## 4. Senin istediğin mekanik değişiklikleri (yorumum — onayla/düzelt)

Bunlar dokümandaki ve daha önce verdiğin kararlarla çelişiyor, bu yüzden açıkça yazıyorum:

**M-1. İlk 15 sn: hamur pişirme + kutuları doldurma** (önceki karar "sadece geri sayım"dı)
- Hazırlıkta tezgâhtaki meyve/süsleme kapları **boş** başlar. Bir kaba dokununca dolar (tek dokunuş, bir kez). Dolu kap bir daha boşalmaz (dokümandaki "stok tükenmesi yok" kuralı korunur).
- Hazırlıkta Hamur/makineye dokununca ilk waffle pişirilebilir (4 sn) ve tahtaya alınabilir.
- 15. sn'de hâlâ boş kalan kap: **önerim → otomatik dolar** (oyuncu kilitlenmesin). Alternatif: boş kalır ve servis sırasında ilk dokunuş onu doldurur.
- Soslar ve içecekler hazırlık gerektirmez.

**M-2. Üç müşteri aynı anda dükkânda**
- 15. sn'de 3 müşteri birlikte girer (kapasite yine en fazla 3). Biri ayrılınca yeni müşteri mevcut zorluk aralığına göre gelir.

**M-3. Sipariş açma (5 sn) + hazırlama (15 sn)** — ✅ senin düzeltmenle kesinleşti
- Müşteri girince sipariş balonu kapalı ("!" işareti) bekler. Oyuncu müşterinin üzerine dokunarak **siparişi açar**.
- **Sipariş açma süresi: 5 sn.** Her müşterinin sayacı kendi girdiği anda başlar; 3 müşteri birlikte geldiyse oyuncu 5 sn içinde üçünün de siparişini açmalıdır. Açılmayan müşteri gider ve **kaçan müşteri** sayılır (bir kez).
- **Hazırlama (sabır) süresi: 15 sn** (eskiden 20). Sipariş açıldığı anda başlar; dolunca müşteri gider, kaçan müşteri sayılır.
- İki süre de `game_config.dart`'ta (`orderOpenWindow = 5.0`, `patienceDuration = 15.0`). Oyun testinde zevkli olmazsa (ör. 4 sn pişirme + 3 müşteri ile fazla zor) değerleri ayarlayıp raporlarım; mekanik değişmez.
- Ödül hızı bonusu ve zorluk skoru 15 sn'ye göre hesaplanır. Doküman/eski testlerdeki "20 sn" kontrolleri yeni değere göre güncellenir.

## 5. Uygulama sırası (onaydan sonra)
1. Domain: M-1, M-2, M-3 + testleri (sabır/pişirme sabitleri değişmez).
2. Kamera/yerleşim: değişken genişlik, katman sistemi.
3. Ortam çizimleri: duvar, raf, tezgâh, dolap, sos rafı, hamur kabı.
4. Müşteri + konuşma balonu, HUD.
5. Simülatörde 2 cihaz boyutunda ekran görüntüsü karşılaştırması (Ref-B ile yan yana), dokunma testleri.
