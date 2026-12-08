import 'dart:math';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/progress_store.dart';

/// Builds certificates on the device. No network or server is involved.
class CertificateService {
  CertificateService._();

  static const _brandBlue = PdfColor.fromInt(0xFF025FDB);
  static const _brandDark = PdfColor.fromInt(0xFF1F2937);
  static const _muted = PdfColor.fromInt(0xFF6B7280);
  static const _border = PdfColor.fromInt(0xFFE5E7EB);

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// A readable ID such as LCB-20261208-K7Q2M9. Random enough to tell certificates apart.
  static String newCertificateId(DateTime now) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final code = List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
    final stamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    return 'LCB-$stamp-$code';
  }

  static String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  static Future<Uint8List> buildPdf(IssuedCertificate cert) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _brandBlue, width: 6),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(14)),
          ),
          padding: const pw.EdgeInsets.all(9),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _brandBlue, width: 1.5),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(9)),
            ),
            padding: const pw.EdgeInsets.fromLTRB(48, 34, 48, 30),
            child: pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Container(
                      width: 26,
                      height: 26,
                      alignment: pw.Alignment.center,
                      decoration: const pw.BoxDecoration(color: _brandBlue, shape: pw.BoxShape.circle),
                      child: pw.Text('LCB',
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 7, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Text(
                      'LEARN COMPUTER BASICS',
                      style: pw.TextStyle(color: _brandBlue, fontSize: 14, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                pw.Spacer(flex: 2),
                pw.Text(
                  'Certificate of Completion',
                  style: pw.TextStyle(color: _brandDark, fontSize: 42, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 10),
                pw.Container(width: 140, height: 4, color: _brandBlue),
                pw.Spacer(flex: 1),
                pw.Text('This certifies that', style: const pw.TextStyle(color: _muted, fontSize: 18)),
                pw.SizedBox(height: 10),
                pw.Container(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(bottom: pw.BorderSide(color: _border, width: 2)),
                  ),
                  child: pw.Text(
                    cert.name,
                    style: pw.TextStyle(color: _brandDark, fontSize: 50, fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'has completed every chapter and passed the final test of the course.',
                  style: const pw.TextStyle(color: _brandDark, fontSize: 18),
                ),
                pw.Spacer(flex: 3),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Expanded(
                      child: _pdfMeta('Date issued', formatDate(cert.issuedAt), alignEnd: false),
                    ),
                    pw.Container(
                      width: 90,
                      height: 90,
                      decoration: const pw.BoxDecoration(color: _brandBlue, shape: pw.BoxShape.circle),
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        'CERTIFIED',
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Expanded(
                      child: _pdfMeta('Certificate ID', cert.id, alignEnd: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _pdfMeta(String label, String value, {required bool alignEnd}) {
    return pw.Column(
      crossAxisAlignment: alignEnd ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label.toUpperCase(), style: const pw.TextStyle(color: _muted, fontSize: 10)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: pw.TextStyle(color: _brandDark, fontSize: 15, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }
}
