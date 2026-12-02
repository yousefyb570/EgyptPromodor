import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const DahiihPomodoroApp());
}

class DahiihPomodoroApp extends StatelessWidget {
  const DahiihPomodoroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مذاكرة بومودورو - مصر',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.cairoTextTheme(),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MainStudyScreen(),
      ),
    );
  }
}

class MainStudyScreen extends StatefulWidget {
  const MainStudyScreen({super.key});

  @override
  State<MainStudyScreen> createState() => _MainStudyScreenState();
}

class _MainStudyScreenState extends State<MainStudyScreen> {
  // إعدادات المؤقت
  static const int focusMinutes = 25;
  static const int breakMinutes = 5;
  int remainingSeconds = focusMinutes * 60;
  bool isRunning = false;
  bool isBreak = false;
  Timer? _timer;

  // بيانات الطالب والنقاط
  int points = 0;
  int completedSessions = 0;
  String selectedStage = 'ثانوية عامة - علمي علوم';
  String selectedSubject = 'الفيزياء';

  // قائمة المراحل والمواد (النظام المصري)
  final Map<String, List<String>> egyptianCurriculum = {
    'المرحلة الإعدادية': ['اللغة العربية', 'اللغة الإنجليزية', 'الرياضيات', 'العلوم', 'الدراسات الاجتماعية'],
    'أولى / تانية ثانوي': ['اللغة العربية', 'اللغة الإنجليزية', 'الرياضيات', 'الفيزياء', 'الكيمياء', 'الأحياء', 'التاريخ', 'الجغرافيا'],
    'ثانوية عامة - علمي علوم': ['الفيزياء', 'الكيمياء', 'الأحياء', 'الجيولوجيا', 'اللغة العربية', 'اللغة الإنجليزية', 'اللغة الثانية'],
    'ثانوية عامة - علمي رياضة': ['الرياضيات البحتة', 'الرياضيات التطبيقية', 'الفيزياء', 'الكيمياء', 'اللغة العربية', 'اللغة الإنجليزية', 'اللغة الثانية'],
    'ثانوية عامة - أدبي': ['التاريخ', 'الجغرافيا', 'الفلسفة والمنطق', 'علم النفس والاجتماع', 'اللغة العربية', 'اللغة الإنجليزية', 'اللغة الثانية'],
  };

  // قائمة المهام اليومية
  List<dynamic> tasks = [];
  final TextEditingController _taskController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      points = prefs.getInt('points') ?? 0;
      completedSessions = prefs.getInt('sessions') ?? 0;
      selectedStage = prefs.getString('stage') ?? 'ثانوية عامة - علمي علوم';
      selectedSubject = prefs.getString('subject') ?? egyptianCurriculum[selectedStage]!.first;
      final savedTasks = prefs.getString('tasks');
      if (savedTasks != null) {
        tasks = json.decode(savedTasks) as List<dynamic>;
      }
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('points', points);
    await prefs.setInt('sessions', completedSessions);
    await prefs.setString('stage', selectedStage);
    await prefs.setString('subject', selectedSubject);
    await prefs.setString('tasks', json.encode(tasks));
  }

  String getRankTitle() {
    if (points < 50) return 'بداية الطريق 🌱';
    if (points < 150) return 'مجتهد شاطر 🔥';
    if (points < 300) return 'برنس المذاكرة 🚀';
    return 'دحيح الدفعة 👑';
  }

  void _toggleTimer() {
    if (isRunning) {
      _timer?.cancel();
      setState(() => isRunning = false);
    } else {
      setState(() => isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (remainingSeconds > 0) {
          setState(() => remainingSeconds--);
        } else {
          _timer?.cancel();
          _onTimerComplete();
        }
      });
    }
  }

  void _onTimerComplete() {
    setState(() {
      isRunning = false;
      if (!isBreak) {
        points += 25;
        completedSessions += 1;
        isBreak = true;
        remainingSeconds = breakMinutes * 60;
        _showCelebrationDialog(
          'عاش يا بطل! 🎉',
          'خلصت 25 دقيقة تركيز في مادة ($selectedSubject) وكسبت 25 نقطة!\nخد بريك 5 دقايق اشرب حاجة وريح عينك.',
        );
      } else {
        isBreak = false;
        remainingSeconds = focusMinutes * 60;
        _showCelebrationDialog(
          'خلص البريك! 💪',
          'يلا نرجع نكمل رحلة التفوق.. جاهز لجلسة جديدة؟',
        );
      }
    });
    _saveData();
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      isRunning = false;
      remainingSeconds = (isBreak ? breakMinutes : focusMinutes) * 60;
    });
  }

  void _showCelebrationDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Text(message, style: const TextStyle(fontSize: 16)),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              child: const Text('تمام، يلا بينا!'),
            ),
          ],
        ),
      ),
    );
  }

  void _addTask() {
    if (_taskController.text.trim().isEmpty) return;
    setState(() {
      tasks.add({
        'title': '${_taskController.text.trim()} ($selectedSubject)',
        'done': false,
      });
      _taskController.clear();
    });
    _saveData();
  }

  String _formatTime(int totalSeconds) {
    int mins = totalSeconds ~/ 60;
    int secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int totalSeconds = (isBreak ? breakMinutes : focusMinutes) * 60;
    double percent = 1.0 - (remainingSeconds / totalSeconds);
    Color primaryColor = isBreak ? const Color(0xFF10B981) : const Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'رفيق التفوق 🎓',
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF59E0B)),
            ),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 20),
                const SizedBox(width: 4),
                Text(
                  '$points نقطة',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                ),
              ],
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // كارت المستوى التشجيعي
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'مستواك الحالي:',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      Text(
                        getRankTitle(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'الجلسات: $completedSessions',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 16),

            // اختيار المرحلة والمادة
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedStage,
                    decoration: InputDecoration(
                      labelText: 'المرحلة الدراسية',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: egyptianCurriculum.keys.map((stage) {
                      return DropdownMenuItem(value: stage, child: Text(stage));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          selectedStage = val;
                          selectedSubject = egyptianCurriculum[val]!.first;
                        });
                        _saveData();
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedSubject,
                    decoration: InputDecoration(
                      labelText: 'بتذاكر إيه دلوقتي؟',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: egyptianCurriculum[selectedStage]!.map((subj) {
                      return DropdownMenuItem(value: subj, child: Text(subj));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => selectedSubject = val);
                        _saveData();
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // مؤقت البومودورو الدائري
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isBreak ? 'وقت الراحة والاسترخاء ☕' : 'وقت التركيز والمذاكرة 📚',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CircularPercentIndicator(
                    radius: 105.0,
                    lineWidth: 14.0,
                    percent: percent.clamp(0.0, 1.0),
                    animation: true,
                    animateFromLastPercent: true,
                    center: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatTime(remainingSeconds),
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        Text(
                          selectedSubject,
                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                    progressColor: primaryColor,
                    backgroundColor: primaryColor.withValues(alpha: 0.15),
                    circularStrokeCap: CircularStrokeCap.round,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _toggleTimer,
                        icon: Icon(isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 28),
                        label: Text(
                          isRunning ? 'إيقاف مؤقت' : 'ابدأ المذاكرة',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filledTonal(
                        onPressed: _resetTimer,
                        icon: const Icon(Icons.refresh_rounded),
                        tooltip: 'إعادة ضبط',
                        padding: const EdgeInsets.all(14),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // قائمة مهام اليوم
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'مهام ودروس النهاردة 📝',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _taskController,
                          decoration: InputDecoration(
                            hintText: 'اكتب اسم الدرس أو الواجب...',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onSubmitted: (_) => _addTask(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _addTask,
                        icon: const Icon(Icons.add_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          padding: const EdgeInsets.all(12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (tasks.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'مفيش مهام مضافة لسه.. ضيف أول درس هتذاكره!',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: tasks.length,
                      itemBuilder: (ctx, index) {
                        final task = tasks[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: task['done'] == true,
                            activeColor: const Color(0xFF10B981),
                            onChanged: (val) {
                              setState(() {
                                task['done'] = val ?? false;
                                if (task['done'] == true) points += 5;
                              });
                              _saveData();
                            },
                          ),
                          title: Text(
                            task['title'].toString(),
                            style: TextStyle(
                              decoration: task['done'] == true ? TextDecoration.lineThrough : null,
                              color: task['done'] == true ? Colors.grey : Colors.black87,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () {
                              setState(() => tasks.removeAt(index));
                              _saveData();
                            },
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // بانر مخصص لإعلانات AdMob مستقبلاً
            Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Center(
                child: Text(
                  'مساحة إعلانية (AdMob Banner)',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
