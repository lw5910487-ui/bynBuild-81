import 'package:flutter/material.dart';
import 'store.dart';
import 'common.dart';
import 'theme.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  static const reports = [
    'تقرير الحضور اليومي',
    'تقرير الغياب اليومي',
    'تقرير التأخر',
    'تقرير الغياب الأسبوعي',
    'تقرير الغياب الشهري',
    'تقرير المواظبة لكل طالب',
    'تقرير المتجاوزين لنسبة الغياب',
    'المعلمون الذين أكملوا الرصد',
    'المعلمون الذين لم يكملوا الرصد',
    'تقرير شامل للفصل',
    'التقرير الإحصائي الشامل للمدرسة',
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('التقارير الذكية')),
        body: ListView.builder(
          itemCount: reports.length,
          itemBuilder: (_, i) => Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: AppTheme.gold.withOpacity(0.2), child: const Icon(Icons.assessment, color: AppTheme.gold)),
              title: Text(reports[i]),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportView(index: i, title: reports[i]))),
            ),
          ),
        ),
      ),
    );
  }
}

class ReportView extends StatefulWidget {
  final int index;
  final String title;
  const ReportView({super.key, required this.index, required this.title});
  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  final GlobalKey gk = GlobalKey();
  String? cls;
  int month = DateTime.now().month;
  int week = 0;

  List<List<String>> rows() {
    final S = Store.i;
    final today = todayStr();
    switch (widget.index) {
      case 0: // حضور اليوم
        final recs = S.todayRecs(cls).where((r) => r['status'] == 'present').toList();
        return [
          ['الطالب', 'الفصل', 'الحصة', 'المعلم'],
          for (final r in recs) [S.studentById(r['sid'])?['name'] ?? 'محذوف', S.studentById(r['sid'])?['class'] ?? '-', 'حصة ${r['session']}', r['teacher']],
        ];
      case 1: // غياب اليوم
        final recs = S.todayRecs(cls).where((r) => r['status'] == 'absent').toList();
        return [
          ['الطالب', 'الفصل', 'الحصة', 'المعلم'],
          for (final r in recs) [S.studentById(r['sid'])?['name'] ?? 'محذوف', S.studentById(r['sid'])?['class'] ?? '-', 'حصة ${r['session']}', r['teacher']],
        ];
      case 2: // التأخر
        final recs = S.todayRecs(cls).where((r) => r['status'] == 'late').toList();
        return [
          ['الطالب', 'الفصل', 'الحصة', 'المعلم'],
          for (final r in recs) [S.studentById(r['sid'])?['name'] ?? 'محذوف', S.studentById(r['sid'])?['class'] ?? '-', 'حصة ${r['session']}', r['teacher']],
        ];
      case 3: // غياب أسبوعي (آخر 7 أيام)
        final from = DateTime.now().subtract(const Duration(days: 6)).toIso8601String().substring(0, 10);
        final recs = S.attendance.where((r) => r['status'] == 'absent' && r['date'] >= from).toList();
        final byStudent = <String, int>{};
        for (final r in recs) byStudent[r['sid']] = (byStudent[r['sid']] ?? 0) + 1;
        final entries = byStudent.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        return [
          ['الطالب', 'الفصل', 'مرات الغياب (آخر 7 أيام)'],
          for (final e in entries) [S.studentById(e.key)?['name'] ?? 'محذوف', S.studentById(e.key)?['class'] ?? '-', '${e.value}'],
        ];
      case 4: // غياب شهري
        final mp = '${DateTime.now().year}-${month.toString().padLeft(2, '0')}';
        final recs = S.attendance.where((r) => r['status'] == 'absent' && r['date'].startsWith(mp)).toList();
        final byStudent = <String, int>{};
        for (final r in recs) byStudent[r['sid']] = (byStudent[r['sid']] ?? 0) + 1;
        final entries = byStudent.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        return [
          ['الطالب', 'الفصل', 'مرات الغياب ($mp)'],
          for (final e in entries) [S.studentById(e.key)?['name'] ?? 'محذوف', S.studentById(e.key)?['class'] ?? '-', '${e.value}'],
        ];
      case 5: // مواظبة كل طالب
        final sorted = S.students.toList()
          ..sort((a, b) => S.dailyStats(a['id'])['absRate'].compareTo(S.dailyStats(b['id'])['absRate']));
        return [
          ['الطالب', 'الفصل', 'حضور', 'غياب', 'تأخر', 'نسبة الغياب'],
          for (final s in sorted)
            [
              s['name'], s['class'],
              '${S.dailyStats(s['id'])['present']}', '${S.dailyStats(s['id'])['absent']}', '${S.dailyStats(s['id'])['late']}',
              '${S.dailyStats(s['id'])['absRate'].toStringAsFixed(1)}%',
            ],
        ];
      case 6: // متجاوزو النسبة
        final over = S.students.where((s) => S.overThreshold(s['id'])).toList()
          ..sort((a, b) => S.dailyStats(b['id'])['absRate'].compareTo(S.dailyStats(a['id'])['absRate']));
        return [
          ['الطالب', 'الفصل', 'نسبة الغياب', 'الإجراء المقترح'],
          for (final s in over)
            [s['name'], s['class'], '${S.dailyStats(s['id'])['absRate'].toStringAsFixed(1)}%', 'إنذار / خطاب لولي الأمر'],
        ];
      case 7: // أكملوا الرصد
        final recs = S.todayRecs();
        final done = S.teachers.where((t) => recs.any((r) => r['teacher'] == t['name'])).toList();
        return [
          ['المعلم', 'الفصول', 'عمليات الرصد اليوم'],
          for (final t in done)
            [t['name'], (t['classes'] as List).join('، '), '${recs.where((r) => r['teacher'] == t['name']).length}'],
        ];
      case 8: // لم يكملوا الرصد
        final recs = S.todayRecs();
        final not = S.teachers.where((t) => !recs.any((r) => r['teacher'] == t['name'])).toList();
        return [
          ['المعلم', 'الفصول', 'الحالة'],
          for (final t in not) [t['name'], (t['classes'] as List).join('، '), 'لم يرصد اليوم'],
        ];
      case 9: // تقرير الفصل الشامل
        final students = S.studentsOfClass(cls ?? (S.classes.isNotEmpty ? S.classes.first : ''));
        return [
          ['الطالب', 'حضور', 'غياب', 'تأخر', 'نسبة الغياب', 'الحالة'],
          for (final s in students)
            [
              s['name'],
              '${S.dailyStats(s['id'])['present']}', '${S.dailyStats(s['id'])['absent']}', '${S.dailyStats(s['id'])['late']}',
              '${S.dailyStats(s['id'])['absRate'].toStringAsFixed(1)}%',
              S.overThreshold(s['id']) ? 'متجاوز' : 'سليم',
            ],
        ];
      case 10: // شامل المدرسة
        final total = S.students.length;
        final recs = S.attendance;
        int p = 0, a = 0, l = 0;
        for (final r in recs) {
          if (r['status'] == 'present') p++;
          if (r['status'] == 'absent') a++;
          if (r['status'] == 'late') l++;
        }
        final todayRecs = S.todayRecs();
        return [
          ['البند', 'القيمة'],
          ['عدد الطلاب', '$total'],
          ['عدد الفصول', '${S.classes.length}'],
          ['عدد المعلمين', '${S.teachers.length}'],
          ['إجمالي سجلات الحضور (حصص)', '$p'],
          ['إجمالي سجلات الغياب (حصص)', '$a'],
          ['إجمالي سجلات التأخر (حصص)', '$l'],
          ['سجلات اليوم', '${todayRecs.length}'],
          ['طلاب تجاوزوا نسبة الغياب', '${S.students.where((s) => S.overThreshold(s['id'])).length}'],
          ['نسبة الغياب العامة', recs.isEmpty ? '—' : '${(a * 100 / recs.length).toStringAsFixed(1)}%'],
        ];
      default:
        return [
          ['—'],
          ['—'],
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (cls == null && Store.i.classes.isNotEmpty) cls = Store.i.classes.first;
    final data = rows();
    final needsClass = widget.index == 0 || widget.index == 1 || widget.index == 2 || widget.index == 9;
    final needsMonth = widget.index == 4;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            IconButton(icon: const Icon(Icons.print), tooltip: 'طباعة', onPressed: () => printReport(gk, widget.title)),
            IconButton(icon: const Icon(Icons.share), tooltip: 'تصدير/مشاركة PDF', onPressed: () => shareReport(gk, widget.title)),
          ],
        ),
        body: Column(
          children: [
            if (needsClass)
              Padding(
                padding: const EdgeInsets.all(10),
                child: DropdownButtonFormField<String>(
                  value: cls,
                  decoration: const InputDecoration(labelText: 'الفصل'),
                  items: [for (final c in Store.i.classes) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => cls = v),
                ),
              ),
            if (needsMonth)
              Padding(
                padding: const EdgeInsets.all(10),
                child: DropdownButtonFormField<int>(
                  value: month,
                  decoration: const InputDecoration(labelText: 'الشهر'),
                  items: [for (var m = 1; m <= 12; m++) DropdownMenuItem(value: m, child: Text('$m'))],
                  onChanged: (v) => setState(() => month = v!),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: 720,
                      height: 1000,
                      child: ReportPage(
                        title: widget.title,
                        subtitle: 'بتاريخ: ${todayStr()}' + (cls != null && needsClass ? ' - الفصل: $cls' : ''),
                        captureKey: gk,
                        child: _table(data),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _table(List<List<String>> data) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
      child: Table(
        border: TableBorder.all(color: Colors.black26),
        columnWidths: const {0: FixedColumnWidth(200)},
        children: [
          for (var i = 0; i < data.length; i++)
            TableRow(
              decoration: BoxDecoration(color: i == 0 ? const Color(0xFF121212) : (i.isEven ? Colors.grey.shade100 : Colors.white)),
              children: [
                for (final cell in data[i])
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(cell, style: TextStyle(fontSize: 11, fontWeight: i == 0 ? FontWeight.bold : FontWeight.normal, color: i == 0 ? Colors.white : Colors.black)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
