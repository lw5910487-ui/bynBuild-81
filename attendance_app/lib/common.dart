import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'store.dart';

Future<void> sendWhatsApp(BuildContext context, String phone, String message) async {
  final p = Store.i.normalizePhone(phone);
  if (p.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يوجد رقم ولي أمر محفوظ لهذا الطالب')));
    return;
  }
  final uri = Uri.parse('https://wa.me/$p?text=${Uri.encodeComponent(message)}');
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح واتساب. تأكد من تثبيته ووجود رقم بصيغة دولية (مثال: 9665xxxxxxxx)')));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح واتساب')));
    }
  }
}

/// Capture a widget (GlobalKey with RepaintBoundary) into PNG bytes, embed into PDF, share/print.
Future<Uint8List> _capture(GlobalKey key) async {
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.5);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

Future<void> printReport(GlobalKey key, String title) async {
  final png = await _capture(key);
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (c) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fitWidth),
    ),
  );
  await Printing.layoutPdf(onLayout: (_) async => doc.save(), name: title);
}

Future<File?> exportPdfToFile(GlobalKey key, String title) async {
  final png = await _capture(key);
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (c) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fitWidth),
    ),
  );
  final dir = await Directory.systemTemp.createTemp('report');
  final f = File('${dir.path}/$title.pdf');
  await f.writeAsBytes(await doc.save());
  return f;
}

Future<void> shareReport(GlobalKey key, String title) async {
  final png = await _capture(key);
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (c) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fitWidth),
    ),
  );
  await Printing.sharePdf(bytes: await doc.save(), filename: '$title.pdf');
}

/// Reusable official report page: school header + content.
class ReportPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  late final GlobalKey captureKey;
  ReportPage({super.key, required this.title, this.subtitle, required this.child, GlobalKey? captureKey})
      : captureKey = captureKey ?? GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RepaintBoundary(
        key: captureKey,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: Color(0xFFD4AF37),
                    child: Icon(Icons.school, color: Colors.black, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Store.i.settings['schoolName']?.toString() == '' ? 'منصة المواظبة الذكية' : Store.i.settings['schoolName'],
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        Text('العام الدراسي: ${Store.i.settings['year'] ?? ''}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                    ),
                  ),
                  Text(todayStr(), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
              const Divider(thickness: 2),
              const SizedBox(height: 4),
              Center(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
              if (subtitle != null)
                Center(child: Text(subtitle!, style: const TextStyle(fontSize: 13, color: Colors.black54))),
              const SizedBox(height: 12),
              Expanded(child: child),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('توقيع المسؤول: ......................'),
                  Text('التاريخ: ${todayStr()}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const StatCard({super.key, required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              CircleAvatar(backgroundColor: color.withOpacity(0.15), child: Icon(icon, color: color)),
              const SizedBox(height: 8),
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
              Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
      );
}

void showErr(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<bool> confirmDialog(BuildContext context, String title, String msg) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد')),
      ],
    ),
  );
  return r ?? false;
}

String statusAr(String s) => s == 'present' ? 'حاضر' : s == 'absent' ? 'غائب' : 'متأخر';
Color statusColor(String s) => s == 'present' ? Colors.green : s == 'absent' ? Colors.red : Colors.orange;
IconData statusIcon(String s) => s == 'present' ? Icons.check_circle : s == 'absent' ? Icons.cancel : Icons.access_time_filled;
