import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_user.dart';
import '../../models/dashboard_models.dart';
import '../../services/pharma_service.dart';
import '../../utils/admin_orders_csv.dart';

/// Exporta únicamente los pedidos que el dashboard ya leyó de Firestore.
///
/// No realiza consultas nuevas, no eleva permisos y no escribe en Firebase.
/// Es una exportación operativa del período, NO una instantánea contable.
class RealOrdersCsvExportButton extends StatefulWidget {
  const RealOrdersCsvExportButton({
    super.key,
    required this.orders,
    required this.period,
    required this.origin,
    required this.loading,
  });

  final List<DashboardOrder> orders;
  final DateRange period;
  final DashboardOrigin origin;
  final bool loading;

  @override
  State<RealOrdersCsvExportButton> createState() =>
      _RealOrdersCsvExportButtonState();
}

class _RealOrdersCsvExportButtonState extends State<RealOrdersCsvExportButton> {
  static const _files = MethodChannel('pharmalab/report_files');
  bool _saving = false;

  bool get _canExport {
    final session = PharmaService.instance;
    return !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        session.usesFirebase &&
        session.currentUser?.role == UserRole.administrador &&
        session.currentUser?.active == true &&
        widget.origin == DashboardOrigin.firestore &&
        !widget.loading;
  }

  Future<void> _export() async {
    if (!_canExport || _saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exportar pedidos del panel'),
        content: const Text(
          'El CSV incluye los pedidos de este período que ya están '
          'cargados en el panel administrativo. Es una consulta operativa, '
          'no una instantánea contable: los datos pueden cambiar al '
          'actualizarse. Guarda y comparte el archivo solo con '
          'personal autorizado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !_canExport) return;

    setState(() => _saving = true);
    try {
      final file = AdminOrdersCsv.build(
        widget.orders,
        widget.period,
        filenamePrefix: 'pharmalab-pedidos',
        datesAreBoliviaWallTime: true,
      );
      if (file == null) {
        _notice('No hay pedidos con fecha registrada en este período.');
        return;
      }
      final saved = await _files.invokeMethod<bool>('saveCsv', {
        'filename': file.filename,
        'bytes': file.bytes,
      });
      if (saved == true) {
        final unit = file.rows == 1 ? 'pedido' : 'pedidos';
        _notice('CSV guardado · ${file.rows} $unit.');
      } else {
        _notice('Se canceló la exportación.');
      }
    } on FormatException {
      _notice('No se pudo generar el CSV: comprueba los importes y fechas.');
    } on PlatformException {
      _notice('No se pudo guardar el CSV en la ubicación elegida.');
    } on MissingPluginException {
      _notice('El selector de archivos no está disponible.');
    } catch (error) {
      debugPrint('No se pudo exportar el CSV administrativo: $error');
      _notice('No se pudo generar el CSV.');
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
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _saving ? null : _export,
        icon: const Icon(Icons.file_download_outlined),
        label: Text(_saving ? 'Guardando CSV…' : 'Exportar pedidos (CSV)'),
      ),
    );
  }
}
