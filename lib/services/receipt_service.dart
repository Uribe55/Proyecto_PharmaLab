import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/order.dart';
import '../utils/formatters.dart';

/// Genera el comprobante PDF de un pedido con los datos históricos guardados.
///
/// No consulta el catálogo ni recalcula precios: usa las líneas y el total
/// registrados en el pedido para que el documento no cambie con el tiempo.
class ReceiptService {
  ReceiptService._();

  static final ReceiptService instance = ReceiptService._();

  /// Construye el PDF en memoria (sin tocar disco) para poder probarlo.
  Future<Uint8List> build(PharmacyOrder order) async {
    final theme = await _loadTheme();
    final logo = await _loadLogo();
    final document = pw.Document(
      title: 'Comprobante ${order.number}',
      author: 'PharmaLab',
      subject: 'Comprobante de pedido',
    );
    final date = order.createdAtKnown
        ? formatOrderDate(order.createdAt)
        : 'Fecha no registrada';

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: theme,
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.8),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (logo != null)
                    pw.SvgImage(
                      svg: logo,
                      height: 34,
                      fit: pw.BoxFit.contain,
                    )
                  else
                    pw.Text(
                      'PharmaLab',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Insumos y equipos de laboratorio',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'COMPROBANTE DE PEDIDO',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(order.number, style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.grey400, width: 0.8),
            ),
          ),
          child: pw.Text(
            'Documento generado desde la aplicación. No constituye factura '
            'fiscal. Página ${context.pageNumber} de ${context.pagesCount}.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 16),
          _section('Datos del pedido', [
            _row('Pedido', order.number),
            _row('Fecha', date),
            _row('Estado', order.status.label),
            if (order.deliveredAt != null)
              _row('Entrega efectiva', formatOrderDate(order.deliveredAt!)),
          ]),
          pw.SizedBox(height: 14),
          _section('Entrega', [
            _row('Farmacia', order.pharmacyName),
            _row('Dirección', order.address),
            _row('Contacto', '${order.contactName} · ${order.contactPhone}'),
            if (order.notes.trim().isNotEmpty)
              _row('Observaciones', order.notes.trim()),
          ]),
          pw.SizedBox(height: 18),
          pw.Text(
            'Productos',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Producto',
              'Presentación',
              'Cant.',
              'P. unitario',
              'Subtotal',
            ],
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            columnWidths: {
              0: const pw.FlexColumnWidth(3.2),
              1: const pw.FlexColumnWidth(2.2),
              2: const pw.FlexColumnWidth(0.8),
              3: const pw.FlexColumnWidth(1.5),
              4: const pw.FlexColumnWidth(1.5),
            },
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            data: [
              for (final item in order.items)
                [
                  item.name,
                  item.presentation,
                  '${item.quantity}',
                  formatBs(item.unitPrice),
                  formatBs(item.subtotal),
                ],
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              child: pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(
                    'TOTAL  ',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    formatBs(order.total),
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Los importes corresponden a los datos registrados al momento del '
            'pedido y no se recalculan con el catálogo actual.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
    return document.save();
  }

  /// Carga Noto Sans (licencia OFL) para que el PDF admita acentos, “µ” y
  /// cualquier carácter Unicode de los datos históricos.
  Future<pw.ThemeData> _loadTheme() async {
    try {
      final regular = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
      );
      final bold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
      );
      return pw.ThemeData.withFont(base: regular, bold: bold);
    } catch (_) {
      // Si el recurso no está disponible, el PDF sigue generándose con la
      // fuente incorporada para no bloquear la entrega.
      return pw.ThemeData.base();
    }
  }

  /// Logo vectorial de la marca. Se mantiene la proporción original.
  Future<String?> _loadLogo() async {
    try {
      return await rootBundle.loadString('assets/images/PharmaLab_logo.svg');
    } catch (_) {
      return null;
    }
  }

  /// Genera el PDF y abre la hoja de compartir del sistema.
  Future<void> share(PharmacyOrder order) async {
    final bytes = await build(order);
    final directory = await getTemporaryDirectory();
    final safeNumber = order.number.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final file = File('${directory.path}/comprobante_$safeNumber.pdf');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Comprobante ${order.number} · PharmaLab',
        text: 'Comprobante del pedido ${order.number}.',
      ),
    );
  }

  pw.Widget _section(String title, List<pw.Widget> rows) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blue900,
        ),
      ),
      pw.SizedBox(height: 6),
      ...rows,
    ],
  );

  pw.Widget _row(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 110,
          child: pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ),
        pw.Expanded(
          child: pw.Text(value, style: const pw.TextStyle(fontSize: 9.5)),
        ),
      ],
    ),
  );
}
