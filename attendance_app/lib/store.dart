import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

enum Role { admin, teacherF, teacherM }

String todayStr() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String fmtDate(String iso) => iso;

String weekdayAr(DateTime d) => ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'][d.weekday - 1];

class Store extends ChangeNotifier {
  Store._();
  static final Store i = Store._();

  Map<String, dynamic> data = {
    'students': <dynamic>[],
    'teachers': <dynamic>[],
    'attendance': <dynamic>[],
    'actions': <dynamic>[],
    'log': <dynamic>[],
    'settings': {
      'schoolName': '',
      'year': '',
      'classes': <dynamic>[],
      'sessions': 6,
      'threshold': 10.0,
      'pw': {'admin': '147', 'female': '334', 'male': '771'},
      'law': '',
      'lawItems': <dynamic>[],
    },
  };

  bool loaded = false;
  String? _fail;

  List<Map<String, dynamic>> get students => (data['students'] as List).cast();
  List<Map<String, dynamic>> get teachers => (data['teachers'] as List).cast();
  List<Map<String, dynamic>> get attendance => (data['attendance'] as List).cast();
  List<Map<String, dynamic>> get actions => (data['actions'] as List).cast();
  List<Map<String, dynamic>> get log => (data['log'] as List).cast();
  Map<String, dynamic> get settings => data['settings'] as Map<String, dynamic>;
  List<String> get classes => (settings['classes'] as List).cast();
  double get threshold => (settings['threshold'] as num?)?.toDouble() ?? 10.0;
  int get sessions => (settings['sessions'] as num?)?.toInt() ?? 6;

  Future<void> load() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/data.json');
      if (await f.exists()) {
        final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        m.forEach((k, v) => data[k] = v);
      }
    } catch (e) {
      _fail = e.toString();
    }
    loaded = true;
    notifyListeners();
  }

  String? get loadError => _fail;

  Future<void> save() async {
    final dir = await getApplicationDocumentsDirectory();
    await File('${dir.path}/data.json').writeAsString(jsonEncode(data));
    notifyListeners();
  }

  String newId() => '${DateTime.now().millisecondsSinceEpoch}${Random().nextInt(999)}';

  void logAction(String who, String what) {
    log.insert(0, {'who': who, 'what': what, 'when': DateTime.now().toIso8601String()});
    if (log.length > 500) log.removeRange(500, log.length);
  }

  // ---------- students ----------
  void upsertStudent(Map<String, dynamic> s) {
    final idx = students.indexWhere((e) => e['id'] == s['id']);
    if (idx >= 0) {
      students[idx] = s;
    } else {
      students.add(s);
    }
    save();
  }

  void deleteStudent(String id) {
    students.removeWhere((e) => e['id'] == id);
    attendance.removeWhere((e) => e['sid'] == id);
    save();
  }

  Map<String, dynamic>? studentById(String id) {
    for (final s in students) {
      if (s['id'] == id) return s;
    }
    return null;
  }

  List<Map<String, dynamic>> studentsOfClass(String cls) =>
      students.where((s) => s['class'] == cls).toList();

  // ---------- teachers ----------
  void upsertTeacher(Map<String, dynamic> t) {
    final idx = teachers.indexWhere((e) => e['id'] == t['id']);
    if (idx >= 0) {
      teachers[idx] = t;
    } else {
      teachers.add(t);
    }
    save();
  }

  void deleteTeacher(String id) {
    teachers.removeWhere((e) => e['id'] == id);
    save();
  }

  Map<String, dynamic>? teacherByToken(String token) {
    for (final t in teachers) {
      if (t['token'] == token && t['active'] == true) return t;
    }
    return null;
  }

  // ---------- attendance ----------
  /// returns 'ok' or 'duplicate'
  Future<String> record(String sid, String date, int session, String status, String teacher) async {
    final dup = attendance.any((a) => a['sid'] == sid && a['date'] == date && a['session'] == session);
    if (dup) return 'duplicate';
    attendance.add({
      'sid': sid, 'date': date, 'session': session,
      'status': status, 'teacher': teacher, 'ts': DateTime.now().millisecondsSinceEpoch,
    });
    await save();
    return 'ok';
  }

  List<Map<String, dynamic>> recsOf(String sid) =>
      attendance.where((a) => a['sid'] == sid).toList();

  /// stats map for student
  Map<String, dynamic> stats(String sid, {int? month, String? from, String? to}) {
    var recs = recsOf(sid);
    if (month != null) recs = recs.where((r) => r['date'].startsWith('${DateTime.now().year}-${month.toString().padLeft(2, '0')}')).toList();
    if (from != null) recs = recs.where((r) => r['date'] >= from).toList();
    if (to != null) recs = recs.where((r) => r['date'] <= to).toList();
    int p = 0, a = 0, l = 0;
    for (final r in recs) {
      if (r['status'] == 'present') p++;
      if (r['status'] == 'absent') a++;
      if (r['status'] == 'late') l++;
    }
    final total = p + a + l;
    final absRate = total == 0 ? 0.0 : a * 100.0 / total;
    return {'present': p, 'absent': a, 'late': l, 'total': total, 'absRate': absRate};
  }

  bool overThreshold(String sid) => stats(sid)['absRate'] >= threshold;

  List<Map<String, dynamic>> todayRecs([String? cls]) {
    final t = todayStr();
    return attendance.where((a) {
      if (a['date'] != t) return false;
      if (cls == null) return true;
      final s = studentById(a['sid']);
      return s != null && s['class'] == cls;
    }).toList();
  }

  // per-day basis absence rate (for more realistic monthly/term reporting)
  Map<String, dynamic> dailyStats(String sid) {
    final recs = recsOf(sid);
    final byDay = <String, List<Map<String, dynamic>>>{};
    for (final r in recs) {
      byDay.putIfAbsent(r['date'], () => []).add(r);
    }
    int p = 0, a = 0, l = 0;
    byDay.forEach((d, rs) {
      if (rs.any((r) => r['status'] == 'absent')) {
        a++;
      } else if (rs.any((r) => r['status'] == 'late')) {
        l++;
      } else {
        p++;
      }
    });
    final total = p + a + l;
    return {
      'present': p, 'absent': a, 'late': l, 'total': total,
      'absRate': total == 0 ? 0.0 : a * 100.0 / total,
    };
  }

  // ---------- whatsapp ----------
  String waMessage(Map<String, dynamic> st, String status, String date, String day) {
    final label = status == 'absent' ? 'غائب ❌' : status == 'late' ? 'متأخر ⏰' : 'حاضر ✅';
    final body = status == 'absent'
        ? 'نأمل منكم متابعة انتظام الطالب في الحضور.'
        : 'نأمل منكم الحرص على حضور الطالب في الوقت المحدد.';
    return 'ولي أمر الطالب الكريم 🌹\n\nنحيطكم علمًا بأن الطالب: ${st['name']}\n\nالحالة: $label\n\nاليوم: $day\nالتاريخ: $date\n\n$body\n\nمع تحيات إدارة المدرسة.';
  }

  String normalizePhone(String p) {
    var d = p.replaceAll(RegExp(r'[^0-9+]'), '');
    if (d.startsWith('+')) d = d.substring(1);
    return d;
  }

  // ---------- backup ----------
  Future<String> backup() async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/backup_${todayStr()}.json');
    await f.writeAsString(jsonEncode(data));
    return f.path;
  }

  Future<List<String>> backups() async {
    final dir = await getApplicationDocumentsDirectory();
    final files = dir.listSync().whereType<File>().where((f) => f.path.contains('backup_')).map((f) => f.path).toList();
    files.sort((a, b) => b.compareTo(a));
    return files;
  }

  Future<void> restore(String path) async {
    final m = jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
    m.forEach((k, v) => data[k] = v);
    await save();
  }

  // ---------- demo seed (only when empty & first run) ----------
  Future<void> seedIfEmpty() async {
    if (students.isNotEmpty || teachers.isNotEmpty) return;
    if (settings['schoolName'] != '') return;
  }
}
