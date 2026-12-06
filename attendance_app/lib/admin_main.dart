import 'dart:math';
import 'package:flutter/material.dart';
import 'store.dart';
import 'common.dart';
import 'theme.dart';
import 'student_profile.dart';
import 'reports.dart';
import 'admin_sections.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  @override
  void initState() {
    super.initState();
    Store.i.addListener(_l);
  }

  void _l() => setState(() {});
  @override
  void dispose() {
    Store.i.removeListener(_l);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Store.i.todayRecs();
    int p = 0, a = 0, l = 0;
    for (final r in t) {
      if (r['status'] == 'present') p++;
      if (r['status'] == 'absent') a++;
      if (r['status'] == 'late') l++;
    }
    final total = Store.i.students.length;
    final over = Store.i.students.where((s) => Store.i.overThreshold(s['id'])).length;
    final teachersDone = Store.i.teachers.where((tc) => t.any((r) => r['teacher'] == tc['name'])).length;
    final attTotal = p + a + l;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.dark,
        appBar: AppBar(
          backgroundColor: AppTheme.dark,
          title: const Text('👑 لوحة المدير', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout, color: AppTheme.gold),
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _stat('إجمالي الطلاب', '$total', Icons.people),
                _stat('الحاضرون اليوم', '$p', Icons.check_circle, Colors.green),
                _stat('الغائبون اليوم', '$a', Icons.cancel, Colors.red),
                _stat('المتأخرون اليوم', '$l', Icons.access_time, Colors.orange),
                _stat('نسبة الحضور العامة', attTotal == 0 ? '—' : '${(p * 100 / attTotal).toStringAsFixed(1)}%', Icons.percent, Colors.teal),
                _stat('تجاوزوا نسبة الغياب', '$over', Icons.warning, Colors.redAccent),
                _stat('أكملوا الرصد', '$teachersDone/${Store.i.teachers.length}', Icons.done_all, Colors.lightGreen),
              ],
            ),
            const SizedBox(height: 18),
            const Text('الأدوات الإدارية', style: TextStyle(color: AppTheme.gold, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.05,
              children: [
                _tool('الطلاب', Icons.people, () => nav(const StudentsScreen())),
                _tool('المعلمون', Icons.badge, () => nav(const TeachersScreen())),
                _tool('الفصول', Icons.class_, () => nav(const ClassesScreen())),
                _tool('رصد اليوم', Icons.fact_check, () => nav(const TodayScreen())),
                _tool('التقارير', Icons.assessment, () => nav(const ReportsScreen())),
                _tool('الإجراءات النظامية', Icons.gavel, () => nav(const LawScreen())),
                _tool('كلمات المرور', Icons.lock, () => nav(const PasswordsScreen())),
                _tool('روابط الرصد', Icons.link, () => nav(const TokensScreen())),
                _tool('إعدادات المدرسة', Icons.settings, () => nav(const SchoolSettingsScreen())),
                _tool('النسخ الاحتياطي', Icons.backup, () => nav(const BackupScreen())),
                _tool('سجل العمليات', Icons.history, () => nav(const LogScreen())),
              ],
            ),
            const SizedBox(height: 18),
            const Text('آخر عمليات الرصد', style: TextStyle(color: AppTheme.gold, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (t.isEmpty) const Text('لا توجد عمليات رصد اليوم بعد', style: TextStyle(color: Colors.white54)),
            for (final r in t.reversed.take(8))
              Card(
                color: Colors.white10,
                child: ListTile(
                  textColor: Colors.white,
                  iconColor: statusColor(r['status']),
                  leading: Icon(statusIcon(r['status'])),
                  title: Text(Store.i.studentById(r['sid'])?['name'] ?? 'طالب محذوف'),
                  subtitle: Text('${statusAr(r['status'])} • حصة ${r['session']} • ${r['teacher']}'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String t, String v, IconData i, [Color? c]) => SizedBox(
        width: (MediaQuery.of(context).size.width - 42) / 2,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: (c ?? AppTheme.gold).withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Icon(i, color: c ?? AppTheme.gold),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v, style: TextStyle(color: c ?? AppTheme.gold, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(t, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _tool(String t, IconData i, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(0.35)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(i, color: AppTheme.gold, size: 28),
              const SizedBox(height: 6),
              Text(t, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12)),
            ],
          ),
        ),
      );

  void nav(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
}

// ============ Students ============
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});
  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  String q = '';
  String? filterClass;

  @override
  Widget build(BuildContext context) {
    final list = Store.i.students.where((s) {
      if (filterClass != null && s['class'] != filterClass) return false;
      if (q.isNotEmpty && !('${s['name']} ${s['id']}'.contains(q))) return false;
      return true;
    }).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الطلاب'),
          actions: [
            IconButton(icon: const Icon(Icons.file_download), tooltip: 'تصدير نسخة', onPressed: _export),
            IconButton(icon: const Icon(Icons.file_upload), tooltip: 'استيراد نسخة', onPressed: _import),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(null),
          icon: const Icon(Icons.add),
          label: const Text('طالب جديد'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(hintText: 'بحث بالاسم أو الرقم...', prefixIcon: Icon(Icons.search)),
                    onChanged: (v) => setState(() => q = v),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final c in Store.i.classes)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              label: Text(c),
                              selected: filterClass == c,
                              onSelected: (v) => setState(() => filterClass = v ? c : null),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('لا يوجد طلاب'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final s = list[i];
                        final over = Store.i.overThreshold(s['id']);
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          child: ListTile(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentProfile(studentId: s['id']))),
                            leading: CircleAvatar(
                              backgroundColor: over ? Colors.red.shade50 : Colors.blue.shade50,
                              child: Icon(Icons.person, color: over ? Colors.red : Colors.blue),
                            ),
                            title: Row(
                              children: [
                                Flexible(child: Text(s['name'], overflow: TextOverflow.ellipsis)),
                                if (over)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 6),
                                    child: Icon(Icons.warning, color: Colors.red, size: 18),
                                  ),
                              ],
                            ),
                            subtitle: Text('${s['class']} • ولي الأمر: ${s['parentName']} • ${s['parentPhone']}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'edit') _edit(s);
                                if (v == 'move') _move(s);
                                if (v == 'del') {
                                  if (await confirmDialog(context, 'حذف', 'حذف الطالب ${s['name']} وكل سجلاته؟')) {
                                    Store.i.deleteStudent(s['id']);
                                    Store.i.logAction('المدير', 'حذف الطالب ${s['name']}');
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                                PopupMenuItem(value: 'move', child: Text('نقل إلى فصل')),
                                PopupMenuItem(value: 'del', child: Text('حذف', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _edit(Map<String, dynamic>? s) {
    final name = TextEditingController(text: s?['name'] ?? '');
    final parent = TextEditingController(text: s?['parentName'] ?? '');
    final phone = TextEditingController(text: s?['parentPhone'] ?? '');
    String? cls = s?['class'];
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text(s == null ? 'إضافة طالب' : 'تعديل طالب'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: cls,
                  decoration: const InputDecoration(labelText: 'الفصل'),
                  items: Store.i.classes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setS(() => cls = v),
                ),
                const SizedBox(height: 10),
                TextField(controller: parent, decoration: const InputDecoration(labelText: 'اسم ولي الأمر')),
                const SizedBox(height: 10),
                TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم ولي الأمر (بصيغة دولية، مثال: 9665xxxxxxxx)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty || cls == null) {
                  showErr(c, 'أدخل الاسم والفصل');
                  return;
                }
                Store.i.upsertStudent({
                  'id': s?['id'] ?? Store.i.newId(),
                  'name': name.text.trim(),
                  'class': cls,
                  'parentName': parent.text.trim(),
                  'parentPhone': phone.text.trim(),
                });
                Store.i.logAction('المدير', '${s == null ? 'إضافة' : 'تعديل'} الطالب ${name.text.trim()}');
                Navigator.pop(c);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _move(Map<String, dynamic> s) {
    showDialog(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text('نقل ${s['name']} إلى'),
        children: [
          for (final cls in Store.i.classes)
            if (cls != s['class'])
              SimpleDialogOption(
                onPressed: () {
                  s['class'] = cls;
                  Store.i.save();
                  Store.i.logAction('المدير', 'نقل الطالب ${s['name']} إلى $cls');
                  Navigator.pop(c);
                },
                child: Text(cls),
              ),
        ],
      ),
    );
  }

  Future<void> _export() async {
    final path = await Store.i.backup();
    if (mounted) showErr(context, 'تم التصدير إلى: $path');
  }

  Future<void> _import() async {
    final files = await Store.i.backups();
    if (!mounted) return;
    if (files.isEmpty) {
      showErr(context, 'لا توجد نسخ احتياطية بعد');
      return;
    }
    final f = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          for (final p in files)
            ListTile(
              title: Text(p.split('/').last),
              onTap: () => Navigator.pop(c, p),
            ),
        ],
      ),
    );
    if (f != null && await confirmDialog(context, 'استيراد', 'سيتم استبدال جميع البيانات الحالية بالنسخة الاحتياطية. متابعة؟')) {
      await Store.i.restore(f);
      Store.i.logAction('المدير', 'استعادة نسخة احتياطية');
      if (mounted) showErr(context, 'تمت الاستعادة');
    }
  }
}
