import 'package:flutter/material.dart';
import 'store.dart';
import 'common.dart';

class StudentProfile extends StatefulWidget {
  final String studentId;
  const StudentProfile({super.key, required this.studentId});
  @override
  State<StudentProfile> createState() => _StudentProfileState();
}

class _StudentProfileState extends State<StudentProfile> {
  @override
  Widget build(BuildContext context) {
    final s = Store.i.studentById(widget.studentId);
    if (s == null) {
      return const Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: Center(child: Text('الطالب غير موجود'))));
    }
    final st = Store.i.dailyStats(s['id']);
    final recs = Store.i.recsOf(s['id']).reversed.toList();
    final actions = Store.i.actions.where((a) => a['sid'] == s['id']).toList();
    final over = st['absRate'] >= Store.i.threshold;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(s['name'])),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: over ? Colors.red.shade100 : Colors.blue.shade100,
                      child: Icon(Icons.person, size: 36, color: over ? Colors.red : Colors.blue),
                    ),
                    const SizedBox(height: 8),
                    Text(s['name'], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                    Text('${s['class']} • ${s['id']}'),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.phone, size: 16),
                        const SizedBox(width: 4),
                        Text('ولي الأمر: ${s['parentName']} - ${s['parentPhone']}'),
                      ],
                    ),
                    if (over)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Chip(
                          backgroundColor: Colors.red.shade50,
                          avatar: const Icon(Icons.warning, color: Colors.red, size: 18),
                          label: Text('تجاوز نسبة الغياب المسموحة (${st['absRate'].toStringAsFixed(1)}% ≥ ${Store.i.threshold}%)', style: const TextStyle(color: Colors.red)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _stat('حضور', '${st['present']}', Colors.green)),
                Expanded(child: _stat('غياب', '${st['absent']}', Colors.red)),
                Expanded(child: _stat('تأخر', '${st['late']}', Colors.orange)),
                Expanded(child: _stat('نسبة الغياب', '${st['absRate'].toStringAsFixed(1)}%', over ? Colors.red : Colors.blue)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.print),
                    label: const Text('طباعة ملف الطالب PDF'),
                    onPressed: () => printReport(_reportGk, 'ملف_${s['name']}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('مشاركة PDF'),
                    onPressed: () => shareReport(_reportGk, 'ملف_${s['name']}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text('الإنذارات والإجراءات:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            if (actions.isEmpty) const Text('لا توجد إجراءات مسجلة'),
            for (final a in actions)
              Card(
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.gavel, color: Colors.red),
                  title: Text('${a['type']} - ${a['date']}'),
                  subtitle: Text('${a['law']}\n${a['note']}'),
                ),
              ),
            const SizedBox(height: 8),
            const Text('السجل اليومي المفصل:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            if (recs.isEmpty) const Text('لا يوجد سجل بعد'),
            for (final r in recs)
              ListTile(
                dense: true,
                leading: Icon(statusIcon(r['status']), color: statusColor(r['status'])),
                title: Text(statusAr(r['status'])),
                subtitle: Text('${r['date']} - حصة ${r['session']} - ${r['teacher']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.whatsapp, color: Colors.green, size: 20),
                  onPressed: () => sendWhatsApp(context, s['parentPhone'], Store.i.waMessage(s, r['status'], r['date'], '')),
                ),
              ),
            // hidden report widget for PDF capture
            SizedBox(
              height: 0,
              child: OverflowBox(
                maxHeight: 2000,
                child: SizedBox(width: 700, child: _reportWidget(s, st, recs, actions)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  final GlobalKey _reportGk = GlobalKey();

  Widget _reportWidget(Map s, Map st, List recs, List actions) {
    return ReportPage(
      captureKey: _reportGk,
      title: 'ملف الطالب - ${s['name']}',
      subtitle: '${s['class']} • ${s['id']}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ولي الأمر: ${s['parentName']}    الهاتف: ${s['parentPhone']}'),
          const SizedBox(height: 8),
          Text('أيام الحضور: ${st['present']}    الغياب: ${st['absent']}    التأخر: ${st['late']}    نسبة الغياب: ${st['absRate'].toStringAsFixed(1)}%'),
          const SizedBox(height: 8),
          const Text('الإجراءات:', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final a in actions) Text('• ${a['type']} - ${a['date']} - ${a['law']}'),
          const SizedBox(height: 8),
          const Text('السجل:', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final r in recs.take(40)) Text('• ${r['date']} حصة ${r['session']}: ${statusAr(r['status'])}'),
        ],
      ),
    );
  }

  Widget _stat(String t, String v, Color c) => Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Text(v, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: c)),
              Text(t, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      );
}
