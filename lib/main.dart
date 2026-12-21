
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

const bg = Color(0xFF090B12);
const panel = Color(0xFF131722);
const panel2 = Color(0xFF1B2130);
const muted = Color(0xFF929BAD);
const cyan = Color(0xFF35C9F2);
const blue = Color(0xFF4B7BFF);
const pink = Color(0xFFED4C9B);
const orange = Color(0xFFFF9B43);
const green = Color(0xFF4DDBA2);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: bg, statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: bg, systemNavigationBarIconBrightness: Brightness.light));
  runApp(const DimensionApp());
}

class WorkTask {
  String id, title, note, category, priority;
  DateTime due;
  bool done;
  WorkTask({required this.id, required this.title, this.note='', this.category='عام',
    this.priority='متوسط', required this.due, this.done=false});
  Map<String,dynamic> toJson()=>{'id':id,'title':title,'note':note,'category':category,
    'priority':priority,'due':due.toIso8601String(),'done':done};
  factory WorkTask.fromJson(Map<String,dynamic> j)=>WorkTask(
    id:j['id']??DateTime.now().microsecondsSinceEpoch.toString(),
    title:j['title']??'',note:j['note']??'',category:j['category']??'عام',
    priority:j['priority']??'متوسط',due:DateTime.tryParse(j['due']??'')??DateTime.now(),
    done:j['done']??false);
}

class DimensionApp extends StatefulWidget {
  const DimensionApp({super.key});
  @override State<DimensionApp> createState()=>_DimensionAppState();
}
class _DimensionAppState extends State<DimensionApp> {
  bool ready=false;
  @override void initState(){super.initState(); Future.delayed(const Duration(milliseconds:1900),(){
    if(mounted)setState(()=>ready=true);});}
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false, title:'DIMENSION',
    theme:ThemeData.dark().copyWith(
      scaffoldBackgroundColor:bg, colorScheme:const ColorScheme.dark(primary:cyan,secondary:pink),
      textTheme:ThemeData.dark().textTheme.apply(fontFamily:'Roboto',bodyColor:Colors.white,displayColor:Colors.white),
      inputDecorationTheme:InputDecorationTheme(
        filled:true,fillColor:panel2, hintStyle:const TextStyle(color:muted),
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),
        enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),
        focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:const BorderSide(color:cyan))),
    ),
    home: ready?const HomeShell():const SplashScreen());
}

class SplashScreen extends StatefulWidget { const SplashScreen({super.key}); @override State<SplashScreen> createState()=>_SplashScreenState(); }
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController c;
  @override void initState(){super.initState(); c=AnimationController(vsync:this,duration:const Duration(milliseconds:1500))..forward();}
  @override void dispose(){c.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(body:Container(
    decoration:const BoxDecoration(gradient:RadialGradient(center:Alignment.center,radius:1.0,colors:[Color(0xFF202A43),bg])),
    child:Center(child:AnimatedBuilder(animation:c,builder:(context,child)=>Opacity(
      opacity:c.value,child:Transform.scale(scale:.88+.12*c.value,child:child)),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Container(width:150,height:150,decoration:BoxDecoration(borderRadius:BorderRadius.circular(34),
          boxShadow:[BoxShadow(color:blue.withOpacity(.25),blurRadius:45,spreadRadius:4)]),
          clipBehavior:Clip.antiAlias,child:Image.asset('assets/dimension_logo.jpg',fit:BoxFit.cover)),
        const SizedBox(height:24),const Text('DIMENSION',style:TextStyle(fontSize:30,fontWeight:FontWeight.w900,letterSpacing:5)),
        const SizedBox(height:8),const Text('FOCUS • PROGRESS • CONTROL',style:TextStyle(color:muted,fontSize:10,letterSpacing:2.4))
      ])))));
}

class HomeShell extends StatefulWidget { const HomeShell({super.key}); @override State<HomeShell> createState()=>_HomeShellState(); }
class _HomeShellState extends State<HomeShell> {
  List<WorkTask> tasks=[]; String user='صاحب الإنجاز'; String? avatar; int page=0; bool loading=true;
  final picker=ImagePicker();
  final pages=['الرئيسية','المهام','الجدول','التحليلات','الملف الشخصي'];
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    final p=await SharedPreferences.getInstance();
    final raw=p.getString('dimension_tasks_v2');
    if(raw!=null){try{tasks=(jsonDecode(raw) as List).map((e)=>WorkTask.fromJson(e)).toList();}catch(_){}}
    user=p.getString('dimension_user')??user; avatar=p.getString('dimension_avatar');
    if(tasks.isEmpty){
      final now=DateTime.now();
      tasks=[
        WorkTask(id:'demo1',title:'مراجعة معاملات اليوم',category:'معاملات',priority:'عالي',due:now.add(const Duration(hours:3))),
        WorkTask(id:'demo2',title:'تحديث سجل المتابعة',category:'متابعة',priority:'متوسط',due:now),
        WorkTask(id:'demo3',title:'إعداد التقرير الأسبوعي',category:'تقارير',priority:'عالي',due:now.add(const Duration(days:1))),
      ];
    }
    if(mounted)setState(()=>loading=false);
  }
  Future<void> save() async {final p=await SharedPreferences.getInstance(); await p.setString('dimension_tasks_v2',jsonEncode(tasks.map((e)=>e.toJson()).toList())); await p.setString('dimension_user',user); if(avatar!=null)await p.setString('dimension_avatar',avatar!);}
  int get completed=>tasks.where((t)=>t.done).length;
  int get overdue=>tasks.where((t)=>!t.done&&t.due.isBefore(DateTime.now())).length;
  int get today=>tasks.where((t)=>!t.done&&DateUtils.isSameDay(t.due,DateTime.now())).length;
  double get progress=>tasks.isEmpty?0:completed/tasks.length;
  void refresh(){setState((){});save();}
  Future<void> addTask([WorkTask? old]) async {
    final title=TextEditingController(text:old?.title??'');
    final note=TextEditingController(text:old?.note??'');
    String cat=old?.category??'عام', priority=old?.priority??'متوسط';
    DateTime due=old?.due??DateTime.now();
    await showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:panel,
      shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(28))),
      builder:(ctx)=>StatefulBuilder(builder:(ctx,setModal)=>Padding(
        padding:EdgeInsets.fromLTRB(20,20,20,MediaQuery.of(ctx).viewInsets.bottom+24),
        child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Center(
  child: Container(
    width: 42,
    height: 4,
    decoration: BoxDecoration(
      color: muted.withOpacity(.4),
      borderRadius: BorderRadius.circular(9),
    ),
  ),
),
          const SizedBox(height:20),Text(old==null?'مهمة جديدة':'تعديل المهمة',style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
          const SizedBox(height:18),TextField(controller:title,decoration:const InputDecoration(labelText:'عنوان المهمة',hintText:'وش المطلوب إنجازه؟')),
          const SizedBox(height:12),TextField(controller:note,maxLines:3,decoration:const InputDecoration(labelText:'التفاصيل',hintText:'ملاحظات إضافية')),
          const SizedBox(height:14),DropdownButtonFormField<String>(value:cat,decoration:const InputDecoration(labelText:'التصنيف'),
            items:['عام','معاملات','اجتماعات','اتصالات','تقارير','متابعة','ميداني'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setModal(()=>cat=v??cat)),
          const SizedBox(height:12),DropdownButtonFormField<String>(value:priority,decoration:const InputDecoration(labelText:'الأولوية'),
            items:['منخفض','متوسط','عالي','عاجل'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setModal(()=>priority=v??priority)),
          const SizedBox(height:12),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.calendar_month,color:cyan),
            title:const Text('موعد الاستحقاق'),subtitle:Text(DateFormat('EEEE، d MMMM yyyy','ar').format(due)),
            onTap:()async{final d=await showDatePicker(context:ctx,initialDate:due,firstDate:DateTime(2020),lastDate:DateTime(2100),builder:(c,w)=>Theme(data:ThemeData.dark().copyWith(colorScheme:const ColorScheme.dark(primary:cyan,surface:panel)),child:w!));if(d!=null)setModal(()=>due=d);}),
          const SizedBox(height:16),SizedBox(width:double.infinity,child:ElevatedButton(
            style:ElevatedButton.styleFrom(backgroundColor:blue,foregroundColor:Colors.white,padding:const EdgeInsets.all(16),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),
            onPressed:(){if(title.text.trim().isEmpty)return;setState((){if(old==null){tasks.insert(0,WorkTask(id:DateTime.now().microsecondsSinceEpoch.toString(),title:title.text.trim(),note:note.text,category:cat,priority:priority,due:due));}else{old.title=title.text.trim();old.note=note.text;old.category=cat;old.priority=priority;old.due=due;}});save();Navigator.pop(ctx);},child:Text(old==null?'إضافة المهمة':'حفظ التعديلات',style:const TextStyle(fontWeight:FontWeight.bold)))),
        ])))));
  }
  Future<void> pickAvatar() async {final x=await picker.pickImage(source:ImageSource.gallery,imageQuality:82,maxWidth:900);if(x!=null){setState(()=>avatar=x.path);save();}}
  @override Widget build(BuildContext context){
    if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator(color:cyan)));
    return Scaffold(
      appBar:AppBar(backgroundColor:bg,elevation:0,title:Row(children:[
        Container(width:34,height:34,clipBehavior:Clip.antiAlias,decoration:BoxDecoration(borderRadius:BorderRadius.circular(10)),child:Image.asset('assets/dimension_logo.jpg',fit:BoxFit.cover)),
        const SizedBox(width:10),const Text('DIMENSION',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:2,fontSize:16)),
      ]),actions:[Builder(builder:(ctx)=>IconButton(onPressed:()=>Scaffold.of(ctx).openDrawer(),icon:const Icon(Icons.menu_rounded)))]),
      drawer:Drawer(backgroundColor:panel,child:SafeArea(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Padding(padding:const EdgeInsets.all(22),child:Row(children:[_avatar(56),const SizedBox(width:14),Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(user,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),const Text('DIMENSION MEMBER',style:TextStyle(color:muted,fontSize:10,letterSpacing:1.5))])])),
        const Divider(color:panel2),...List.generate(pages.length,(i)=>ListTile(selected:page==i,selectedTileColor:blue.withOpacity(.13),leading:Icon([Icons.grid_view_rounded,Icons.checklist_rounded,Icons.calendar_month_rounded,Icons.insights_rounded,Icons.person_outline_rounded][i],color:page==i?cyan:muted),title:Text(pages[i]),onTap:(){setState(()=>page=i);Navigator.pop(context);})),
        const Spacer(),const Padding(padding:EdgeInsets.all(22),child:Text('DIMENSION  •  VERSION 2.0',style:TextStyle(color:muted,fontSize:10,letterSpacing:1.5)))
      ]))),
      body:AnimatedSwitcher(duration:const Duration(milliseconds:260),child: _pageBody(key:ValueKey(page))),
      floatingActionButton:page==1?FloatingActionButton.extended(onPressed:()=>addTask(),backgroundColor:blue,icon:const Icon(Icons.add),label:const Text('مهمة جديدة')):null,
    );
  }
  Widget _avatar(double size)=>GestureDetector(onTap:pickAvatar,child:Container(width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:cyan.withOpacity(.7),width:2),color:panel2),clipBehavior:Clip.antiAlias,child:avatar!=null&&File(avatar!).existsSync()?Image.file(File(avatar!),fit:BoxFit.cover):const Icon(Icons.person,color:cyan)));
  Widget _pageBody({required Key key}) {
    switch(page){
      case 1:return _tasksPage(key);
      case 2:return _schedulePage(key);
      case 3:return _analyticsPage(key);
      case 4:return _profilePage(key);
      default:return _dashboard(key);
    }
  }
  Widget _dashboard(Key key)=>SingleChildScrollView(key:key,padding:const EdgeInsets.fromLTRB(18,10,18,110),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('مساحة إنجازك',style:TextStyle(color:muted,fontSize:13)),const SizedBox(height:5),
      Text('أهلاً، $user',style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900)),
      const SizedBox(height:5),Text(DateFormat('EEEE، d MMMM yyyy','ar').format(DateTime.now()),style:const TextStyle(color:muted,fontSize:12))
    ])),_avatar(54)]),
    const SizedBox(height:22),
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(borderRadius:BorderRadius.circular(26),gradient:const LinearGradient(colors:[Color(0xFF253F86),Color(0xFF18233D),Color(0xFF322044)],begin:Alignment.topLeft,end:Alignment.bottomRight),boxShadow:[BoxShadow(color:blue.withOpacity(.14),blurRadius:25,offset:const Offset(0,12))]),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Expanded(child:Text('مؤشر تقدمك',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16))),Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:Colors.white.withOpacity(.1),borderRadius:BorderRadius.circular(30)),child:const Text('LIVE OVERVIEW',style:TextStyle(fontSize:9,letterSpacing:1.2)))]),
        const SizedBox(height:18),Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
          Text('${(progress*100).round()}%',style:const TextStyle(fontSize:48,fontWeight:FontWeight.w900,height:1)),
          const Padding(padding:EdgeInsets.only(bottom:6,left:8),child:Text('من إجمالي المهام',style:TextStyle(color:Colors.white70,fontSize:12)))
        ]),
        const SizedBox(height:16),ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(value:progress,minHeight:9,backgroundColor:Colors.white.withOpacity(.14),color:cyan)),
        const SizedBox(height:12),Text('$completed من ${tasks.length} مهام مكتملة • استمر، أنت تتقدم',style:const TextStyle(color:Colors.white70,fontSize:11))
      ])),
    const SizedBox(height:20),const Text('نظرة سريعة',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    const SizedBox(height:12),GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:12,mainAxisSpacing:12,childAspectRatio:1.55,children:[
      _stat('إجمالي المهام','${tasks.length}',Icons.layers_rounded,cyan),
      _stat('مهام اليوم','$today',Icons.today_rounded,orange),
      _stat('مكتملة','$completed',Icons.task_alt_rounded,green),
      _stat('متأخرة','$overdue',Icons.warning_amber_rounded,pink),
    ]),
    const SizedBox(height:22),Row(children:[const Expanded(child:Text('الأولوية الآن',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),TextButton(onPressed:()=>setState(()=>page=1),child:const Text('كل المهام'))]),
    ...tasks.where((t)=>!t.done).take(3).map(_taskTile),
    if(tasks.where((t)=>!t.done).isEmpty)_empty('أحسنت! ما عندك مهام معلّقة حالياً.')
  ]));
  Widget _stat(String label,String value,IconData icon,Color color)=>Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(20),border:Border.all(color:Colors.white.withOpacity(.045))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Container(width:32,height:32,decoration:BoxDecoration(color:color.withOpacity(.13),borderRadius:BorderRadius.circular(10)),child:Icon(icon,color:color,size:17)),const Spacer(),Icon(Icons.north_east,color:muted.withOpacity(.6),size:15)]),
    const Spacer(),Text(value,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900)),Text(label,style:const TextStyle(color:muted,fontSize:11))
  ]));
  Widget _tasksPage(Key key)=>ListView(padding:const EdgeInsets.fromLTRB(18,10,18,100),key:key,children:[
    const Text('مركز المهام',style:TextStyle(fontSize:25,fontWeight:FontWeight.w900)),const SizedBox(height:5),const Text('رتّب أولوياتك وحوّل خططك إلى إنجاز.',style:TextStyle(color:muted)),
    const SizedBox(height:18),...tasks.map(_taskTile),if(tasks.isEmpty)_empty('ابدأ بإضافة أول مهمة لك.')
  ]);
  Widget _taskTile(WorkTask t)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(18),border:Border.all(color:Colors.white.withOpacity(.045))),child:Row(children:[
    Checkbox(value:t.done,activeColor:green,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5)),onChanged:(v){setState(()=>t.done=v??false);save();}),
    Expanded(child:GestureDetector(onTap:()=>addTask(t),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t.title,style:TextStyle(fontWeight:FontWeight.bold,decoration:t.done?TextDecoration.lineThrough:null,color:t.done?muted:Colors.white)),
      const SizedBox(height:5),Text('${t.category}  •  ${DateFormat('d/M').format(t.due)}',style:const TextStyle(color:muted,fontSize:11)),
    ]))),
    Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:_priority(t.priority).withOpacity(.13),borderRadius:BorderRadius.circular(20)),child:Text(t.priority,style:TextStyle(color:_priority(t.priority),fontSize:10,fontWeight:FontWeight.bold))),
    PopupMenuButton<String>(icon:const Icon(Icons.more_horiz,color:muted),color:panel2,onSelected:(v){if(v=='edit')addTask(t);if(v=='delete'){setState(()=>tasks.remove(t));save();}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('تعديل')),PopupMenuItem(value:'delete',child:Text('حذف'))])
  ]));
  Color _priority(String p)=>p=='عاجل'?pink:p=='عالي'?orange:p=='منخفض'?green:cyan;
  Widget _schedulePage(Key key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[
    const Text('الجدول الزمني',style:TextStyle(fontSize:25,fontWeight:FontWeight.w900)),const SizedBox(height:6),const Text('مواعيدك القادمة في مكان واحد.',style:TextStyle(color:muted)),const SizedBox(height:20),
    ...(tasks.where((t)=>!t.done).toList()..sort((a,b)=>a.due.compareTo(b.due)))
      .map((t)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(18)),child:Row(children:[
        Container(width:54,height:58,decoration:BoxDecoration(color:blue.withOpacity(.13),borderRadius:BorderRadius.circular(14)),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(DateFormat('dd').format(t.due),style:const TextStyle(fontWeight:FontWeight.w900,fontSize:20,color:cyan)),Text(DateFormat('MMM','en').format(t.due),style:const TextStyle(color:muted,fontSize:10))])),
        const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t.title,style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:5),Text(t.category,style:const TextStyle(color:muted,fontSize:11))])),
        const Icon(Icons.chevron_right,color:muted)
      ]))),
    if(tasks.where((t)=>!t.done).isEmpty)_empty('لا توجد مواعيد قادمة.')
  ]);
  Widget _analyticsPage(Key key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[
    const Text('التحليلات',style:TextStyle(fontSize:25,fontWeight:FontWeight.w900)),const SizedBox(height:6),const Text('افهم أداءك وراقب تطورك.',style:TextStyle(color:muted)),const SizedBox(height:22),
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('معدل الإنجاز',style:TextStyle(color:muted)),const SizedBox(height:14),Row(crossAxisAlignment:CrossAxisAlignment.end,children:[Text('${(progress*100).round()}%',style:const TextStyle(fontSize:42,fontWeight:FontWeight.w900)),const SizedBox(width:10),const Padding(padding:EdgeInsets.only(bottom:8),child:Text('نسبة إكمال مهامك',style:TextStyle(color:muted,fontSize:12)))]),
      const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(10),child:LinearProgressIndicator(value:progress,minHeight:10,color:green,backgroundColor:panel2))
    ])),const SizedBox(height:14),
    _stat('مهام مكتملة','$completed',Icons.verified_rounded,green),const SizedBox(height:10),_stat('مهام قيد التنفيذ','${tasks.length-completed}',Icons.timelapse_rounded,cyan),const SizedBox(height:10),_stat('مهام متأخرة','$overdue',Icons.alarm_rounded,pink)
  ]);
  Widget _profilePage(Key key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[
    const Text('ملفك الشخصي',style:TextStyle(fontSize:25,fontWeight:FontWeight.w900)),const SizedBox(height:25),Center(child:Column(children:[
      GestureDetector(onTap:pickAvatar,child:Stack(children:[_avatar(112),Positioned(bottom:0,right:0,child:Container(padding:const EdgeInsets.all(7),decoration:const BoxDecoration(color:blue,shape:BoxShape.circle),child:const Icon(Icons.edit,size:15)))])),
      const SizedBox(height:14),Text(user,style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),const Text('DIMENSION MEMBER',style:TextStyle(color:muted,fontSize:10,letterSpacing:2))
    ])),const SizedBox(height:28),TextField(controller:TextEditingController(text:user),decoration:const InputDecoration(labelText:'اسم العرض',prefixIcon:Icon(Icons.badge_outlined)),onSubmitted:(v){setState(()=>user=v.trim().isEmpty?user:v.trim());save();}),
    const SizedBox(height:14),ListTile(leading:const Icon(Icons.image_outlined,color:cyan),title:const Text('تغيير صورة العرض'),trailing:const Icon(Icons.chevron_right),onTap:pickAvatar),
    ListTile(leading:const Icon(Icons.info_outline,color:cyan),title:const Text('عن DIMENSION'),subtitle:const Text('إصدار 2.0 • مساحة عملك وإنجازك'))
  ]);
  Widget _empty(String s)=>Container(padding:const EdgeInsets.all(25),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(18)),child:Center(child:Text(s,style:const TextStyle(color:muted))));
}
