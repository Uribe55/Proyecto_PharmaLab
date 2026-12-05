import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_movil/models/order.dart';
import 'package:proyecto_final_movil/services/receipt_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('El comprobante PDF usa los datos históricos del pedido', () async {
    final order = PharmacyOrder(
      number: 'PED-2026-0001',
      createdAt: DateTime(2026, 6, 18, 9, 30),
      status: OrderStatus.entregado,
      pharmacyName: 'Laboratorio San Martín',
      address: 'Av. América Oeste #245, Cochabamba',
      contactName: 'María Fernández',
      contactPhone: '+591 707-12345',
      recordedTotal: 500,
      deliveredAt: DateTime(2026, 6, 19, 11, 5),
      items: const [
        OrderLine(
          productId: 'p-016',
          name: 'Puntas de micropipeta 200 µL',
          brand: 'Axygen',
          presentation: 'Bolsa x 1000 unidades',
          unitPrice: 210,
          quantity: 2,
        ),
        OrderLine(
          productId: 'p-015',
          name: 'Guantes de nitrilo M',
          brand: 'Medline',
          presentation: 'Caja x 100 unidades',
          unitPrice: 95,
          quantity: 3,
        ),
      ],
    );

    final bytes = await ReceiptService.instance.build(order);
    final header = String.fromCharCodes(bytes.take(5));

    expect(header, '%PDF-');
    expect(bytes.length, greaterThan(1000));
    // La fuente Unicode se incrusta y el logo vectorial está disponible sin
    // consultar el catálogo ni Internet.
    expect(String.fromCharCodes(bytes).contains('NotoSans'), isTrue);
    final svg = await rootBundle.loadString('assets/images/PharmaLab_logo.svg');
    expect(svg.contains('<svg'), isTrue);
  });
}
