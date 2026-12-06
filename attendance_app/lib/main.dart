import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'store.dart';
import 'admin_main.dart';
import 'teacher.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const AttendanceApp());
}

class AttendanceApp extends StatefulWidget {
  const AttendanceApp({super.key});
  @override
  State<AttendanceApp> createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  @override
  void initState() {
    super.initState();
    Store.i.load();
    Store.i.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'منصة المواظبة الذكية',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      theme: AppTheme.light,
      home: Store.i.loaded ? const LoginScreen() : const SplashScreen(),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final pwCtrl = TextEditingController();
  Role? selected;

  static const roles = {
    Role.admin: ('👑 المدير', 'التحكم الكامل بالمنصة', Color(0xFFD4AF37), Color(0xFF121212)),
    Role.teacherF: ('🌸 المعلمات', 'واجهة رصد خاصة بالمعلمات', Color(0xFFE91E63), Colors.white),
    Role.teacherM: ('💎 المعلمون', 'واجهة رصد خاصة بالمعلمين', Color(0xFF1565C0), Colors.white),
  };

  void login() {
    final ok = Store.i.settings['pw'][selected == Role.admin ? 'admin' : selected == Role.teacherF ? 'female' : 'male'] == pwCtrl.text;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('كلمة المرور غير صحيحة')));
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => selected == Role.admin
            ? const AdminDashboard()
            : TeacherDashboard(female: selected == Role.teacherF),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gold = const Color(0xFFD4AF37);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0B0B0B), Color(0xFF1C1C1C), Color(0xFF2A2110)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: gold, width: 3),
                      boxShadow: [BoxShadow(color: gold.withOpacity(0.4), blurRadius: 30)],
                    ),
                    child: const Icon(Icons.school, size: 56, color: gold),
                  ),
                  const SizedBox(height: 18),
                  const Text('منصة المواظبة الذكية',
                      style: TextStyle(color: gold, fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('نظام إدارة الحضور والغياب والتأخر المدرسي',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 30),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final e in roles.entries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: GestureDetector(
                              onTap: () => setState(() => selected = e.key),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: selected == e.key
                                      ? e.value.$3.withOpacity(0.18)
                                      : Colors.white.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: selected == e.key ? e.value.$3 : Colors.white24,
                                    width: selected == e.key ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: e.value.$3,
                                      child: Icon(Icons.person, color: e.value.$4),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(e.value.$1,
                                              style: TextStyle(
                                                  color: e.value.$3,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold)),
                                          Text(e.value.$2,
                                              style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    if (selected == e.key)
                                      Icon(Icons.check_circle, color: e.value.$3),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        if (selected != null) ...[
                          TextField(
                            controller: pwCtrl,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور',
                              labelStyle: TextStyle(color: gold.withOpacity(0.8)),
                              filled: true,
                              fillColor: Colors.white10,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: gold)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: gold,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: const Text('دخول', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
