/// Canonical month bucketing for ACORO: device-local calendar months.
///
/// Stored timestamps remain UTC instants. Aggregation and filters use the
/// local year/month of that instant so Home, Budgets, Analysis, and
/// Transactions agree.
abstract final class LocalCalendar {
  /// Local calendar year/month for an instant (UTC or local DateTime).
  static (int year, int month) yearMonth(DateTime instant) {
    final local = instant.toLocal();
    return (local.year, local.month);
  }

  /// Whether [instant] falls in the given local calendar month.
  static bool isInLocalMonth(DateTime instant, int year, int month) {
    final parts = yearMonth(instant);
    return parts.$1 == year && parts.$2 == month;
  }

  /// Inclusive start / exclusive end of a local calendar month, as UTC.
  static (DateTime startUtc, DateTime endUtc) localMonthUtcRange(
    int year,
    int month,
  ) {
    final startLocal = DateTime(year, month, 1);
    final endLocal = DateTime(year, month + 1, 1);
    return (startLocal.toUtc(), endLocal.toUtc());
  }

  /// Local year/month for "now" (injectable for tests via [reference]).
  static (int year, int month) currentYearMonth({DateTime? reference}) {
    final now = (reference ?? DateTime.now()).toLocal();
    return (now.year, now.month);
  }
}
