/// Central tuning file. All time values are in seconds (doubles).
abstract final class GameConfig {
  // ---- Session ----
  /// Total run length, including the preparation phase.
  static const double sessionDuration = 180.0;

  /// Preparation phase (countdown only, no customers).
  static const double prepDuration = 15.0;

  /// Waffle cooking time (fixed).
  static const double cookDuration = 4.0;

  /// Window in which a newly arrived customer's order must be opened
  /// (starts at the customer's arrival). Not opened in time -> customer lost.
  static const double orderOpenWindow = 5.0;

  /// Customer patience (preparation time); starts when the order is opened.
  static const double patienceDuration = 15.0;

  /// Customers that enter together at [firstCustomerAt].
  static const int initialCustomers = 3;

  /// Maximum customers waiting at once.
  static const int maxWaitingCustomers = 3;

  /// Remaining patience at or below which a ticket shows urgency.
  static const double urgencyThreshold = 5.0;

  /// Frame delta is clamped to this value before ticking the session.
  static const double maxFrameDt = 0.1;

  // ---- Spawning ----
  /// Time at which the first customer arrives.
  static const double firstCustomerAt = 15.0;

  /// Spawn interval range at performance 0 (easy).
  static const double spawnIntervalEasyMin = 7.0;
  static const double spawnIntervalEasyMax = 11.0;

  /// Spawn interval range at performance 1 (hard).
  static const double spawnIntervalHardMin = 3.0;
  static const double spawnIntervalHardMax = 5.0;

  /// Minimum delay before a new customer enters after a slot frees up.
  static const double minDelayAfterSlotFrees = 1.0;

  // ---- Performance (smoothed with an EMA) ----
  /// Starting performance value.
  static const double perfInitial = 0.3;

  /// EMA smoothing factor: perf = alpha * eventScore + (1 - alpha) * perf.
  static const double perfEmaAlpha = 0.3;

  /// Event score for an incorrect submission.
  static const double perfScoreIncorrect = 0.2;

  /// Event score for a lost customer.
  static const double perfScoreLost = 0.0;

  // Event score for a correct order:
  //   0.5 + 0.5 * remainingPatience / patienceDuration

  // ---- Order complexity (number of extras: fruit + topping + sauce) ----
  // Every order has at least 1 fruit, 1 sauce and 1 topping (when unlocked),
  // so the minimum is 3 extras; the rest may come from any of the 3 groups
  // (within the per-category caps below). The maximum is 2+2+2 = 6.
  /// perf < 0.4 -> 3..3 extras (exactly the mandatory fruit/sauce/topping).
  static const double complexityBand1Max = 0.4;
  static const int complexityBand1Min = 3;
  static const int complexityBand1MaxExtras = 3;

  /// perf < 0.75 -> 3..4 extras.
  static const double complexityBand2Max = 0.75;
  static const int complexityBand2Min = 3;
  static const int complexityBand2MaxExtras = 4;

  /// otherwise -> 4..5 extras.
  static const int complexityBand3Min = 4;
  static const int complexityBand3MaxExtras = 5;

  /// Maximum fruits / toppings / sauces in a single order.
  static const int maxFruitsPerOrder = 2;
  static const int maxToppingsPerOrder = 2;
  static const int maxSaucesPerOrder = 2;

  /// Probability that an order includes (exactly one) drink. About 1-2 of
  /// every 10 customers order no drink.
  static const double drinkChance = 0.85;

  // ---- Rewards ----
  static const int rewardBase = 10;

  /// Per extra item (extras + drink).
  static const int rewardPerItem = 2;

  /// Speed bonus: round(rewardSpeedMax * remainingPatience / patienceDuration).
  static const int rewardSpeedMax = 10;

  /// End-of-run bonus per correct order.
  static const int runBonusPerCorrect = 5;

  /// End-of-run penalty per lost customer. Bonus = max(0, 5*correct - 8*lost).
  static const int runPenaltyPerLost = 8;

  // ---- Layout ----
  static const double logicalWidth = 1600.0;
  static const double logicalHeight = 900.0;

  /// Minimum tap target size in logical pixels.
  static const double minTapTarget = 120.0;

  // ---- Persistence ----
  static const String saveKey = 'save_v1';
  static const int saveVersion = 1;

  // ---- Market prices of locked items (default items are free) ----
  static const Map<String, int> prices = {
    // fruits
    'kivi': 150,
    'yaban_mersini': 200,
    // toppings
    'hindistan_cevizi': 200,
    'bonibon': 250,
    'oreo': 300,
    'cakil_tasi': 300,
    'lotus': 350,
    'antep_parca': 450,
    // sauces
    'limon_sos': 250,
    'visne_sos': 300,
    'karamel_sos': 350,
    'bitter_sos': 400,
    'antep_sos': 500,
    // drinks
    'gazoz': 200,
    'cilekli_limonata': 300,
    'kahve': 350,
    'matcha': 450,
  };
}
