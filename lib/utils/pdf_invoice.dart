import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

Future<void> sendWhatsAppWithPDF(File file, String phone, String name) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path)],
      text: "Halo $name, berikut invoice dari Alki Laundry.",
    ),
  );
}

Future<File?> generateInvoicePDF(Map<String, dynamic> data) async {
  final pdf = pw.Document();
  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  Uint8List logoData = Uint8List.fromList([]);
  try {
    final bytes = await rootBundle.load('assets/washing.png');
    logoData = bytes.buffer.asUint8List();
  } catch (_) {}

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => invoiceLayout(data, formatter, logoData),
    ),
  );

  final bytes = await pdf.save();

  if (kIsWeb) {
    await Printing.sharePdf(bytes: bytes, filename: "invoice.pdf");
    return null;
  }

  final dir = await getApplicationDocumentsDirectory();

  final safeName = (data['nama'] ?? "customer")
      .toString()
      .replaceAll(RegExp(r'[^\w\-]'), '_');

  final file = File("${dir.path}/invoice_$safeName.pdf");
  await file.writeAsBytes(bytes);

  return file;
}

Future<Uint8List> buildInvoicePdfBytes(Map<String, dynamic> data) async {
  final pdf = pw.Document();
  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  Uint8List logoData = Uint8List.fromList([]);
  try {
    final bytes = await rootBundle.load('assets/washing.png');
    logoData = bytes.buffer.asUint8List();
  } catch (_) {}

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => invoiceLayout(data, formatter, logoData),
    ),
  );

  return pdf.save();
}

bool isSatuan(String layanan) {
  return layanan.contains("Bed Cover") ||
      layanan.contains("Selimut") ||
      layanan.contains("Sprei") ||
      layanan == "Tas" ||
      layanan == "Boneka";
}

pw.Widget invoiceLayout(
  Map<String, dynamic> data,
  NumberFormat formatter,
  Uint8List logoData,
) {
  final layanan = data['layanan'].toString().split('|');
  final qty = data['berat'].toString().split('|');
  final harga = data['harga'].toString().split('|');
  final desc = (data['deskripsi'] ?? "").toString().split('|');

  final rows = <pw.TableRow>[];

  for (int i = 0; i < layanan.length; i++) {
    final l = layanan[i];
    final q = qty[i];
    final h = int.tryParse(harga[i]) ?? 0;

    final qVal = double.tryParse(q.replaceAll(",", ".")) ?? 0;
    final subtotal = qVal * h;

    final qtyDisplay = isSatuan(l)
        ? qVal.toInt().toString()
        : (qVal % 1 == 0 ? qVal.toInt().toString() : qVal.toString());

    rows.add(
      pw.TableRow(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(4),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(l, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                if (i < desc.length && desc[i].trim().isNotEmpty)
                  pw.Text(
                    desc[i],
                    style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                  ),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(4),
            child: pw.Text(qtyDisplay),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(4),
            child: pw.Text(formatter.format(h)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(4),
            child: pw.Text(formatter.format(subtotal)),
          ),
        ],
      ),
    );
  }

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _header(logoData),
      pw.SizedBox(height: 20),
      _infoPelanggan(data),
      pw.SizedBox(height: 16),
      _table(rows),
      pw.SizedBox(height: 20),
      pw.Text(
        "Total Bayar: ${formatter.format(data['total'])}",
        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 30),
      pw.Divider(),
      pw.Center(
        child: pw.Text(
          "Terima kasih telah menggunakan layanan Alki Laundry",
          style: pw.TextStyle(fontSize: 12),
        ),
      ),
    ],
  );
}

pw.Widget _header(Uint8List logoData) {
  final start = PdfColor.fromInt(0xFF1E88E5);
  final end = PdfColor.fromInt(0xFF42A5F5);

  return pw.Container(
    padding: const pw.EdgeInsets.all(20),
    decoration: pw.BoxDecoration(
      gradient: pw.LinearGradient(
        colors: [start, end],
        begin: pw.Alignment.topLeft,
        end: pw.Alignment.bottomRight,
      ),
      borderRadius: pw.BorderRadius.circular(10),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              "ALKI LAUNDRY",
              style: pw.TextStyle(
                fontSize: 26,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
            pw.Text(
              "Profesional, Cepat, Terpercaya",
              style: pw.TextStyle(fontSize: 12, color: PdfColors.white),
            ),
          ],
        ),
        pw.Container(
          height: 60,
          width: 60,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            color: PdfColors.white,
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Image(pw.MemoryImage(logoData)),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _infoPelanggan(Map<String, dynamic> data) {
  final s = pw.TextStyle(fontSize: 14);

  return pw.Row(
    children: [
      pw.Container(
        width: 130,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text("Nama Pelanggan", style: s),
            pw.SizedBox(height: 4),
            pw.Text("Nomor HP", style: s),
            pw.SizedBox(height: 4),
            pw.Text("Tanggal", style: s),
          ],
        ),
      ),
      pw.Container(
        width: 10,
        child: pw.Column(
          children: [
            pw.Text(":", style: s),
            pw.SizedBox(height: 4),
            pw.Text(":", style: s),
            pw.SizedBox(height: 4),
            pw.Text(":", style: s),
          ],
        ),
      ),
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(data['nama'].toString(), style: s),
            pw.SizedBox(height: 4),
            pw.Text(data['hp'].toString(), style: s),
            pw.SizedBox(height: 4),
            pw.Text(data['tanggal'].toString().substring(0, 10), style: s),
          ],
        ),
      )
    ],
  );
}

pw.Widget _table(List<pw.TableRow> rows) {
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey500, width: 1),
    columnWidths: {
      0: const pw.FlexColumnWidth(3),
      1: const pw.FlexColumnWidth(1),
      2: const pw.FlexColumnWidth(2),
      3: const pw.FlexColumnWidth(2),
    },
    children: [
      pw.TableRow(
        decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFBBDEFB)),
        children: [
          _th("Layanan"),
          _th("Qty"),
          _th("Harga"),
          _th("Total"),
        ],
      ),
      ...rows,
    ],
  );
}

pw.Widget _th(String text) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(text, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
  );
}

Future<void> generateFullRekapPDF(
    List<Map<String, dynamic>> data, DateTime start, DateTime end) async {
  final pdf = pw.Document();
  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFF1E88E5)),
          child: pw.Text(
            "REKAP TRANSAKSI ALKI LAUNDRY",
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          "Periode: ${DateFormat('dd/MM/yyyy').format(start)} - ${DateFormat('dd/MM/yyyy').format(end)}",
          style: pw.TextStyle(fontSize: 14),
        ),
        pw.SizedBox(height: 20),
        pw.Table.fromTextArray(
          headers: ["Nama", "Layanan", "Qty", "Total"],
          headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFBBDEFB)),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          data: data
              .map(
                (e) => [
                  e['nama'],
                  e['layanan'],
                  e['berat'].toString(),
                  formatter.format(e['total']),
                ],
              )
              .toList(),
        ),
        pw.SizedBox(height: 20),
        pw.Text(
          "Total Pendapatan: ${formatter.format(
            data.fold(0, (sum, e) => sum + (int.tryParse(e['total'].toString()) ?? 0)),
          )}",
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
        ),
      ],
    ),
  );

  await Printing.layoutPdf(onLayout: (_) async => pdf.save());
}
