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
        margin: const pw.EdgeInsets.all(36),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _brandBlue, width: 6),
          ),
          padding: const pw.EdgeInsets.all(40),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                'Learn Computer Basics',
                style: pw.TextStyle(color: _brandBlue, fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 18),
              pw.Text(
                'CERTIFICATE OF COMPLETION',
                style: pw.TextStyle(color: _brandDark, fontSize: 30, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 24),
              pw.Text('This certifies that', style: const pw.TextStyle(color: _muted, fontSize: 16)),
              pw.SizedBox(height: 10),
              pw.Text(
                cert.name,
                style: pw.TextStyle(color: _brandDark, fontSize: 36, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 14),
              pw.Text(
                'has completed every chapter and passed the final test of the course.',
                style: const pw.TextStyle(color: _brandDark, fontSize: 16),
              ),
              pw.Spacer(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Date issued', style: const pw.TextStyle(color: _muted, fontSize: 12)),
                      pw.Text(formatDate(cert.issuedAt),
                          style: pw.TextStyle(color: _brandDark, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Certificate ID', style: const pw.TextStyle(color: _muted, fontSize: 12)),
                      pw.Text(cert.id,
                          style: pw.TextStyle(color: _brandDark, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return doc.save();
  }
}
