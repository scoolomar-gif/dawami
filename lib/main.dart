import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DawamiApp());
}

const navy = Color(0xFF172B4D);
const blue = Color(0xFF356AE6);
const canvas = Color(0xFFF4F6FA);

class DawamiApp extends StatelessWidget {
  const DawamiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'دوامي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        fontFamily: 'Arial',
        appBarTheme: const AppBarTheme(
          backgroundColor: canvas,
          foregroundColor: navy,
          centerTitle: false,
          elevation: 0,
        ),
      ),
      home: const HomePage(),
    );
  }
}

enum TaskPriority { low, medium, high }

extension PriorityText on TaskPriority {
  String get label => switch (this) {
    TaskPriority.low => 'منخفضة',
    TaskPriority.medium => 'متوسطة',
    TaskPriority.high => 'عالية',
  };
  Color get color => switch (this) {
    TaskPriority.low => const Color(0xFF39966B),
    TaskPriority.medium => const Color(0xFFE5A12A),
    TaskPriority.high => const Color(0xFFD84D4D),
  };
}

class WorkTask {
  final String id;
  String title;
  String details;
  String category;
  DateTime dueDate;
  TaskPriority priority;
  bool done;

  WorkTask({
    required this.id,
    required this.title,
    this.details = '',
    this.category = 'عام',
    required this.dueDate,
    this.priority = TaskPriority.medium,
    this.done = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'details': details, 'category': category,
    'dueDate': dueDate.toIso8601String(),
    'priority': priority.index, 'done': done,
  };

  factory WorkTask.fromJson(Map<String, dynamic> json) => WorkTask(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    details: json['details'] as String? ?? '',
    category: json['category'] as String? ?? 'عام',
    dueDate: DateTime.tryParse(json['dueDate'] as String? ?? '') ?? DateTime.now(),
    priority: TaskPriority.values[(json['priority'] as int? ?? 1).clamp(0, 2)],
    done: json['done'] as bool? ?? false,
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<WorkTask> tasks = [];
  int tab = 0;
  bool loading = true;
  String filter = 'الكل';
  String query = '';

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('work_tasks_v1');
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        tasks.addAll(list.map((e) => WorkTask.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('work_tasks_v1', jsonEncode(tasks.map((e) => e.toJson()).toList()));
  }

  DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  bool isToday(DateTime d) => dayOnly(d) == dayOnly(DateTime.now());
  bool isOverdue(WorkTask t) => !t.done && dayOnly(t.dueDate).isBefore(dayOnly(DateTime.now()));

  List<WorkTask> get visibleTasks {
    var list = [...tasks];
    if (tab == 1) {
      if (filter == 'اليوم') list = list.where((t) => isToday(t.dueDate) && !t.done).toList();
      if (filter == 'غير المنجزة') list = list.where((t) => !t.done).toList();
      if (filter == 'المنجزة') list = list.where((t) => t.done).toList();
      if (filter == 'المتأخرة') list = list.where(isOverdue).toList();
    }
    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase();
      list = list.where((t) => t.title.toLowerCase().contains(q) ||
          t.details.toLowerCase().contains(q) || t.category.toLowerCase().contains(q)).toList();
    }
    list.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      final p = b.priority.index.compareTo(a.priority.index);
      if (p != 0) return p;
      return a.dueDate.compareTo(b.dueDate);
    });
    return list;
  }

  Future<void> addOrEditTask({WorkTask? task}) async {
    final result = await showModalBottomSheet<WorkTask>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskEditor(task: task),
    );
    if (result == null) return;
    setState(() {
      final index = tasks.indexWhere((t) => t.id == result.id);
      if (index == -1) {
        tasks.add(result);
      } else {
        tasks[index] = result;
      }
    });
    await saveTasks();
  }

  Future<void> toggleTask(WorkTask task) async {
    setState(() => task.done = !task.done);
    await saveTasks();
  }

  Future<void> deleteTask(WorkTask task) async {
    setState(() => tasks.removeWhere((t) => t.id == task.id));
    await saveTasks();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('دوامي', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 23)),
            Text(_dateLabel(DateTime.now()), style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ]),
          actions: [
            IconButton(onPressed: () => addOrEditTask(), icon: const Icon(Icons.add_circle, color: blue, size: 30)),
            const SizedBox(width: 8),
          ],
        ),
        body: tab == 0 ? dashboard() : tab == 1 ? taskPage() : settingsPage(),
        floatingActionButton: tab == 2 ? null : FloatingActionButton.extended(
          onPressed: () => addOrEditTask(),
          backgroundColor: blue,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('مهمة جديدة'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() { tab = v; filter = 'الكل'; }),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.checklist_rtl), selectedIcon: Icon(Icons.checklist), label: 'المهام'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'الإعدادات'),
          ],
        ),
      ),
    );
  }

  Widget dashboard() {
    final total = tasks.length;
    final done = tasks.where((t) => t.done).length;
    final today = tasks.where((t) => isToday(t.dueDate) && !t.done).length;
    final overdue = tasks.where(isOverdue).length;
    final progress = total == 0 ? 0.0 : done / total;
    final upcoming = [...tasks.where((t) => !t.done)]..sort((a,b) => a.dueDate.compareTo(b.dueDate));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF244B87), Color(0xFF3978E8)]),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('إنجازك يبدأ من هنا 👋', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            const Text('رتّب مهام دوامك وتابع إنجازك أولاً بأول.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
                value: progress, minHeight: 9, backgroundColor: Colors.white24, color: const Color(0xFF9FE3B2),
              ))),
              const SizedBox(width: 12),
              Text('${(progress * 100).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 6),
            Text('$done من $total مهام مكتملة', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.65,
          children: [
            statCard('إجمالي المهام', '$total', Icons.list_alt, const Color(0xFF5278D8)),
            statCard('مهام اليوم', '$today', Icons.today, const Color(0xFF279A83)),
            statCard('مكتملة', '$done', Icons.task_alt, const Color(0xFF39966B)),
            statCard('متأخرة', '$overdue', Icons.warning_amber, const Color(0xFFD84D4D)),
          ],
        ),
        const SizedBox(height: 22),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('المهام القادمة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: navy)),
          TextButton(onPressed: () => setState(() => tab = 1), child: const Text('عرض الكل')),
        ]),
        if (upcoming.isEmpty)
          emptyState('ما عندك مهام حالياً', 'اضغط «مهمة جديدة» لإضافة أول مهمة.')
        else
          ...upcoming.take(4).map(taskTile),
      ],
    );
  }

  Widget taskPage() {
    const filters = ['الكل', 'اليوم', 'غير المنجزة', 'المنجزة', 'المتأخرة'];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
            hintText: 'ابحث عن مهمة أو تصنيف...',
            prefixIcon: const Icon(Icons.search),
            filled: true, fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
          children: filters.map((f) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f)),
          )).toList(),
        ),
      ),
      Expanded(child: visibleTasks.isEmpty
        ? emptyState('لا توجد مهام مطابقة', 'أضف مهمة جديدة أو غيّر خيارات التصفية.')
        : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: visibleTasks.map(taskTile).toList())),
    ]);
  }

  Widget taskTile(WorkTask task) {
    final late = isOverdue(task);
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => deleteTask(task),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 3))]),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          leading: Checkbox(
            value: task.done, activeColor: const Color(0xFF39966B),
            onChanged: (_) => toggleTask(task),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          ),
          title: Text(task.title, style: TextStyle(fontWeight: FontWeight.bold,
            decoration: task.done ? TextDecoration.lineThrough : null,
            color: task.done ? Colors.black45 : navy)),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (task.details.isNotEmpty) Text(task.details, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 5),
            Wrap(spacing: 6, children: [
              miniTag(task.category, blue),
              miniTag(_dateLabel(task.dueDate), late ? Colors.red : Colors.black54),
              miniTag('أولوية ${task.priority.label}', task.priority.color),
            ]),
          ]),
          trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => addOrEditTask(task: task)),
        ),
      ),
    );
  }

  Widget statCard(String title, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Row(children: [
      Container(width: 42, height: 42, decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(13)),
        child: Icon(icon, color: color)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: navy)),
        Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ])),
    ]),
  );

  Widget miniTag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(color: color.withOpacity(.10), borderRadius: BorderRadius.circular(7)),
    child: Text(text, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
  );

  Widget emptyState(String title, String subtitle) => Center(
    child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.event_note, size: 54, color: Color(0xFF9AA8BD)),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: navy)),
      const SizedBox(height: 5),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
    ])),
  );

  Widget settingsPage() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('الإعدادات', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: navy)),
    const SizedBox(height: 12),
    Card(child: Column(children: [
      const ListTile(leading: Icon(Icons.phone_android), title: Text('حفظ البيانات'), subtitle: Text('تُحفظ المهام محلياً على هذا الجهاز دون حساب أو إنترنت.')),
      const Divider(height: 1),
      ListTile(leading: const Icon(Icons.backup_outlined), title: const Text('تصدير نسخة احتياطية'),
        subtitle: const Text('قريباً'),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ميزة النسخ الاحتياطي قيد التطوير.')))),
      const Divider(height: 1),
      ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const Text('حذف جميع المهام', style: TextStyle(color: Colors.red)),
        onTap: confirmClear),
    ])),
    const SizedBox(height: 14),
    const Center(child: Text('دوامي • الإصدار 1.0.0', style: TextStyle(color: Colors.black45))),
  ]);

  Future<void> confirmClear() async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حذف جميع المهام؟'),
      content: const Text('لا يمكن التراجع عن هذا الإجراء.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
      ],
    ));
    if (ok == true) {
      setState(() => tasks.clear());
      await saveTasks();
    }
  }

  String _dateLabel(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class TaskEditor extends StatefulWidget {
  final WorkTask? task;
  const TaskEditor({super.key, this.task});
  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  late final TextEditingController title;
  late final TextEditingController details;
  late DateTime dueDate;
  late String category;
  late TaskPriority priority;

  final categories = ['عام', 'معاملات', 'اجتماعات', 'اتصالات', 'تقارير', 'متابعة', 'ميداني'];

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    title = TextEditingController(text: t?.title ?? '');
    details = TextEditingController(text: t?.details ?? '');
    dueDate = t?.dueDate ?? DateTime.now();
    category = t?.category ?? 'عام';
    priority = t?.priority ?? TaskPriority.medium;
  }

  @override
  void dispose() {
    title.dispose();
    details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
          child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(9)))),
            const SizedBox(height: 18),
            Text(widget.task == null ? 'إضافة مهمة جديدة' : 'تعديل المهمة',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: navy)),
            const SizedBox(height: 14),
            TextField(controller: title, autofocus: true, maxLength: 70,
              decoration: const InputDecoration(labelText: 'عنوان المهمة *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.edit_note))),
            const SizedBox(height: 10),
            TextField(controller: details, maxLines: 3, maxLength: 250,
              decoration: const InputDecoration(labelText: 'التفاصيل والملاحظات', border: OutlineInputBorder(), alignLabelWithHint: true)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: category, decoration: const InputDecoration(labelText: 'التصنيف', border: OutlineInputBorder()),
              items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => category = v ?? 'عام'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TaskPriority>(
              value: priority, decoration: const InputDecoration(labelText: 'الأولوية', border: OutlineInputBorder()),
              items: TaskPriority.values.map((p) => DropdownMenuItem(value: p, child: Text(p.label))).toList(),
              onChanged: (v) => setState(() => priority = v ?? TaskPriority.medium),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month, color: blue),
              title: const Text('تاريخ الاستحقاق'),
              subtitle: Text('${dueDate.day}/${dueDate.month}/${dueDate.year}'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: dueDate,
                  firstDate: DateTime(2020), lastDate: DateTime(2100), locale: const Locale('ar'));
                if (picked != null) setState(() => dueDate = picked);
              },
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: () {
                if (title.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب عنوان المهمة أولاً.')));
                  return;
                }
                final old = widget.task;
                Navigator.pop(context, WorkTask(
                  id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title.text.trim(), details: details.text.trim(),
                  category: category, dueDate: dueDate, priority: priority, done: old?.done ?? false,
                ));
              },
              icon: const Icon(Icons.save), label: const Text('حفظ المهمة'),
            )),
          ])),
        ),
      ),
    );
  }
}
