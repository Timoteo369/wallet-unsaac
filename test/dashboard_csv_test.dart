import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/data/dashboard_csv.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

void main() {
  String encode(List<String> names) => DashboardCsv.encode(
    DashboardCalculator.build(
      WalletSummary(
        movements: [
          for (final (i, name) in names.indexed)
            Movement(
              id: '$i',
              title: 'Privado',
              category: name,
              amount: 10.50,
              type: MovementType.expense,
              date: DateTime(2026),
            ),
        ],
      ),
    ),
  );
  test(
    'Vacío solo contiene cabecera',
    () => expect(encode([]), 'Categoría,Total\r\n'),
  );
  test('Agrupa y protege comas, comillas, saltos y caracteres locales', () {
    const name = 'Café, "té"\ny pan';
    expect(
      encode([name, name]),
      'Categoría,Total\r\n"Café, ""té""\ny pan",21.00\r\n',
    );
  });
  test('Mantiene categorías individuales aunque la leyenda agrupe', () {
    final csv = encode([for (var i = 0; i < 9; i++) 'Grupo $i']);
    expect(csv.trim().split('\r\n'), hasLength(10));
    expect(csv, isNot(contains('Privado')));
  });
  test('Neutraliza fórmulas en categorías', () {
    for (final name in ['=1', '  +2', '-3', '@dato']) {
      expect(encode([name]), contains("\"'$name\""));
    }
  });
}
