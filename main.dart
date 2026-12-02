import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FarmDb.instance.database;
  runApp(const FarmManagerApp());
}

class FarmManagerApp extends StatelessWidget {
  const FarmManagerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Farm Manager',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1F6B45),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF4F7F5),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Color(0xFFF4F7F5),
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: Color(0xFF183A2A), fontSize: 20, fontWeight: FontWeight.w700),
        iconTheme: IconThemeData(color: Color(0xFF183A2A)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7F9F7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    ),
    home: const HomeShell(),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}
class _HomeShellState extends State<HomeShell> {
  int index = 0;
  final pages = const [DashboardPage(), PlotsPage(), CropsPage(), FinancePage(), MorePage()];
  final titles = const ['ภาพรวมฟาร์ม', 'พื้นที่เกษตร', 'เพาะปลูก', 'บัญชี', 'เพิ่มเติม'];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(titles[index]), actions: [
      IconButton(onPressed: () => setState(() => index = 4), icon: const Icon(Icons.settings_outlined))
    ]),
    body: pages[index],
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (v) => setState(() => index = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'หน้าหลัก'),
        NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'พื้นที่'),
        NavigationDestination(icon: Icon(Icons.eco_outlined), selectedIcon: Icon(Icons.eco), label: 'เพาะปลูก'),
        NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'บัญชี'),
        NavigationDestination(icon: Icon(Icons.more_horiz), label: 'เพิ่มเติม'),
      ],
    ),
  );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, dynamic> stats = {};
  List<Map<String, dynamic>> tasks = [];
  String farmName = 'ฟาร์มของฉัน';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final values = await Future.wait([
      FarmDb.instance.stats(),
      FarmDb.instance.list('tasks'),
      FarmDb.instance.farmProfile(),
    ]);
    if (!mounted) return;
    setState(() {
      stats = values[0] as Map<String, dynamic>;
      tasks = (values[1] as List<Map<String, dynamic>>)
          .where((e) => e['done'] != 1).take(4).toList();
      farmName = (values[2] as Map<String, dynamic>)['name'] as String? ?? 'ฟาร์มของฉัน';
    });
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: load,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF174C35), Color(0xFF38865B)],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.eco, color: Colors.white70, size: 18),
                const SizedBox(width: 7),
                Text(farmName, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.15), borderRadius: BorderRadius.circular(30)),
                  child: const Text('โหมดออฟไลน์', style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ]),
              const SizedBox(height: 18),
              const Text('จัดการฟาร์ม\nได้ในที่เดียว', style: TextStyle(color: Colors.white, fontSize: 27, height: 1.15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 9),
              const Text('ติดตามพื้นที่ เพาะปลูก ต้นทุน และงานประจำวัน', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionTitle('ภาพรวมการดำเนินงาน', trailing: 'ข้อมูลในอุปกรณ์นี้'),
        const SizedBox(height: 9),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            StatCard(label: 'แปลงเกษตร', value: '${stats['plots'] ?? 0}', icon: Icons.grid_view_rounded),
            StatCard(label: 'รอบการปลูก', value: '${stats['crops'] ?? 0}', icon: Icons.grass),
            StatCard(label: 'รายจ่ายรวม', value: money(stats['expenses'] ?? 0), icon: Icons.payments_outlined),
            StatCard(label: 'งานที่ยังไม่เสร็จ', value: '${stats['tasks'] ?? 0}', icon: Icons.assignment_outlined),
          ],
        ),
        const SizedBox(height: 18),
        const SectionTitle('งานที่ต้องดำเนินการ'),
        const SizedBox(height: 7),
        if (tasks.isEmpty)
          const EmptyPanel(text: 'ไม่มีงานค้างในขณะนี้ เพิ่มงานใหม่ได้จากเมนู “เพิ่มเติม”')
        else
          ...tasks.map((t) => Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              leading: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: const Color(0xFFEAF4ED), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.event_note, color: Color(0xFF26734A)),
              ),
              title: Text(t['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(t['due_date'] ?? 'ไม่กำหนดวัน'),
              trailing: IconButton(
                tooltip: 'ทำเครื่องหมายว่าเสร็จแล้ว',
                icon: const Icon(Icons.check_circle_outline),
                onPressed: () async {
                  await FarmDb.instance.update('tasks', t['id'] as int, {'done': 1});
                  await load();
                },
              ),
            ),
          )),
        const SizedBox(height: 18),
        const SectionTitle('เริ่มต้นใช้งาน'),
        Card(
          child: Column(children: const [
            ListTile(leading: Icon(Icons.looks_one_outlined), title: Text('เพิ่มพื้นที่และแปลงเกษตร'), dense: true),
            Divider(height: 1, indent: 54),
            ListTile(leading: Icon(Icons.looks_two_outlined), title: Text('บันทึกรอบการเพาะปลูก'), dense: true),
            Divider(height: 1, indent: 54),
            ListTile(leading: Icon(Icons.looks_3_outlined), title: Text('บันทึกรายรับ รายจ่าย และผลผลิต'), dense: true),
          ]),
        ),
      ],
    ),
  );
}

class PlotsPage extends StatefulWidget {
  const PlotsPage({super.key});
  @override
  State<PlotsPage> createState() => _PlotsPageState();
}
class _PlotsPageState extends State<PlotsPage> {
  List<Map<String, dynamic>> items = [];
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { final x = await FarmDb.instance.list('plots'); if(mounted) setState(()=>items=x); }
  Future<void> add() async {
    final result = await showRecordDialog(context, title: 'เพิ่มแปลงเกษตร',
      fields: const [('name','ชื่อแปลง'),('area','ขนาดพื้นที่ (ไร่)'),('location','รายละเอียดที่ตั้ง')]);
    if (result != null) { await FarmDb.instance.insert('plots', result); load(); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(onPressed: add, icon: const Icon(Icons.add), label: const Text('เพิ่มแปลง')),
    body: items.isEmpty ? const EmptyPanel(text: 'ยังไม่มีแปลงเกษตร กด “เพิ่มแปลง” เพื่อเริ่มต้น') :
      ListView(padding: const EdgeInsets.all(12), children: items.map((e)=>Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.grass)),
        title: Text(e['name'] ?? ''), subtitle: Text('${e['area'] ?? 0} ไร่ • ${e['location'] ?? 'ไม่ระบุที่ตั้ง'}'),
        trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await FarmDb.instance.delete('plots', e['id'] as int); load(); }),
      ))).toList()),
  );
}

class CropsPage extends StatefulWidget {
  const CropsPage({super.key});
  @override
  State<CropsPage> createState() => _CropsPageState();
}
class _CropsPageState extends State<CropsPage> {
  List<Map<String, dynamic>> items = [];
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { final x=await FarmDb.instance.list('planting_cycles'); if(mounted)setState(()=>items=x); }
  Future<void> add() async {
    final r=await showRecordDialog(context,title:'บันทึกรอบการปลูก',fields:const [
      ('crop_name','ชื่อพืช'),('plot_name','ชื่อแปลง'),('plant_date','วันที่ปลูก (YYYY-MM-DD)'),('expected_harvest','วันเก็บเกี่ยวโดยประมาณ (YYYY-MM-DD)')]);
    if(r!=null){await FarmDb.instance.insert('planting_cycles',r);load();}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    floatingActionButton: FloatingActionButton.extended(onPressed:add,icon:const Icon(Icons.add),label:const Text('เพิ่มรอบปลูก')),
    body:items.isEmpty?const EmptyPanel(text:'ยังไม่มีข้อมูลการเพาะปลูก'):ListView(padding:const EdgeInsets.all(12),children:items.map((e)=>Card(child:ListTile(
      leading:const CircleAvatar(child:Icon(Icons.spa)),title:Text(e['crop_name']??''),
      subtitle:Text('แปลง: ${e['plot_name']??'-'}\\nปลูก: ${e['plant_date']??'-'} • เก็บเกี่ยว: ${e['expected_harvest']??'-'}'),
      isThreeLine:true,trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{await FarmDb.instance.delete('planting_cycles',e['id'] as int);load();}),
    ))).toList()),
  );
}

class FinancePage extends StatefulWidget {
  const FinancePage({super.key});
  @override
  State<FinancePage> createState() => _FinancePageState();
}
class _FinancePageState extends State<FinancePage> {
  List<Map<String,dynamic>> items=[];
  double income=0,expense=0;
  @override
  void initState(){super.initState();load();}
  Future<void> load()async{
    final x=await FarmDb.instance.list('transactions');
    double inc=0,exp=0; for(final e in x){final a=(e['amount'] as num?)?.toDouble()??0;if(e['type']=='income')inc+=a;else exp+=a;}
    if(mounted)setState(()=>{items=x,income=inc,expense=exp});
  }
  Future<void> add()async{
    String type='expense';
    final r=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx){
      final title=TextEditingController(),amount=TextEditingController(),date=TextEditingController(text:DateFormat('yyyy-MM-dd').format(DateTime.now()));
      return StatefulBuilder(builder:(ctx,setLocal)=>AlertDialog(title:const Text('เพิ่มรายการบัญชี'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:type,decoration:const InputDecoration(labelText:'ประเภท'),items:const [DropdownMenuItem(value:'expense',child:Text('รายจ่าย')),DropdownMenuItem(value:'income',child:Text('รายรับ'))],onChanged:(v)=>setLocal(()=>type=v??'expense')),
        TextField(controller:title,decoration:const InputDecoration(labelText:'รายละเอียด')),
        TextField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'จำนวนเงิน (บาท)')),
        TextField(controller:date,decoration:const InputDecoration(labelText:'วันที่ (YYYY-MM-DD)')),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('ยกเลิก')),FilledButton(onPressed:()=>Navigator.pop(ctx,{'type':type,'title':title.text,'amount':double.tryParse(amount.text)??0,'date':date.text}),child:const Text('บันทึก'))]));
    });
    if(r!=null){await FarmDb.instance.insert('transactions',r);load();}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    floatingActionButton:FloatingActionButton.extended(onPressed:add,icon:const Icon(Icons.add),label:const Text('เพิ่มรายการ')),
    body:ListView(padding:const EdgeInsets.all(12),children:[
      Row(children:[Expanded(child:StatCard(label:'รายรับ',value:money(income),icon:Icons.arrow_downward)),const SizedBox(width:10),Expanded(child:StatCard(label:'รายจ่าย',value:money(expense),icon:Icons.arrow_upward))]),
      Card(child:ListTile(title:const Text('ยอดคงเหลือ'),trailing:Text(money(income-expense),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)))),
      const SectionTitle('ประวัติรายการ'),
      if(items.isEmpty)const EmptyPanel(text:'ยังไม่มีรายการบัญชี'),
      ...items.map((e)=>Card(child:ListTile(leading:Icon(e['type']=='income'?Icons.add_circle:Icons.remove_circle,color:e['type']=='income'?Colors.green:Colors.red),
        title:Text(e['title']??''),subtitle:Text(e['date']??''),trailing:Text('${e['type']=='income'?'+':'-'}${money(e['amount']??0)}'))))
    ]),
  );
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  Widget _menu(BuildContext context, {required IconData icon, required String title,
    required String subtitle, required VoidCallback onTap, bool comingSoon = false}) {
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFEAF4ED), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: const Color(0xFF26734A)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: comingSoon
          ? const Text('เตรียมไว้', style: TextStyle(fontSize: 11, color: Colors.grey))
          : const Icon(Icons.chevron_right),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
    children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 8, 4, 10),
        child: Text('จัดการระบบ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      _menu(context, icon: Icons.tune, title: 'ควบคุมอุปกรณ์ฟาร์ม',
        subtitle: 'จัดการรายการอุปกรณ์และสถานะต้นแบบ',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeviceControlPage()))),
      _menu(context, icon: Icons.event_note, title: 'ตารางงานและแจ้งเตือน',
        subtitle: 'สร้างงาน กำหนดวัน และติดตามความคืบหน้า',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasksPage()))),
      _menu(context, icon: Icons.agriculture, title: 'บันทึกผลผลิต',
        subtitle: 'ปริมาณผลผลิต วันที่เก็บเกี่ยว และหน่วย',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HarvestPage()))),
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text('ข้อมูลและการตั้งค่า', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      _menu(context, icon: Icons.warehouse_outlined, title: 'ข้อมูลฟาร์ม',
        subtitle: 'ชื่อฟาร์มและข้อมูลพื้นฐาน',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarmSettingsPage()))),
      _menu(context, icon: Icons.groups_outlined, title: 'ผู้ใช้งานและสิทธิ์',
        subtitle: 'เตรียมโครงสร้างสำหรับทีมงานหลายคน',
        comingSoon: true,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeamPage()))),
      _menu(context, icon: Icons.cloud_outlined, title: 'พยากรณ์อากาศ',
        subtitle: 'เตรียมเชื่อมต่อบริการพยากรณ์อากาศ',
        comingSoon: true,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoPage(
          title: 'พยากรณ์อากาศ', message: 'โมดูลนี้ยังไม่ได้เชื่อมต่อ Weather API ต้องใช้อินเทอร์เน็ตเพื่อรับข้อมูลพยากรณ์')))),
      _menu(context, icon: Icons.map_outlined, title: 'แผนที่ฟาร์ม',
        subtitle: 'เตรียมบันทึกพิกัดและขอบเขตแปลง',
        comingSoon: true,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoPage(
          title: 'แผนที่ฟาร์ม', message: 'โมดูลแผนที่จะพัฒนาในขั้นถัดไป')))),
      _menu(context, icon: Icons.backup_outlined, title: 'สำรองข้อมูล',
        subtitle: 'การส่งออกและกู้คืนข้อมูลจะเพิ่มในรุ่นถัดไป',
        comingSoon: true,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoPage(
          title: 'สำรองข้อมูล', message: 'ฟังก์ชันสำรองและกู้คืนข้อมูลยังอยู่ระหว่างพัฒนา')))),
      const Padding(
        padding: EdgeInsets.only(top: 22),
        child: Text('Farm Manager • รุ่นพัฒนา 1.1.0', textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black45, fontSize: 12)),
      ),
    ],
  );
}

class FarmSettingsPage extends StatefulWidget {
  const FarmSettingsPage({super.key});
  @override
  State<FarmSettingsPage> createState() => _FarmSettingsPageState();
}

class _FarmSettingsPageState extends State<FarmSettingsPage> {
  final controller = TextEditingController();
  bool loading = true;

  @override
  void initState() {
    super.initState();
    FarmDb.instance.farmProfile().then((profile) {
      controller.text = profile['name'] as String? ?? 'ฟาร์มของฉัน';
      if (mounted) setState(() => loading = false);
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ข้อมูลฟาร์ม')),
    body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Icon(Icons.agriculture, size: 54, color: Color(0xFF26734A)),
        const SizedBox(height: 12),
        const Text('ข้อมูลพื้นฐาน', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        TextField(controller: controller, decoration: const InputDecoration(
          labelText: 'ชื่อฟาร์ม', prefixIcon: Icon(Icons.home_work_outlined))),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            if (controller.text.trim().isEmpty) return;
            await FarmDb.instance.updateFarmName(controller.text);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('บันทึกชื่อฟาร์มแล้ว')));
              Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.save_outlined),
          label: const Text('บันทึกข้อมูล'),
        ),
        const SizedBox(height: 20),
        const Card(child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('ข้อมูลนี้จัดเก็บในโทรศัพท์เครื่องนี้ก่อน เมื่อพัฒนาระบบบัญชีผู้ใช้และ Cloud Sync จะสามารถใช้ข้อมูลฟาร์มชุดเดียวกันร่วมกันได้'),
        )),
      ],
    ),
  );
}

class TeamPage extends StatelessWidget {
  const TeamPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ผู้ใช้งานและสิทธิ์')),
    body: ListView(padding: const EdgeInsets.all(16), children: const [
      Icon(Icons.groups_outlined, size: 56, color: Color(0xFF26734A)),
      SizedBox(height: 12),
      Text('เตรียมรองรับการทำงานเป็นทีม', textAlign: TextAlign.center,
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      SizedBox(height: 12),
      Text('โครงสร้างฐานข้อมูลเตรียมรองรับเจ้าของฟาร์ม ผู้จัดการ และสมาชิก พร้อมสถานะสมาชิกและประวัติการทำรายการ'),
      SizedBox(height: 14),
      Card(child: Column(children: [
        ListTile(leading: Icon(Icons.admin_panel_settings_outlined), title: Text('เจ้าของฟาร์ม'), subtitle: Text('จัดการทุกส่วนและกำหนดสิทธิ์')),
        Divider(height: 1),
        ListTile(leading: Icon(Icons.manage_accounts_outlined), title: Text('ผู้จัดการ'), subtitle: Text('ดูแลพื้นที่ งาน และการดำเนินงาน')),
        Divider(height: 1),
        ListTile(leading: Icon(Icons.person_outline), title: Text('สมาชิก'), subtitle: Text('บันทึกงานและข้อมูลตามสิทธิ์ที่ได้รับ')),
      ])),
      SizedBox(height: 12),
      Text('การเชิญสมาชิก การเข้าสู่ระบบ การกำหนดสิทธิ์จริง และการซิงก์ข้อมูลข้ามเครื่องยังไม่เปิดใช้งาน ต้องพัฒนาระบบบัญชีผู้ใช้และเซิร์ฟเวอร์ก่อน'),
    ]),
  );
}

class TasksPage extends StatefulWidget { const TasksPage({super.key}); @override State<TasksPage> createState()=>_TasksPageState(); }
class _TasksPageState extends State<TasksPage>{
  List<Map<String,dynamic>> items=[];
  @override void initState(){super.initState();load();}
  Future<void> load()async{final x=await FarmDb.instance.list('tasks');if(mounted)setState(()=>items=x);}
  Future<void> add()async{final r=await showRecordDialog(context,title:'เพิ่มงาน',fields:const [('title','ชื่องาน'),('due_date','กำหนดวัน (YYYY-MM-DD)'),('notes','หมายเหตุ')]);if(r!=null){r['done']=0;await FarmDb.instance.insert('tasks',r);load();}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('ตารางงาน')),floatingActionButton:FloatingActionButton(onPressed:add,child:const Icon(Icons.add)),body:items.isEmpty?const EmptyPanel(text:'ยังไม่มีงาน'):ListView(children:items.map((e)=>CheckboxListTile(value:e['done']==1,title:Text(e['title']??''),subtitle:Text('${e['due_date']??''} ${e['notes']??''}'),onChanged:(v)async{await FarmDb.instance.update('tasks',e['id'] as int,{'done':v==true?1:0});load();})).toList()));
}

class HarvestPage extends StatefulWidget { const HarvestPage({super.key}); @override State<HarvestPage> createState()=>_HarvestPageState(); }
class _HarvestPageState extends State<HarvestPage>{
  List<Map<String,dynamic>> items=[];
  @override void initState(){super.initState();load();}
  Future<void> load()async{final x=await FarmDb.instance.list('harvests');if(mounted)setState(()=>items=x);}
  Future<void> add()async{final r=await showRecordDialog(context,title:'บันทึกผลผลิต',fields:const [('crop_name','ชนิดพืช'),('quantity','ปริมาณ'),('unit','หน่วย เช่น กก.'),('date','วันที่เก็บเกี่ยว')]);if(r!=null){await FarmDb.instance.insert('harvests',r);load();}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('ผลผลิต')),floatingActionButton:FloatingActionButton(onPressed:add,child:const Icon(Icons.add)),body:items.isEmpty?const EmptyPanel(text:'ยังไม่มีข้อมูลผลผลิต'):ListView(children:items.map((e)=>ListTile(leading:const Icon(Icons.inventory_2_outlined),title:Text(e['crop_name']??''),subtitle:Text(e['date']??''),trailing:Text('${e['quantity']??0} ${e['unit']??''}'))).toList()));
}


class DeviceControlPage extends StatefulWidget {
  const DeviceControlPage({super.key});
  @override State<DeviceControlPage> createState() => _DeviceControlPageState();
}
class _DeviceControlPageState extends State<DeviceControlPage> {
  List<Map<String,dynamic>> devices = [];
  bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    var rows = await FarmDb.instance.list('devices');
    if (rows.isEmpty) {
      final samples = [
        {'name':'ปั๊มน้ำหลัก','category':'ปั๊มน้ำ','protocol':'ยังไม่เชื่อมต่อ','is_on':0,'location':'โรงปั๊ม'},
        {'name':'วาล์วน้ำแปลง 1','category':'วาล์วน้ำ','protocol':'ยังไม่เชื่อมต่อ','is_on':0,'location':'แปลง 1'},
        {'name':'พัดลมโรงเรือน','category':'พัดลม','protocol':'ยังไม่เชื่อมต่อ','is_on':0,'location':'โรงเรือน'},
      ];
      for (final d in samples) { await FarmDb.instance.insert('devices', d); }
      rows = await FarmDb.instance.list('devices');
    }
    if (mounted) setState(() { devices = rows; loading = false; });
  }
  IconData deviceIcon(String c) {
    if (c.contains('น้ำ') || c.contains('ปั๊ม')) return Icons.water;
    if (c.contains('พัดลม')) return Icons.air;
    if (c.contains('ไฟ')) return Icons.lightbulb_outline;
    return Icons.settings_remote;
  }
  Future<void> toggle(Map<String,dynamic> d, bool value) async {
    await FarmDb.instance.update('devices', d['id'] as int, {'is_on': value ? 1 : 0});
    await load();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${d['name']}: เปลี่ยนสถานะในแอปแล้ว (ยังไม่ได้ส่งคำสั่งไปยังอุปกรณ์จริง)')));
  }
  Future<void> addDevice() async {
    final r = await showRecordDialog(context, title:'เพิ่มอุปกรณ์', fields:const [
      ('name','ชื่ออุปกรณ์'),('category','ประเภท เช่น ปั๊มน้ำ / วาล์ว / พัดลม'),
      ('protocol','วิธีเชื่อมต่อ เช่น Bluetooth / LoRa / 4G'),('location','ตำแหน่งติดตั้ง')]);
    if (r != null) { r['is_on']=0; await FarmDb.instance.insert('devices', r); load(); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ควบคุมอุปกรณ์ฟาร์ม')),
    floatingActionButton: FloatingActionButton.extended(onPressed:addDevice, icon:const Icon(Icons.add), label:const Text('เพิ่มอุปกรณ์')),
    body: loading ? const Center(child:CircularProgressIndicator()) : ListView(padding:const EdgeInsets.all(12), children:[
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Theme.of(context).colorScheme.secondaryContainer,borderRadius:BorderRadius.circular(16)),
        child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('ศูนย์ควบคุม Smart Farm',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
          SizedBox(height:6),
          Text('ต้นแบบหน้าจอควบคุม: สถานะสวิตช์จะถูกบันทึกในโทรศัพท์เท่านั้น ยังไม่เชื่อมต่อรีเลย์หรือเซ็นเซอร์จริง'),
        ])),
      const SizedBox(height:12),
      const SectionTitle('อุปกรณ์ของฉัน'),
      ...devices.map((d)=>Card(child:SwitchListTile(
        secondary:CircleAvatar(child:Icon(deviceIcon(d['category']??''))),
        title:Text(d['name']??'อุปกรณ์'),
        subtitle:Text('${d['category']??''} • ${d['location']??''}\nการเชื่อมต่อ: ${d['protocol']??'ยังไม่ระบุ'}'),
        isThreeLine:true,
        value:d['is_on']==1,
        onChanged:(v)=>toggle(d,v),
      ))),
      const SizedBox(height:8),
      const SectionTitle('เซ็นเซอร์'),
      const Card(child:ListTile(leading:Icon(Icons.water_drop_outlined),title:Text('ความชื้นดิน'),subtitle:Text('ยังไม่มีเซ็นเซอร์เชื่อมต่อ'),trailing:Text('-- %'))),
      const Card(child:ListTile(leading:Icon(Icons.thermostat),title:Text('อุณหภูมิ'),subtitle:Text('ยังไม่มีเซ็นเซอร์เชื่อมต่อ'),trailing:Text('-- °C'))),
      const Card(child:ListTile(leading:Icon(Icons.opacity),title:Text('ระดับน้ำ'),subtitle:Text('ยังไม่มีเซ็นเซอร์เชื่อมต่อ'),trailing:Text('--'))),
    ]),
  );
}

class InfoPage extends StatelessWidget { final String title,message; const InfoPage({super.key,required this.title,required this.message}); @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(title)),body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(message,textAlign:TextAlign.center)))); }

Future<Map<String,dynamic>?> showRecordDialog(BuildContext context,{required String title,required List<(String,String)> fields})async{
  final controllers={for(final f in fields)f.$1:TextEditingController()};
  return showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>AlertDialog(title:Text(title),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:fields.map((f)=>TextField(controller:controllers[f.$1],decoration:InputDecoration(labelText:f.$2))).toList())),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('ยกเลิก')),FilledButton(onPressed:()=>Navigator.pop(ctx,{for(final f in fields)f.$1:controllers[f.$1]!.text}),child:const Text('บันทึก'))]));
}
String money(dynamic n)=>NumberFormat('#,##0.##').format((n as num).toDouble());
class StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const StatCard({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE7EDE8)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xFF26734A), size: 21),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF183A2A))),
        ),
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    ),
  );
}
class SectionTitle extends StatelessWidget{final String title;final String? trailing;const SectionTitle(this.title,{super.key,this.trailing});@override Widget build(BuildContext context)=>Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(title,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),if(trailing!=null)Text(trailing!,style:const TextStyle(color:Colors.black45,fontSize:12))]);}
class EmptyPanel extends StatelessWidget{final String text;const EmptyPanel({super.key,required this.text});@override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(24),margin:const EdgeInsets.symmetric(vertical:12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Column(children:[const Icon(Icons.eco_outlined,size:36,color:Colors.green),const SizedBox(height:8),Text(text,textAlign:TextAlign.center,style:const TextStyle(color:Colors.black54))]));}
