import 'dart:async';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/trash_repository.dart';

/// Implementación de demostración con datos en memoria.
///
/// Simula latencia de red para que la interfaz muestre un estado de carga real.
/// Los cambios se mantienen en memoria mientras exista el repositorio.
/// Al reiniciar la aplicación, se recuperan los datos de demostración.
class InMemoryWalletRepository implements WalletRepository, TrashRepository {
  InMemoryWalletRepository({
    this.latency = const Duration(milliseconds: 350),
    List<Movement>? movements,
  }) : _movements = List<Movement>.of(movements ?? _demoMovements);

  final Duration latency;
  final List<Movement> _movements;
  final StreamController<WalletSummary> _changes =
      StreamController<WalletSummary>.broadcast();

  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.multi((controller) {
        final subscription = _changes.stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
        controller.onCancel = subscription.cancel;
        controller.add(_snapshot());
      });

  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final range = MonthRange.forMonth(month);
    return watchSummary().map((summary) {
      final movements =
          summary.movements
              .where((movement) => range.contains(movement.date))
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return WalletSummary(movements: List<Movement>.unmodifiable(movements));
    }).distinct();
  }

  Future<void> dispose() => _changes.close();

  /// Obtiene el resumen financiero actual.
  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  /// Agrega un movimiento a la billetera.
  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();

    _movements.add(movement);
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  /// Elimina los movimientos que tengan el identificador indicado.
  ///
  /// Si el identificador no existe, la lista permanece igual.
  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    return softDelete(movementId);
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere(
      (movement) => movement.id == movementId && !movement.isDeleted,
    );
    if (index != -1) {
      _movements[index] = _movements[index].copyWith(deletedAt: DateTime.now());
    }
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  /// Actualiza un movimiento existente utilizando su identificador.
  ///
  /// Mantiene la posición del movimiento dentro del historial
  /// y devuelve un resumen financiero actualizado.
  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    // Simular la latencia de una operación de almacenamiento.
    await _simulateNetwork();

    // Buscar la posición del movimiento mediante su identificador.
    final index = _movements.indexWhere((item) => item.id == movement.id);

    // Evitar modificar el historial si el movimiento no existe.
    if (index == -1 || _movements[index].isDeleted) {
      throw WalletException(
        'No se encontró el movimiento con ID ${movement.id}',
      );
    }

    // Reemplazar el movimiento en su posición original.
    _movements[index] = movement;

    // Devolver una copia inmutable del resumen actualizado.
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  /// Vacía completamente el historial de movimientos.
  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();

    final deletedAt = DateTime.now();
    for (var index = 0; index < _movements.length; index++) {
      if (!_movements[index].isDeleted) {
        _movements[index] = _movements[index].copyWith(deletedAt: deletedAt);
      }
    }
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  /// Simula el tiempo de respuesta de una operación de red.
  ///
  /// En las pruebas utilizaremos Duration.zero para evitar esperas.
  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  /// Construye una vista inmutable del resumen financiero.
  ///
  /// Impide modificar directamente la lista desde la interfaz.
  WalletSummary _snapshot() {
    return WalletSummary(
      movements: List<Movement>.unmodifiable(
        _movements.where((movement) => !movement.isDeleted),
      ),
    );
  }

  /// Permite reconstruir la papelera local sin alterar los identificadores.
  List<Movement> get archivedMovements => List<Movement>.unmodifiable(
    _movements.where((movement) => movement.isDeleted),
  );

  @override
  Stream<List<Movement>> watchTrash() =>
      Stream<List<Movement>>.multi((controller) {
        final subscription = _changes.stream.listen(
          (_) => controller.add(archivedMovements),
          onError: controller.addError,
          onDone: controller.close,
        );
        controller.onCancel = subscription.cancel;
        controller.add(archivedMovements);
      });

  @override
  Future<List<Movement>> loadTrash() async {
    await _simulateNetwork();
    return archivedMovements;
  }

  @override
  Future<WalletSummary> restoreMovement(String id) async {
    await _simulateNetwork();
    final index = _movements.indexWhere(
      (item) => item.id == id && item.isDeleted,
    );
    if (index < 0) {
      throw WalletException('Movimiento no encontrado en papelera.');
    }
    final original = _movements[index];
    _movements[index] = Movement(
      id: original.id,
      title: original.title,
      category: original.category,
      amount: original.amount,
      type: original.type,
      date: original.date,
      createdAt: original.createdAt,
      createdBy: original.createdBy,
      updatedAt: DateTime.now(),
    );
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  static final List<Movement> _demoMovements = <Movement>[
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
    Movement(
      id: 'tx-002',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    ),
    Movement(
      id: 'tx-003',
      title: 'Venta de apuntes',
      category: 'Ingreso extra',
      amount: 120,
      type: MovementType.income,
      date: DateTime(2026, 11, 5),
    ),
    Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
    ),
    Movement(
      id: 'tx-005',
      title: 'Pasajes al campus',
      category: 'Transporte',
      amount: 48,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-006',
      title: 'Almuerzo en el comedor',
      category: 'Alimentación',
      amount: 7.50,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-007',
      title: 'Plan de internet',
      category: 'Servicios',
      amount: 89.90,
      type: MovementType.expense,
      date: DateTime(2026, 11, 7),
    ),
  ];
}
