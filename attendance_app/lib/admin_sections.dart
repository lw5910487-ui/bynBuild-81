import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'store.dart';
import 'common.dart';
import 'theme.dart';

// ============ Teachers ============
class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});
  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  @override
  Widget build(BuildContext context) {
    final list = Store.i.teachers;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة المعلمين والمعلمات')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(null),
          icon: const Icon(Icons.add),
          label: const Text('جديد'),
        ),
        body: list.isEmpty
            ? const Center(child: Text('لا يوجد معلمون'))
            : ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final t = list[i];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: t['female'] == true ? Colors.pink.shade100 : Colors.blue.shade100,
                        child: Icon(Icons.person, color: t['female'] == true ? Colors.pink : Colors.blue),
                      ),
                      title: Text('${t['name']} ${t['female'] == true ? '👩‍🏫' : '👨‍🏫'}'),
                      subtitle: Text('الفصول: ${(t['classes'] as List).join('، ')}\nرمز الرصد: ${t['active'] == true ? t['token'] : '(موقوف)'}'),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _edit(t);
                          if (v == 'toggle') {
                            t['active'] = !(t['active'] == true);
                            Store.i.save();
                          }
                          if (v == 'token') {
                            t['token'] = (100000 + Random().nextInt(899999)).toString();
                            Store.i.save();
                          }
                          if (v == 'del') async {
                            if (await confirmDialog(context, 'حذف', 'حذف المعلم ${t['name']}؟')) {
                              Store.i.deleteTeacher(t['id']);
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('تعديل')),
                          PopupMenuItem(value: 'token', child: Text('تجديد رمز الرصد')),
                          PopupMenuItem(value: 'toggle', child: Text('إيقاف/تفعيل الرابط')),
                          PopupMenuItem(value: 'del', child: Text('حذف', style: TextStyle(color: Colors.red))),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  void _edit(Map<String, dynamic>? t) {
    final name = TextEditingController(text: t?['name'] ?? '');
    bool female = t?['female'] == true;
    final selected = <String>{...(t?['classes'] as List? ?? [])};
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text(t == null ? 'إضافة معلم/معلمة' : 'تعديل'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
                SwitchListTile(
                  title: const Text('معلمة'),
                  value: female,
                  onChanged: (v) => setS(() => female = v),
                ),
                const Align(alignment: Alignment.centerRight, child: Text('الفصول المخصصة:')),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final cls in Store.i.classes)
                      FilterChip(
                        label: Text(cls),
                        selected: selected.contains(cls),
                        onSelected: (v) => setS(() => v ? selected.add(cls) : selected.remove(cls)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty || selected.isEmpty) {
                  showErr(c, 'أدخل الاسم وفصلًا واحدًا على الأقل');
                  return;
                }
                Store.i.upsertTeacher({
                  'id': t?['id'] ?? Store.i.newId(),
                  'name': name.text.trim(),
                  'female': female,
                  'classes': selected.toList(),
                  'token': t?['token'] ?? (100000 + Random().nextInt(899999)).toString(),
                  'active': t?['active'] ?? true,
                });
                Store.i.logAction('المدير', '${t == null ? 'إضافة' : 'تعديل'} المعلم ${name.text.trim()}');
                Navigator.pop(c);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============ Classes ============
class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final classes = Store.i.classes;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الصفوف والشعب')),
        body: classes.isEmpty
            ? const Center(child: Text('أضف الفصول من هنا'))
            : ListView.builder(
                itemCount: classes.length,
                itemBuilder: (_, i) {
                  final c = classes[i];
                  final n = Store.i.studentsOfClass(c).length;
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.class_),
                      title: Text(c),
                      subtitle: Text('$n طالب'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          if (await confirmDialog(context, 'حذف', 'حذف الفصل $c؟ (لن يُحذف الطلاب)')) {
                            classes.remove(c);
                            Store.i.save();
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            final ctrl = TextEditingController();
            showDialog(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('إضافة فصل (مثال: الأول - أ)'),
                content: TextField(controller: ctrl),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
                  FilledButton(
                    onPressed: () {
                      final v = ctrl.text.trim();
                      if (v.isNotEmpty && !classes.contains(v)) {
                        classes.add(v);
                        Store.i.save();
                      }
                      Navigator.pop(c);
                    },
                    child: const Text('إضافة'),
                  ),
                ],
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('فصل جديد'),
        ),
      ),
    );
  }
}

// ============ Today overview ============
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final recs = Store.i.todayRecs();
    final done = <String>{};
    final notDone = Store.i.teachers.where((t) {
      final any = recs.any((r) => r['teacher'] == t['name']);
      if (any) done.add(t['name']);
      return !any;
    }).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('رصد اليوم - ${todayStr()}')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Text('المعلمون الذين أكملوا الرصد اليوم (${done.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (final d in done) ListTile(leading: const Icon(Icons.check_circle, color: Colors.green), title: Text(d)),
            const Divider(),
            Text('لم يكملوا الرصد (${notDone.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
            for (final d in notDone) ListTile(leading: const Icon(Icons.error, color: Colors.red), title: Text(d['name'])),
            const Divider(),
            Text('عمليات الرصد (${recs.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            for (final r in recs.reversed)
              ListTile(
                dense: true,
                leading: Icon(statusIcon(r['status']), color: statusColor(r['status'])),
                title: Text(Store.i.studentById(r['sid'])?['name'] ?? 'محذوف'),
                subtitle: Text('حصة ${r['session']} • ${r['teacher']} • ${r['date']}'),
              ),
          ],
        ),
      ),
    );
  }
}

// ============ Passwords ============
class PasswordsScreen extends StatelessWidget {
  const PasswordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pw = Store.i.settings['pw'] as Map<String, dynamic>;
    final labels = {'admin': '👑 المدير', 'female': '🌸 المعلمات', 'male': '💎 المعلمين'};
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('كلمات المرور')),
        body: ListView(
          children: [
            for (final e in labels.entries)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(e.value),
                  subtitle: Text('الحالية: ${pw[e.key]}'),
                  trailing: TextButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text('تغيير'),
                    onPressed: () {
                      final c = TextEditingController();
                      showDialog(
                        context: context,
                        builder: (x) => AlertDialog(
                          title: Text('كلمة مرور ${e.value}'),
                          content: TextField(controller: c, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة')),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(x), child: const Text('إلغاء')),
                            FilledButton(
                              onPressed: () {
                                if (c.text.trim().length < 3) {
                                  showErr(x, 'كلمة المرور قصيرة');
                                  return;
                                }
                                pw[e.key] = c.text.trim();
                                Store.i.save();
                                Store.i.logAction('المدير', 'تغيير كلمة مرور ${e.value}');
                                Navigator.pop(x);
                              },
                              child: const Text('حفظ'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============ Tokens (links) ============
class TokensScreen extends StatelessWidget {
  const TokensScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('روابط/رموز الرصد للمعلمين')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const Card(
              color: Color(0xFFFFF8E1),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text('يعتمد النظام «رمز رصد سري» لكل معلم بدلًا من الروابط الإلكترونية، لأن الروابط الحقيقية تتطلب خادمًا على الإنترنت. يُدخل المعلم رمزه في شاشة دخول المعلمين/المعلمات ليرصد فصوله فقط. يمكن إيقاف الرمز أو تجديده من إدارة المعلمين.'),
              ),
            ),
            for (final t in Store.i.teachers)
              Card(
                child: ListTile(
                  leading: Icon(Icons.link, color: t['active'] == true ? Colors.green : Colors.grey),
                  title: Text(t['name']),
                  subtitle: Text('الرمز: ${t['token']} • الحالة: ${t['active'] == true ? 'نشط' : 'موقوف'}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============ School settings ============
class SchoolSettingsScreen extends StatefulWidget {
  const SchoolSettingsScreen({super.key});
  @override
  State<SchoolSettingsScreen> createState() => _SchoolSettingsScreenState();
}

class _SchoolSettingsScreenState extends State<SchoolSettingsScreen> {
  late final name = TextEditingController(text: Store.i.settings['schoolName']);
  late final year = TextEditingController(text: Store.i.settings['year']);
  late final sessions = TextEditingController(text: '${Store.i.sessions}');
  late final threshold = TextEditingController(text: '${Store.i.threshold}');

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إعدادات المدرسة')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المدرسة')),
            const SizedBox(height: 10),
            TextField(controller: year, decoration: const InputDecoration(labelText: 'العام الدراسي')),
            const SizedBox(height: 10),
            TextField(controller: sessions, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الحصص اليومية')),
            const SizedBox(height: 10),
            TextField(controller: threshold, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نسبة الغياب المسموحة % (تنبيه الإجراءات)')),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('حفظ'),
              onPressed: () {
                Store.i.settings['schoolName'] = name.text.trim();
                Store.i.settings['year'] = year.text.trim();
                Store.i.settings['sessions'] = int.tryParse(sessions.text) ?? 6;
                Store.i.settings['threshold'] = double.tryParse(threshold.text) ?? 10;
                Store.i.save();
                Store.i.logAction('المدير', 'تحديث إعدادات المدرسة');
                showErr(context, 'تم الحفظ');
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ============ Law / procedures ============
class LawScreen extends StatefulWidget {
  const LawScreen({super.key});
  @override
  State<LawScreen> createState() => _LawScreenState();
}

class _LawScreenState extends State<LawScreen> {
  @override
  Widget build(BuildContext context) {
    final items = Store.i.settings['lawItems'] as List;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الإجراءات النظامية واللائحة')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addItem,
          icon: const Icon(Icons.add),
          label: const Text('مادة نظامية'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const Text('اللائحة المدرسية المعتمدة:', style: TextStyle(fontWeight: FontWeight.bold)),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(Store.i.settings['law']?.toString() == '' ? 'لم تُضف لائحة بعد (يضيفها المدير، ولا نختص مواد جاهزة).' : Store.i.settings['law']),
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('تحديث نص اللائحة'),
              onPressed: () async {
                final c = TextEditingController(text: Store.i.settings['law']?.toString() ?? '');
                await showDialog(
                  context: context,
                  builder: (x) => AlertDialog(
                    title: const Text('نص اللائحة'),
                    content: TextField(controller: c, maxLines: 6),
                    actions: [
                      FilledButton(
                        onPressed: () {
                          Store.i.settings['law'] = c.text;
                          Store.i.save();
                          Navigator.pop(x);
                        },
                        child: const Text('حفظ'),
                      ),
                    ],
                  ),
                );
              },
            ),
            const Divider(),
            const Text('المواد النظامية:', style: TextStyle(fontWeight: FontWeight.bold)),
            for (var i = 0; i < items.length; i++)
              Card(
                child: ListTile(
                  title: Text('${i + 1}. ${items[i]}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      items.removeAt(i);
                      Store.i.save();
                    },
                  ),
                ),
              ),
            const Divider(),
            const Text('الإجراءات المسجلة للطلاب:', style: TextStyle(fontWeight: FontWeight.bold)),
            FilledButton.icon(
              onPressed: _addAction,
              icon: const Icon(Icons.gavel),
              label: const Text('تسجيل إجراء (إنذار/تنبيه/خطاب) لطالب'),
            ),
            for (final a in Store.i.actions.reversed)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(Store.i.studentById(a['sid'])?['name'] ?? 'طالب محذوف'),
                  subtitle: Text('${a['type']} • ${a['law']} • ${a['date']}\n${a['note']}'),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      Store.i.actions.remove(a);
                      Store.i.save();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _addItem() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (x) => AlertDialog(
        title: const Text('مادة نظامية جديدة'),
        content: TextField(controller: c, maxLines: 3, decoration: const InputDecoration(labelText: 'نص المادة')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                (Store.i.settings['lawItems'] as List).add(c.text.trim());
                Store.i.save();
              }
              Navigator.pop(x);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _addAction() {
    String? sid;
    String type = 'إنذار أول';
    String? lawItem;
    final note = TextEditingController();
    final items = Store.i.settings['lawItems'] as List;
    final overdue = Store.i.students.where((s) => Store.i.overThreshold(s['id'])).toList();
    showDialog(
      context: context,
      builder: (x) => StatefulBuilder(
        builder: (x, setS) => AlertDialog(
          title: const Text('تسجيل إجراء نظامي'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (overdue.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('⚠️ طلاب تجاوزوا نسبة الغياب', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  ),
                DropdownButtonFormField<String>(
                  value: sid,
                  decoration: const InputDecoration(labelText: 'الطالب'),
                  items: [
                    for (final s in (overdue.isNotEmpty ? overdue : Store.i.students))
                      DropdownMenuItem(value: s['id'], child: Text('${s['name']} (${Store.i.dailyStats(s['id'])['absRate'].toStringAsFixed(1)}%)')),
                  ],
                  onChanged: (v) => setS(() => sid = v),
                ),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'نوع الإجراء'),
                  items: ['إنذار أول', 'إنذار ثانٍ', 'إنذار نهائي', 'تنبيه', 'خطاب لولي الأمر', 'شكر وتقدير']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setS(() => type = v!),
                ),
                DropdownButtonFormField<String>(
                  value: lawItem,
                  decoration: const InputDecoration(labelText: 'المادة النظامية المرتبطة'),
                  items: [
                    for (final it in items) DropdownMenuItem(value: it, child: Text(it, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setS(() => lawItem = v),
                ),
                TextField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'ملاحظات')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(x), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (sid == null) {
                  showErr(x, 'اختر الطالب');
                  return;
                }
                Store.i.actions.add({
                  'sid': sid, 'type': type, 'law': lawItem ?? '', 'note': note.text.trim(), 'date': todayStr(),
                });
                Store.i.save();
                Store.i.logAction('المدير', 'تسجيل إجراء $type لطالب');
                Navigator.pop(x);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============ Backup ============
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('النسخ الاحتياطي')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.backup),
                label: const Text('إنشاء نسخة احتياطية الآن'),
                onPressed: () async {
                  final p = await Store.i.backup();
                  Store.i.logAction('المدير', 'نسخة احتياطية');
                  if (context.mounted) showErr(context, 'تم الحفظ في: $p');
                },
              ),
              const SizedBox(height: 12),
              const Text('النسخ المتوفرة:', style: TextStyle(fontWeight: FontWeight.bold)),
              Expanded(
                child: FutureBuilder<List<String>>(
                  future: Store.i.backups(),
                  builder: (_, s) => s.hasData
                      ? ListView(
                          children: [
                            for (final p in s.data!)
                              ListTile(
                                leading: const Icon(Icons.restore),
                                title: Text(p.split('/').last),
                                subtitle: Text(p, style: const TextStyle(fontSize: 10)),
                                onTap: () async {
                                  if (await confirmDialog(context, 'استعادة', 'استبدال البيانات الحالية بهذه النسخة؟')) {
                                    await Store.i.restore(p);
                                    if (context.mounted) showErr(context, 'تمت الاستعادة');
                                  }
                                },
                              ),
                          ],
                        )
                      : const Center(child: CircularProgressIndicator()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============ Log ============
class LogScreen extends StatelessWidget {
  const LogScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('سجل العمليات')),
        body: ListView.builder(
          itemCount: Store.i.log.length,
          itemBuilder: (_, i) {
            final l = Store.i.log[i];
            return ListTile(
              dense: true,
              leading: const Icon(Icons.circle, size: 10),
              title: Text('${l['who']}: ${l['what']}'),
              subtitle: Text(l['when']),
            );
          },
        ),
      ),
    );
  }
}
