import 'package:flutter/material.dart';
import 'store.dart';
import 'common.dart';
import 'theme.dart';
import 'student_profile.dart';

/// Teacher entry: password login (334 female / 771 male) OR secret record-token.
class TeacherDashboard extends StatefulWidget {
  final bool female;
  const TeacherDashboard({super.key, required this.female});
  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  Map<String, dynamic>? teacher;
  bool get isToken => teacher?['token'] != null && teacher?['id'] == null;

  Color get primary => widget.female ? AppTheme.pinkPrimary : AppTheme.bluePrimary;

  @override
  Widget build(BuildContext context) {
    if (teacher == null) return _loginScreen();
    return _home();
  }

  Widget _loginScreen() {
    final pw = TextEditingController();
    final token = TextEditingController();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.female
                  ? [const Color(0xFFFCE4EC), Colors.white]
                  : [const Color(0xFFE3F2FD), Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  Text(widget.female ? '🌸 بوابة المعلمات' : '💎 بوابة المعلمين',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: primary)),
                  const SizedBox(height: 8),
                  const Text('منصة المواظبة الذكية', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 40),
                  TextField(
                    controller: pw,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: widget.female ? 'كلمة مرور المعلمات' : 'كلمة مرور المعلمين',
                      prefixIcon: Icon(Icons.lock, color: primary),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white),
                      onPressed: () {
                        final key = widget.female ? 'female' : 'male';
                        if (Store.i.settings['pw'][key] == pw.text) {
                          setState(() => teacher = {'name': widget.female ? 'معلمة' : 'معلم', 'classes': Store.i.classes});
                        } else {
                          showErr(context, 'كلمة المرور غير صحيحة');
                        }
                      },
                      child: const Text('دخول', style: TextStyle(fontSize: 17)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(children: [Expanded(child: Divider(color: primary.withOpacity(0.4))), Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('أو الدخول برمز الرصد', style: TextStyle(color: primary)),
                  ), const Expanded(child: Divider())]),
                  const SizedBox(height: 12),
                  TextField(
                    controller: token,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'رمز الرصد السري', prefixIcon: Icon(Icons.link)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.key),
                    label: const Text('دخول بالرمز (فصول المعلم فقط)'),
                    onPressed: () {
                      final t = Store.i.teacherByToken(token.text.trim());
                      if (t == null) {
                        showErr(context, 'الرمز غير صحيح أو موقوف');
                        return;
                      }
                      if (t['female'] == true && !widget.female || t['female'] != true && widget.female) {
                        // gender mismatch: still allowed but note; keep simple: block for clarity
                        showErr(context, 'هذا الرمز يخص البوابة الأخرى');
                        return;
                      }
                      setState(() => teacher = t);
                    },
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('رجوع للدخول الرئيسي'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _home() {
    final classes = (teacher!['classes'] as List).cast<String>();
    final today = Store.i.todayRecs();
    final mine = today.where((r) => r['teacher'] == teacher!['name']).length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          title: Text(teacher!['name']),
          actions: [
            IconButton(icon: const Icon(Icons.logout), onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: primary.withOpacity(0.08),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.fact_check, color: primary, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('رصد اليوم: $mine عملية', style: TextStyle(fontWeight: FontWeight.bold, color: primary, fontSize: 17)),
                          Text('التاريخ: ${todayStr()} - عدد الحصص: ${Store.i.sessions}', style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('فصولك المخصصة:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: primary)),
            const SizedBox(height: 8),
            for (final c in classes)
              Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: primary.withOpacity(0.15), child: Icon(Icons.class_, color: primary)),
                  title: Text(c),
                  subtitle: Text('${Store.i.studentsOfClass(c).length} طالب'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AttendanceScreen(cls: c, teacher: teacher!, primary: primary)),
                  ),
                ),
              ),
            if (classes.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('لم يخصص لك فصول بعد - راجع الإدارة'))),
          ],
        ),
      ),
    );
  }
}

class AttendanceScreen extends StatefulWidget {
  final String cls;
  final Map<String, dynamic> teacher;
  final Color primary;
  const AttendanceScreen({super.key, required this.cls, required this.teacher, required this.primary});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  int session = 1;
  late final Map<String, String> choices;

  List<Map<String, dynamic>> get students => Store.i.studentsOfClass(widget.cls);

  @override
  void initState() {
    super.initState();
    choices = {};
    // preload today's existing records for this session to prevent duplicates
    final t = todayStr();
    for (final r in Store.i.attendance) {
      if (r['date'] == t && r['session'] == session) choices[r['sid']] = r['status'];
    }
  }

  void _reload() {
    choices.clear();
    final t = todayStr();
    for (final r in Store.i.attendance) {
      if (r['date'] == t && r['session'] == session) choices[r['sid']] = r['status'];
    }
  }

  int get unmarked => students.length - students.where((s) => choices.containsKey(s['id'])).length;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: widget.primary,
          foregroundColor: Colors.white,
          title: Text('رصد ${widget.cls}'),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: widget.primary, padding: const EdgeInsets.all(14)),
              icon: const Icon(Icons.send),
              label: Text('إرسال الرصد (${students.length - unmarked}/${students.length})'),
              onPressed: _submit,
            ),
          ),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              color: widget.primary.withOpacity(0.08),
              child: Row(
                children: [
                  const Text('الحصة:'),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButton<int>(
                      value: session,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: [
                        for (var i = 1; i <= Store.i.sessions; i++)
                          DropdownMenuItem(value: i, child: Text('الحصة $i')),
                      ],
                      onChanged: (v) => setState(() {
                        session = v!;
                        _reload();
                      }),
                    ),
                  ),
                  if (unmarked > 0)
                    Chip(
                      backgroundColor: Colors.orange.shade100,
                      label: Text('لم يُرصد: $unmarked', style: const TextStyle(color: Colors.deepOrange)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: students.isEmpty
                  ? const Center(child: Text('لا يوجد طلاب في هذا الفصل'))
                  : ListView.builder(
                      itemCount: students.length,
                      itemBuilder: (_, i) {
                        final s = students[i];
                        final cur = choices[s['id']];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentProfile(studentId: s['id']))),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                                        Text('ولي الأمر: ${s['parentName']}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                                      ],
                                    ),
                                  ),
                                ),
                                _btn(s, 'present', Icons.check, Colors.green),
                                _btn(s, 'absent', Icons.close, Colors.red),
                                _btn(s, 'late', Icons.access_time, Colors.orange),
                                if (cur != null)
                                  IconButton(
                                    tooltip: 'إرسال رسالة واتساب لولي الأمر',
                                    icon: const Icon(Icons.whatsapp, color: Colors.green),
                                    onPressed: () => sendWhatsApp(
                                      context,
                                      s['parentPhone'],
                                      Store.i.waMessage(s, cur, todayStr(), weekdayAr(DateTime.now())),
                                    ),
                                  ),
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

  Widget _btn(Map<String, dynamic> s, String status, IconData icon, Color color) {
    final active = choices[s['id']] == status;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: () => setState(() => choices[s['id']] = status),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: active ? color : color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: active ? Colors.white : color, size: 22),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (choices.isEmpty) {
      showErr(context, 'حدد حالة طالب واحد على الأقل');
      return;
    }
    final date = todayStr();
    int saved = 0, dups = 0;
    for (final e in choices.entries) {
      final r = await Store.i.record(e.key, date, session, e.value, widget.teacher['name']);
      if (r == 'ok') {
        saved++;
      } else {
        dups++;
      }
    }
    Store.i.logAction(widget.teacher['name'], 'رصد ${widget.cls} حصة $session (${choices.length} طالب)');
    if (!mounted) return;
    showErr(context, 'تم إرسال الرصد: $saved عملية جديدة' + (dups > 0 ? ' • تم تجاوز $dups (مرصودة مسبقًا لنفس الحصة)' : ''));
    setState(() => _reload());
  }
}
