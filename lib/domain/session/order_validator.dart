import '../models/order.dart';

enum ValidationReason { missing, extra, wrongDrink }

class ValidationResult {
  const ValidationResult(
    this.reasons, {
    this.missing = const {},
    this.extra = const {},
  });

  final Set<ValidationReason> reasons;
  final Set<String> missing;
  final Set<String> extra;

  bool get isCorrect => reasons.isEmpty;
}

abstract final class OrderValidator {
  /// Exact match: extras set equal AND drink equal (null == null).
  static ValidationResult validate({
    required Order order,
    required Set<String> boardExtras,
    required String? drinkId,
  }) {
    final missing = order.extras.difference(boardExtras);
    final extra = boardExtras.difference(order.extras);
    return ValidationResult(
      {
        if (missing.isNotEmpty) ValidationReason.missing,
        if (extra.isNotEmpty) ValidationReason.extra,
        if (order.drinkId != drinkId) ValidationReason.wrongDrink,
      },
      missing: missing,
      extra: extra,
    );
  }
}
