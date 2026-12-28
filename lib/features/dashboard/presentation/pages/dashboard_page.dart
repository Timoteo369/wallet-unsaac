import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import '../../data/dashboard_csv.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import '../../domain/entities/dashboard_data.dart';
import '../widgets/dashboard_charts.dart';

typedef _Source = ({WalletSummary? summary, String? error});

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Panel financiero')),
    body: SafeArea(
      child: BlocSelector<MovementsBloc, MovementsState, _Source>(
        selector: (state) => switch (state) {
          MovementsReady(:final summary) => (summary: summary, error: null),
          MovementsFailure(:final message, :final summary) => (
            summary: message == MovementsBloc.loadFailureMessage
                ? null
                : summary,
            error: message,
          ),
          _ => (summary: null, error: null),
        },
        builder: (_, source) => _Panel(source: source),
      ),
    ),
  );
}

class _Panel extends StatefulWidget {
  const _Panel({required this.source});
  final _Source source;

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  DashboardFilter filter = const DashboardFilter();
  DashboardData? data;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void didUpdateWidget(_Panel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source.summary != widget.source.summary) _calculate();
  }

  void _calculate() {
    final summary = widget.source.summary;
    data = summary == null
        ? null
        : DashboardCalculator.build(summary, filter: filter);
  }

  void _apply(DashboardFilter next) {
    if (next.type == filter.type &&
        next.from == filter.from &&
        next.to == filter.to) {
      return;
    }
    setState(() {
      filter = next;
      _calculate();
    });
  }

  Future<void> _copyCsv(DashboardData summary) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Copiar resumen CSV?'),
        content: const Text(
          'Se copiarán categorías y totales en soles de los filtros activos. Otras aplicaciones pueden leer el portapapeles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Copiar'),
          ),
        ],
      ),
    );
    if (!mounted ||
        approved != true ||
        context.read<PrivacyCubit>().state.isHidden ||
        data != summary) {
      return;
    }
    String notice;
    try {
      await Clipboard.setData(
        ClipboardData(text: DashboardCsv.encode(summary)),
      );
      notice = 'Resumen CSV copiado';
    } on Exception {
      notice = 'No se pudo copiar el resumen. Vuelve a intentarlo.';
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(notice)));
    }
  }

  Future<void> _selectDates() async {
    final today = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      currentDate: today,
      initialDateRange: filter.from == null
          ? null
          : DateTimeRange(start: filter.from!, end: filter.to!),
      helpText: 'Selecciona el período',
      saveText: 'Aplicar',
      confirmText: 'Aplicar',
      cancelText: 'Cancelar',
      fieldStartLabelText: 'Desde',
      fieldEndLabelText: 'Hasta',
    );
    if (range != null && mounted) {
      _apply(
        DashboardFilter(type: filter.type, from: range.start, to: range.end),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.source.error;
    if (error != null && data == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.cloud_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(error, textAlign: TextAlign.center),
              FilledButton.icon(
                onPressed: () =>
                    context.read<MovementsBloc>().add(const MovementsStarted()),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    final result = data;
    if (result == null) return const Center(child: CircularProgressIndicator());

    final hidden = context.select((PrivacyCubit cubit) => cubit.state.isHidden);
    final theme = Theme.of(context);
    final period = filter.from == null
        ? 'Todo el período'
        : '${formatShortDate(filter.from!)} – ${formatShortDate(filter.to!)}';
    return SingleChildScrollView(
      key: const PageStorageKey('dashboard_scroll'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(error),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (type, label) in const [
                    (null, 'Todos'),
                    (MovementType.income, 'Ingresos'),
                    (MovementType.expense, 'Egresos'),
                  ])
                    ChoiceChip(
                      key: Key('dashboard_filter_${type?.name ?? 'all'}'),
                      label: Text(label),
                      selected: filter.type == type,
                      showCheckmark: false,
                      onSelected: (_) => _apply(filter.withType(type)),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      key: const Key('dashboard_range'),
                      onPressed: _selectDates,
                      icon: const Icon(Icons.date_range_outlined),
                      label: Text(period),
                    ),
                  ),
                  if (filter.from != null)
                    IconButton(
                      tooltip: 'Quitar fechas',
                      key: const Key('dashboard_clear_range'),
                      onPressed: () =>
                          _apply(DashboardFilter(type: filter.type)),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              _Overview(data: result, hidden: hidden),
              if (!hidden && !result.isEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('dashboard_csv'),
                    icon: const Icon(Icons.content_copy_outlined),
                    label: const Text('Copiar resumen CSV'),
                    onPressed: () => _copyCsv(result),
                  ),
                ),
              if (!hidden && result.comparison != null)
                _ExpenseChange(comparison: result.comparison!),
              const SizedBox(height: 16),
              if (hidden)
                Center(
                  child: Text(
                    'Gráficas ocultas por privacidad',
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              else if (result.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'No hay movimientos para estos filtros.',
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                LayoutBuilder(
                  builder: (context, box) {
                    final pie = CategoryChart(data: result);
                    final bars = MonthlyChart(months: result.byMonth);
                    if (box.maxWidth >= 820) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: pie),
                          const SizedBox(width: 12),
                          Expanded(child: bars),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [pie, const SizedBox(height: 12), bars],
                    );
                  },
                ),
                const SizedBox(height: 12),
                DailyBalanceChart(days: result.byDay),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.data, required this.hidden});
  final DashboardData data;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    String amount(double n) => hidden ? 'S/ ••••••' : MoneyFormat.soles(n);
    Widget metric(String name, double value, IconData icon, Color color) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(name, style: theme.textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(amount(value), style: theme.textTheme.titleMedium),
            ),
          ],
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Saldo del período',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: hidden ? 'Mostrar importes' : 'Ocultar importes',
                  onPressed: () => context.read<PrivacyCubit>().toggle(),
                  icon: Icon(
                    hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amount(data.balance),
                key: const Key('dashboard_balance'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            ),
            Text(
              '${data.movementCount} ${data.movementCount == 1 ? 'movimiento' : 'movimientos'}',
              key: const Key('dashboard_count'),
            ),
            const Divider(height: 26),
            Row(
              children: [
                Expanded(
                  child: metric(
                    'Ingresos',
                    data.income,
                    Icons.south_west,
                    colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: metric(
                    'Egresos',
                    data.expenses,
                    Icons.north_east,
                    colors.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseChange extends StatelessWidget {
  const _ExpenseChange({required this.comparison});
  final ExpenseComparison comparison;

  @override
  Widget build(BuildContext context) {
    final change = comparison.percentage;
    final colors = Theme.of(context).colorScheme;
    final current = comparison.month;
    final previous = comparison.previousMonth;
    String label(DateTime day) =>
        '${day.month.toString().padLeft(2, '0')}/${day.year}';
    final up = change != null && change > 0;
    final down = change != null && change < 0;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: ListTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Variación de egresos'),
            Text(
              change == null
                  ? 'Sin base de comparación'
                  : '${up ? '+' : ''}${change.toStringAsFixed(2)} %',
              key: const Key('expense_change'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        subtitle: Text(
          'Mes filtrado ${label(current)} frente a ${label(previous)} completo\n${MoneyFormat.soles(comparison.currentCents / 100)} frente a ${MoneyFormat.soles(comparison.previousCents / 100)}',
        ),
        leading: Icon(
          up
              ? Icons.arrow_upward
              : down
              ? Icons.arrow_downward
              : Icons.remove,
          color: up
              ? colors.error
              : down
              ? colors.primary
              : colors.onSurfaceVariant,
        ),
        isThreeLine: true,
      ),
    );
  }
}
