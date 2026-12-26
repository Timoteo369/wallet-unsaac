import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

final class DashboardFilter {
  const DashboardFilter({this.type, this.from, this.to});

  final MovementType? type;
  final DateTime? from;
  final DateTime? to;

  DashboardFilter withType(MovementType? value) =>
      DashboardFilter(type: value, from: from, to: to);
}

final class CategoryTotal {
  const CategoryTotal(this.category, this.total, this.count);

  final String category;
  final double total;
  final int count;

  double percentageOf(double amount) => amount > 0 ? total / amount * 100 : 0;
}

final class MonthlyTotal {
  const MonthlyTotal(this.year, this.month, this.income, this.expenses);

  final int year;
  final int month;
  final double income;
  final double expenses;

  String get label {
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'set',
      'oct',
      'nov',
      'dic',
    ];
    return '${months[month - 1]} $year';
  }
}

/// Saldo al cierre de un día con actividad dentro de la selección.
final class DailyBalance {
  const DailyBalance(this.date, this.balance);

  final DateTime date;
  final double balance;
}

final class ExpenseComparison {
  const ExpenseComparison(
    this.month,
    this.previousMonth,
    this.currentCents,
    this.previousCents,
  );
  final DateTime month;
  final DateTime previousMonth;
  final int currentCents;
  final int previousCents;

  double? get percentage {
    if (previousCents == 0) return currentCents == 0 ? 0 : null;
    return (currentCents - previousCents) * 100 / previousCents;
  }
}

final class DashboardData {
  const DashboardData({
    required this.income,
    required this.expenses,
    required this.movementCount,
    required this.byCategory,
    required this.byMonth,
    required this.byDay,
    required this.comparison,
  });

  final double income;
  final double expenses;
  final int movementCount;
  final List<CategoryTotal> byCategory;
  final List<MonthlyTotal> byMonth;
  final List<DailyBalance> byDay;
  final ExpenseComparison? comparison;
  double get balance => income - expenses;
  bool get isEmpty => movementCount == 0;

  /// Conserva los importes detallados en byCategory para la leyenda.
  List<CategoryTotal> get sectors {
    if (byCategory.length <= 6) return byCategory;
    final rest = byCategory.skip(5);
    final grouped = CategoryTotal(
      'Otras categorías',
      rest.fold<int>(0, (sum, item) => sum + (item.total * 100).round()) / 100,
      rest.fold<int>(0, (sum, item) => sum + item.count),
    );
    return [...byCategory.take(5), grouped]
      ..sort((a, b) => b.total.compareTo(a.total));
  }
}

abstract final class DashboardCalculator {
  static DashboardData build(
    WalletSummary summary, {
    DashboardFilter filter = const DashboardFilter(),
    DateTime? today,
  }) {
    final from = filter.from;
    final to = filter.to;
    final start = from == null
        ? null
        : DateTime(from.year, from.month, from.day);
    // El límite exclusivo evita depender de la precisión del último instante.
    final end = to == null ? null : DateTime(to.year, to.month, to.day + 1);
    final reference = to ?? today ?? DateTime.now();
    final monthStart = DateTime(reference.year, reference.month);
    final nextMonth = DateTime(reference.year, reference.month + 1);
    final priorStart = DateTime(reference.year, reference.month - 1);
    var previousCents = 0;
    var currentCents = 0;
    final categories = <String, ({int total, int count})>{};
    final months = <DateTime, ({int income, int expenses})>{};
    final dailyNet = <DateTime, int>{};
    var income = 0;
    var expenses = 0;
    var count = 0;
    for (final movement in summary.movements) {
      if (movement.isDeleted ||
          (filter.type != null && movement.type != filter.type)) {
        continue;
      }
      final date = movement.date.toLocal();
      // La base es el mes anterior completo, incluso fuera del filtro.
      if (!movement.isIncome &&
          !date.isBefore(priorStart) &&
          date.isBefore(monthStart)) {
        previousCents += (movement.amount * 100).round();
      }
      if (start != null && date.isBefore(start)) continue;
      if (end != null && !date.isBefore(end)) continue;

      // La billetera trabaja en soles. Acumulamos en céntimos.
      final cents = (movement.amount * 100).round();
      final received = movement.isIncome ? cents : 0;
      final spent = movement.isIncome ? 0 : cents;
      final day = DateTime(date.year, date.month, date.day);
      dailyNet[day] = (dailyNet[day] ?? 0) + received - spent;
      income += received;
      expenses += spent;
      if (!date.isBefore(monthStart) && date.isBefore(nextMonth)) {
        currentCents += spent;
      }
      count++;
      final name = movement.category;
      final category = categories[name] ?? (total: 0, count: 0);
      categories[name] = (
        total: category.total + cents,
        count: category.count + 1,
      );
      final key = DateTime(date.year, date.month);
      final month = months[key] ?? (income: 0, expenses: 0);
      months[key] = (
        income: month.income + received,
        expenses: month.expenses + spent,
      );
    }

    final totals =
        [
          for (final entry in categories.entries)
            CategoryTotal(
              entry.key,
              entry.value.total / 100,
              entry.value.count,
            ),
        ]..sort((a, b) {
          final order = b.total.compareTo(a.total);
          return order == 0 ? a.category.compareTo(b.category) : order;
        });
    final dates = months.keys.toList()..sort();
    // El saldo inicial es cero incluso cuando se selecciona un intervalo.
    final days = dailyNet.keys.toList()..sort();
    final series = <DailyBalance>[];
    var runningCents = 0;
    for (final day in days) {
      runningCents += dailyNet[day]!;
      series.add(DailyBalance(day, runningCents / 100));
    }

    return DashboardData(
      income: income / 100,
      expenses: expenses / 100,
      movementCount: count,
      byCategory: List.unmodifiable(totals),
      byDay: List.unmodifiable(series),
      comparison: filter.type == MovementType.income || count == 0
          ? null
          : ExpenseComparison(
              monthStart,
              priorStart,
              currentCents,
              previousCents,
            ),
      byMonth: List.unmodifiable([
        for (final date in dates)
          MonthlyTotal(
            date.year,
            date.month,
            months[date]!.income / 100,
            months[date]!.expenses / 100,
          ),
      ]),
    );
  }
}
