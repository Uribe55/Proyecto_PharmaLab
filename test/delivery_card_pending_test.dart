import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/data/repositories/logistics_repository.dart';
import 'package:proyecto_final_movil/models/order_lifecycle.dart';
import 'package:proyecto_final_movil/services/sync_service.dart';
import 'package:proyecto_final_movil/widgets/delivery_card.dart';

PendingDelivery _pending({String? conflict, String? lastError}) {
  final action = PendingDelivery(
    id: 'evento-1',
    orderNumber: 'PED-2026-0001',
    action: OrderAction.deliver,
    registeredAt: DateTime(2026, 12, 4, 10),
    actorId: 'uid-rep',
    attemptId: null,
  );
  action.conflict = conflict;
  action.lastError = lastError;
  return action;
}

DeliveryRecord _delivery() => DeliveryRecord('ENT-1', {
  'pedido_numero': 'PED-2026-0001',
  'estado': 'en_ruta',
  'direccion': 'Av. América Oeste #245',
});

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('La tarjeta muestra el evento pendiente de sincronizar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        DeliveryCard(
          delivery: _delivery(),
          pending: _pending(),
        ),
      ),
    );
    expect(find.text('Pendiente de sincronizar'), findsOneWidget);
    expect(
      find.textContaining('Guardada en el teléfono'),
      findsOneWidget,
    );
  });

  testWidgets('La tarjeta muestra el conflicto y su motivo', (tester) async {
    await tester.pumpWidget(
      _wrap(
        DeliveryCard(
          delivery: _delivery(),
          pending: _pending(conflict: 'La entrega ya fue cerrada.'),
        ),
      ),
    );
    expect(find.text('Conflicto de sincronización'), findsOneWidget);
    expect(find.text('La entrega ya fue cerrada.'), findsOneWidget);
  });

  testWidgets('La tarjeta muestra el último error de reintento', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        DeliveryCard(
          delivery: _delivery(),
          pending: _pending(lastError: 'Sin conexión.'),
        ),
      ),
    );
    expect(find.text('Reintento pendiente'), findsOneWidget);
    expect(find.text('Sin conexión.'), findsOneWidget);
  });

  testWidgets('Sin evento pendiente no se muestra el bloque de estado', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(DeliveryCard(delivery: _delivery())));
    expect(find.text('Pendiente de sincronizar'), findsNothing);
    expect(find.text('Conflicto de sincronización'), findsNothing);
  });
}
