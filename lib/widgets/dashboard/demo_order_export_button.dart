import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_user.dart';
import '../../models/dashboard_models.dart';
import '../../services/pharma_service.dart';
import '../../utils/admin_orders_csv.dart';

/// Disponible solo para el flujo administrativo local con pedidos ficticios.
class DemoOrderExportButton extends StatefulWidget {
  const DemoOrderExportButton({
    super.key,
    required this.orders,
    required this.period,
    required this.origin,
  });

  final List<DashboardOrder> orders;
  final DateRange period;
  final DashboardOrigin origin;

  @override
  State<DemoOrderExportButton> createState() => _DemoOrderExportButtonState();
}

class _DemoOrderExportButtonState extends State<DemoOrderExportButton> {
  static const _files = MethodChannel('pharmalab/report_files');
  bool _saving = false;

  bool get _canExport {
    final session = PharmaService.instance;
    return !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        !session.usesFirebase &&
        session.currentUser?.role == UserRole.administrador &&
        widget.origin == DashboardOrigin.local;
  }

  Future<void> _export() async {
    if (!_canExport || _saving) return;
    setState(() => _saving = true);
    try {
      final file = AdminOrdersCsv.build(widget.orders, widget.period);
      if (file == null) {
        _notice('No hay pedidos de demostración en este período.');
        return;
      }
      final saved = await _files.invokeMethod<bool>('saveCsv', {
        'filename': file.filename,
        'bytes': file.bytes,
      });
      if (saved == true) {
        final unit = file.rows == 1 ? 'pedido' : 'pedidos';
        _notice('CSV demo guardado · ${file.rows} $unit.');
      }
    } on FormatException {
      _notice('No se pudo generar el CSV. Revisa el período y los importes.');
    } on PlatformException {
      _notice('No se pudo guardar el CSV en la ubicación elegida.');
    } on MissingPluginException {
      _notice(
        'El selector de archivos no está disponible en esta instalación.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canExport) return const SizedBox.shrink();
    return OutlinedButton(
      onPressed: _saving ? null : _export,
      child: Text(_saving ? 'Guardando CSV…' : 'Exportar pedidos demo (CSV)'),
    );
  }
}
