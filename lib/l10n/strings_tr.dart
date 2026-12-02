/// All Turkish UI strings.
abstract final class Tr {
  static const String appTitle = 'MOBA WAFFLE';
  static const String currencyName = 'Altın';

  // Buttons / menu
  static const String play = 'Oyna';
  static const String market = 'Market';
  static const String settings = 'Ayarlar';
  static const String resume = 'Devam';
  static const String mainMenu = 'Ana Menü';
  static const String playAgain = 'Tekrar Oyna';
  static const String goToMarket = 'Markete Git';
  static const String close = 'Kapat';
  static const String paused = 'Duraklatıldı';
  static const String serve = 'Servis Et';
  static const String trash = 'Çöp';

  // Gameplay
  static const String prep = 'Hazırlık';
  static const String getReady = 'Hazırlan!';
  static const String ready = 'Hazır!';
  static const String dough = 'Hamur';
  static const String hintNeedWaffle = 'Önce waffle gerekli';
  static const String hintBoardBusy = 'Önce tahtadaki waffle\'ı servis et';
  static const String hintMachineBusy = 'Waffle pişiyor';
  static const String hintAlreadyAdded = 'Zaten eklendi';
  static const String hintNoCustomer = 'Müşteri yok';
  static const String selected = 'Seçili';
  static const String fillBin = 'Doldur';
  static const String drinksSign = 'İÇECEKLER';
  static const String fruitsSign = 'MEYVELER';
  static const String toppingsSign = 'SÜSLEMELER';
  static const String cuttingBoard = 'Kesme Tahtası';

  // Temporary end-of-run text (real results screen is M5)
  static const String sessionOver = 'Süre doldu!';

  // Settings
  static const String sfx = 'Efekt Sesi';
  static const String music = 'Müzik';

  // Market
  static const String buy = 'Satın Al';
  static const String purchased = 'Satın alındı';
  static const String insufficientBalance = 'Yetersiz bakiye';
  static const String purchaseConfirm = 'Bu ürünü satın almak istiyor musun?';
  static const String back = 'Geri';
  static const String cancel = 'İptal';
  static String purchaseConfirmFor(String name, int price) =>
      '$name $price $currencyName karşılığında satın alınsın mı?';
  static String purchaseSuccess(String name) => '$name satın alındı!';
  static const String purchaseFailed = 'Satın alma başarısız.';

  // Results
  static const String completedOrders = 'Tamamlanan Sipariş';
  static const String correctOrders = 'Doğru Sipariş';
  static const String lostCustomers = 'Kaçan Müşteri';
  static const String incorrectServes = 'Yanlış Servis';
  static const String unfinished = 'Yarım Kalan';
  static const String earnedThisRun = 'Bu Turda Kazanılan';
  static const String totalBalance = 'Toplam Bakiye';
  static const String orderCoins = 'Siparişler';
  static const String runBonus = 'Tur Bonusu';

  // Categories
  static const String catFruits = 'Meyveler';
  static const String catToppings = 'Süslemeler';
  static const String catSauces = 'Soslar';
  static const String catDrinks = 'İçecekler';

  /// Display names keyed by stable ingredient id.
  static const Map<String, String> ingredientNames = {
    'muz': 'Muz',
    'cilek': 'Çilek',
    'kivi': 'Kivi',
    'yaban_mersini': 'Yaban Mersini',
    'damla_cikolata': 'Damla Çikolata',
    'pasta_susu': 'Pasta Süsü',
    'hindistan_cevizi': 'Hindistan Cevizi',
    'bonibon': 'Bonibon',
    'oreo': 'Oreo',
    'cakil_tasi': 'Çakıl Taşı',
    'lotus': 'Lotus',
    'antep_parca': 'Antep Fıstığı',
    'cikolata_sos': 'Çikolata Sosu',
    'beyaz_cikolata_sos': 'Beyaz Çikolata Sosu',
    'limon_sos': 'Limon Sosu',
    'visne_sos': 'Vişne Sosu',
    'karamel_sos': 'Karamel Sosu',
    'bitter_sos': 'Bitter Çikolata Sosu',
    'antep_sos': 'Antep Fıstığı Sosu',
    'limonata': 'Limonata',
    'cay': 'Çay',
    'su': 'Su',
    'gazoz': 'Gazoz',
    'cilekli_limonata': 'Çilekli Limonata',
    'kahve': 'Kahve',
    'matcha': 'Matcha',
  };
}
