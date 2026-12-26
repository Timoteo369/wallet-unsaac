import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/core/utils/money.dart';

import '../../domain/entities/dashboard_data.dart';

class _ChartCard extends StatelessWidget {
  const _ChartCard(this.title, this.content);

  final String title;
  final Widget? content;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          content ?? const Text('Sin datos para estos filtros.'),
        ],
      ),
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    margin: const EdgeInsets.only(right: 8),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class CategoryChart extends StatelessWidget {
  const CategoryChart({super.key, required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    const title = 'Distribución por categoría';
    final volume = data.income + data.expenses;
    if (volume <= 0) return const _ChartCard(title, null);
    final scheme = Theme.of(context).colorScheme;
    final palette = [
      scheme.primary,
      scheme.tertiary,
      scheme.error,
      const Color(0xff00796b),
      const Color(0xffbd6400),
      const Color(0xff5265ba),
    ];
    final sectors = data.sectors;
    return _ChartCard(
      title,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Importe total: ${MoneyFormat.soles(volume)}'),
          const SizedBox(height: 16),
          Center(
            child: SizedBox.square(
              dimension: 210,
              child: PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 2,
                  centerSpaceRadius: 45,
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    for (final (index, item) in sectors.indexed)
                      PieChartSectionData(
                        value: item.total,
                        color: palette[index],
                        radius: 58,
                        titlePositionPercentageOffset: 0.53,
                        showTitle: item.percentageOf(volume) >= 8,
                        title:
                            '${item.percentageOf(volume).toStringAsFixed(0)}%',
                        titleStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color:
                              ThemeData.estimateBrightnessForColor(
                                    palette[index],
                                  ) ==
                                  Brightness.dark
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                  ],
                ),
                duration: Duration.zero,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final (index, item) in sectors.indexed)
            _CategoryLine(item, palette[index]),
          if (data.byCategory.length > 6)
            ExpansionTile(
              // El detalle guarda un bool y el scroll del panel guarda un double.
              key: const PageStorageKey('dashboard_category_detail'),
              tilePadding: EdgeInsets.zero,
              title: const Text('Detalle de otras categorías'),
              children: [
                for (final item in data.byCategory.skip(5))
                  _CategoryLine(item, null),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryLine extends StatelessWidget {
  const _CategoryLine(this.item, this.color);
  final CategoryTotal item;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        if (color != null) _LegendDot(color!),
        Expanded(child: Text(item.category)),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(MoneyFormat.soles(item.total)),
          ),
        ),
      ],
    ),
  );
}

String _axis(double value) {
  if (value < 0) return '-${_axis(-value)}';
  for (final (scale, unit) in const [(1e9, 'mil M'), (1e6, 'M'), (1e3, 'k')]) {
    if (value >= scale) return '${(value / scale).toStringAsFixed(1)}$unit';
  }
  return value.toStringAsFixed(value < 1 && value > 0 ? 3 : 2);
}

class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.months});
  final List<MonthlyTotal> months;

  @override
  Widget build(BuildContext context) {
    const title = 'Ingresos y egresos por mes';
    if (months.isEmpty) return const _ChartCard(title, null);
    final scheme = Theme.of(context).colorScheme;
    final highest = months.fold<double>(
      0,
      (largest, month) =>
          math.max(largest, math.max(month.income, month.expenses)),
    );
    final limit = highest > 0 ? highest * 1.25 : 1.0;
    final step = limit / 4;
    final scale = MediaQuery.textScalerOf(context).scale(11) / 11;
    return _ChartCard(
      title,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final (color, label) in [
                (scheme.primary, 'Ingresos'),
                (scheme.error, 'Egresos'),
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [_LegendDot(color), Text(label)],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Montos en soles (S/)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final width = math.max(
                box.maxWidth,
                (64 + 82 * months.length) * scale,
              );
              return SingleChildScrollView(
                key: const PageStorageKey('dashboard_monthly_scroll'),
                scrollDirection: Axis.horizontal,
                primary: false,
                child: SizedBox(
                  width: width,
                  height: 230 + 28 * scale,
                  child: BarChart(
                    BarChartData(
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          fitInsideHorizontally: true,
                          fitInsideVertically: true,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final label = rodIndex == 0
                                ? 'Ingresos'
                                : 'Egresos';
                            return BarTooltipItem(
                              '${months[group.x].label} · $label\n${MoneyFormat.soles(rod.toY)}',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                          getTooltipColor: (_) => const Color(0xff263238),
                        ),
                      ),
                      minY: 0,
                      maxY: limit,
                      alignment: BarChartAlignment.spaceAround,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: step,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: scheme.outlineVariant.withValues(alpha: 0.55),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 60 * scale,
                            interval: step,
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _axis(value),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30 * scale,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= months.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Text(
                                  months[index].label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (final (index, month) in months.indexed)
                          BarChartGroupData(
                            x: index,
                            barsSpace: 5,
                            barRods: [
                              for (final (value, color) in [
                                (month.income, scheme.primary),
                                (month.expenses, scheme.error),
                              ])
                                BarChartRodData(
                                  toY: value,
                                  width: 14,
                                  color: color,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    duration: Duration.zero,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Escala en soles con pasos legibles y un mínimo de un céntimo.
double _balanceStep(double span) {
  if (span == 0) return 1;
  final target = math.max(0.01, span / 5);
  final unit = math.pow(10, (math.log(target) / math.ln10).floor()).toDouble();
  for (final factor in const [1, 2, 2.5, 5, 10]) {
    final step = factor * unit;
    if (step >= target && step >= 0.01) return step;
  }
  return 10 * unit;
}

class DailyBalanceChart extends StatelessWidget {
  const DailyBalanceChart({super.key, required this.days});
  final List<DailyBalance> days;

  @override
  Widget build(BuildContext context) {
    const title = 'Saldo acumulado por día';
    if (days.isEmpty) return const _ChartCard(title, null);

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(11) / 11;
    var low = 0.0;
    var high = 0.0;
    final spots = <FlSpot>[];
    for (final (index, day) in days.indexed) {
      low = math.min(low, day.balance);
      high = math.max(high, day.balance);
      spots.add(FlSpot(index.toDouble(), day.balance));
    }
    // Medio intervalo adicional separa las etiquetas y los puntos del borde.
    final step = _balanceStep(high - low);
    final lower = ((low / step).floor() - 0.5) * step;
    final upper = ((high / step).ceil() + 0.5) * step;
    final single = days.length == 1;
    final first = formatShortDate(days.first.date);
    final last = formatShortDate(days.last.date);
    final period = single ? first : '$first – $last';

    final labelStyle = theme.textTheme.bodySmall!.copyWith(
      fontSize: 11,
      color: scheme.onSurface,
    );
    double textWidth(String label) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final width = painter.width.ceilToDouble();
      painter.dispose();
      return width;
    }

    final axisWidth =
        math.max(textWidth(_axis(lower)), textWidth(_axis(upper))) + 14;
    // En pantallas compactas ajustamos primero el espacio entre las fechas.
    final dateWidth = math.min(textWidth('00/00/0000') + 10, 76 * scale);
    return _ChartCard(
      title,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(period, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Desde S/ 0.00 con los filtros activos. Cada punto es el cierre de un día con movimientos.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, box) {
              // Una posición por día activo, incluso si hay meses sin actividad.
              final width = math.max(
                box.maxWidth,
                axisWidth + dateWidth * days.length,
              );
              return SingleChildScrollView(
                key: const PageStorageKey('dashboard_daily_scroll'),
                scrollDirection: Axis.horizontal,
                primary: false,
                child: SizedBox(
                  width: width,
                  height: 218 + 38 * scale,
                  child: LineChart(
                    LineChartData(
                      minX: -0.5,
                      maxX: days.length - 0.5,
                      minY: lower,
                      maxY: upper,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: step,
                        getDrawingHorizontalLine: (y) => FlLine(
                          color: y == 0
                              ? scheme.outline
                              : scheme.outlineVariant.withValues(alpha: 0.55),
                          strokeWidth: y == 0 ? 1.5 : 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: step,
                            reservedSize: axisWidth,
                            minIncluded: false,
                            maxIncluded: false,
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _axis(value),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            reservedSize: 38 * scale,
                            minIncluded: false,
                            maxIncluded: false,
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: SizedBox(
                                width: (width - axisWidth) / days.length - 6,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    formatShortDate(days[value.toInt()].date),
                                    style: labelStyle,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchSpotThreshold: 24,
                        touchTooltipData: LineTouchTooltipData(
                          fitInsideHorizontally: true,
                          fitInsideVertically: true,
                          maxContentWidth: (box.maxWidth - axisWidth - 34)
                              .clamp(70.0, 160.0)
                              .toDouble(),
                          getTooltipColor: (_) => scheme.inverseSurface,
                          getTooltipItems: (touched) => [
                            for (final point in touched)
                              LineTooltipItem(
                                '${formatShortDate(days[point.spotIndex].date)}\n${MoneyFormat.soles(point.y)}',
                                TextStyle(
                                  color: scheme.onInverseSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: false,
                          color: scheme.primary,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                        ),
                      ],
                    ),
                    duration: Duration.zero,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Text(
            single
                ? 'Un día con movimientos. Toca el punto para consultar el saldo en soles.'
                : 'Toca un punto para ver el saldo en soles. Desliza para recorrer la serie.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
