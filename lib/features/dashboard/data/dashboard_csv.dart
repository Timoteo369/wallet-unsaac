import '../domain/entities/dashboard_data.dart';

abstract final class DashboardCsv {
  static String encode(DashboardData data) {
    final output = StringBuffer('Categoría,Total\r\n');
    for (final item in data.byCategory) {
      var name = item.category;
      // Las comillas CSV por sí solas no neutralizan fórmulas de hoja de cálculo.
      if (RegExp(r'^[\s\uFEFF]*[=+@-]|^[\t\r\n]').hasMatch(name)) {
        name = "'$name";
      }
      final escaped = name.replaceAll('"', '""');
      output.writeln('"$escaped",${item.total.toStringAsFixed(2)}\r');
    }
    return output.toString();
  }
}
