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

class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.months});
  final List<MonthlyTotal> months;

  static String _axis(double value) {
    for (final (scale, unit) in const [
      (1e9, 'mil M'),
      (1e6, 'M'),
      (1e3, 'k'),
    ]) {
      if (value >= scale) return '${(value / scale).toStringAsFixed(1)}$unit';
    }
    return value.toStringAsFixed(value < 1 && value > 0 ? 3 : 2);
  }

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
