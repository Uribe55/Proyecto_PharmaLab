import 'dart:convert';
import 'dart:typed_data';

import '../models/dashboard_models.dart';
import 'bolivia_time.dart';

/// Exportación de pedidos ya cargados en el panel administrativo.
/// La autorización y el origen confiable se validan en cada botón de UI.
class AdminOrdersCsv {
  const AdminOrdersCsv._();

  static final _formula = RegExp(r'^[\s\uFEFF]*[=+\-@]|^[\t\r\n]');
  static final _quotes = RegExp(r'[";\r\n]');

  static ({String filename, Uint8List bytes, int rows})? build(
    Iterable<DashboardOrder> orders,
    DateRange period, {
    String filenamePrefix = 'pharmalab-demo-pedidos',
    bool datesAreBoliviaWallTime = false,
  }) {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(filenamePrefix)) {
      throw const FormatException('Prefijo de archivo inválido.');
    }
    if (period.end.isBefore(period.start)) {
      throw const FormatException('El período está invertido.');
    }

    final csv = StringBuffer('\uFEFF')
      ..write(
        'pedido;fecha_creacion_bolivia;estado;lineas;unidades;importe_bob;fuente_importe\r\n',
      );
    var rows = 0;
    for (final order in orders) {
      final instant = order.createdAt;
      if (instant == null) continue;
      // El repositorio remoto ya normaliza sus fechas a hora de pared.
      final created = datesAreBoliviaWallTime
          ? instant
          : BoliviaTime.fromInstant(instant);
      if (!period.contains(created)) continue;

      final hasLines = order.items.isNotEmpty;
      final total = order.declaredTotal ?? (hasLines ? order.total : null);
      if (total != null && !total.isFinite) {
        throw const FormatException('El importe debe ser finito.');
      }

      final cells = [
        _text(order.number),
        '${created.toIso8601String().split('.').first}-04:00',
        _text(order.status.label),
        if (hasLines) '${order.items.length}' else '',
        if (hasLines) '${order.totalUnits}' else '',
        total?.toStringAsFixed(2) ?? '',
        if (order.declaredTotal != null)
          'registrado'
        else if (hasLines)
          'calculado_lineas'
        else
          '',
      ];
      csv
        ..write(cells.join(';'))
        ..write('\r\n');
      rows++;
    }

    if (rows == 0) return null;
    return (
      filename:
          '${filenamePrefix}_${_day(period.start)}_${_day(period.end)}.csv',
      bytes: Uint8List.fromList(utf8.encode(csv.toString())),
      rows: rows,
    );
  }

  static String _text(String value) {
    final safe = _formula.hasMatch(value) ? "'$value" : value;
    return _quotes.hasMatch(safe) ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  static String _day(DateTime date) => date.toIso8601String().split('T').first;
}
