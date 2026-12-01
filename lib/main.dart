import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'services/api_service.dart';

const ink = Color(0xFF0B0F0C);
const panel = Color(0xFF151B17);
const panel2 = Color(0xFF1B241D);
const lime = Color(0xFFC8F169);
const muted = Color(0xFF89968C);
const line = Color(0xFF2A342D);
const danger = Color(0xFFFF8D84);

String dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
String prettyDate(String value) => DateFormat('d MMM yyyy').format(DateTime.parse(value));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.instance.restoreSession();
  runApp(const FormApp());
}

class FormApp extends StatelessWidget {
  const FormApp({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      title: 'FORM — Gym Tracker', debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: ink,
        colorScheme: base.colorScheme.copyWith(primary: lime, secondary: lime, surface: panel, onPrimary: ink),
        textTheme: base.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
        appBarTheme: const AppBarTheme(backgroundColor: ink, foregroundColor: Colors.white, elevation: 0, centerTitle: false),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: panel,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: lime)),
          hintStyle: const TextStyle(color: muted, fontSize: 13), labelStyle: const TextStyle(color: muted),
        ),
        cardTheme: CardThemeData(color: panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: line)), elevation: 0),
        navigationBarTheme: const NavigationBarThemeData(backgroundColor: panel, indicatorColor: Color(0x334A5D37), labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override State<AuthGate> createState() => _AuthGateState();
}
class _AuthGateState extends State<AuthGate> {
  AppUser? user = ApiService.instance.currentUser;
  void signedIn() => setState(() => user = ApiService.instance.currentUser);
  void signedOut() => setState(() => user = null);
  @override Widget build(BuildContext context) => user == null
      ? SignInScreen(onSignedIn: signedIn)
      : MainShell(user: user!, onSignOut: signedOut);
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.onSignedIn});
  final VoidCallback onSignedIn;
  @override State<SignInScreen> createState() => _SignInScreenState();
}
class _SignInScreenState extends State<SignInScreen> {
  final email = TextEditingController(), password = TextEditingController(), name = TextEditingController();
  bool register = false, busy = false, obscure = true;
  String? error;
  @override void dispose() { email.dispose(); password.dispose(); name.dispose(); super.dispose(); }
  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    if (!ApiService.instance.configured) {
      setState(() => error = 'Configure API_BASE_URL with your deployed Next.js URL before running this app.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      if (register) {
        if (name.text.trim().isEmpty) throw const ApiException('Enter your name.');
        await ApiService.instance.register(name.text, email.text, password.text);
      } else {
        await ApiService.instance.signIn(email.text, password.text);
      }
      widget.onSignedIn();
    } catch (e) {
      setState(() => error = e is ApiException ? e.message : 'Could not connect to the Next.js server.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(26), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Container(width: 38,height: 38,decoration: BoxDecoration(color: lime,borderRadius: BorderRadius.circular(11)),child: const Icon(Icons.fitness_center,color: ink)),const SizedBox(width: 11),const Text('FORM',style: TextStyle(fontSize: 24,fontWeight: FontWeight.w700,letterSpacing: 2)),const Text('.',style: TextStyle(color: lime,fontSize: 25))]),
    const SizedBox(height: 68),const Text('YOUR TRAINING, IN FOCUS',style: TextStyle(color: lime,fontSize: 10,letterSpacing: 1.8)),const SizedBox(height: 14),Text(register?'Start your journey.':'Good to see you.',style: const TextStyle(fontSize: 34,fontWeight: FontWeight.w700)),const SizedBox(height: 8),const Text('Your training history, progress and consistency — all in one place.',style: TextStyle(color: muted,height: 1.5)),const SizedBox(height: 34),
    if(register) ...[TextField(controller:name,textCapitalization:TextCapitalization.words,decoration:const InputDecoration(labelText:'Full name',hintText:'Your name')),const SizedBox(height:14)],
    TextField(controller:email,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.username],decoration:const InputDecoration(labelText:'Email address',hintText:'you@example.com')),const SizedBox(height:14),
    TextField(controller:password,obscureText:obscure,autofillHints:[register?AutofillHints.newPassword:AutofillHints.password],decoration:InputDecoration(labelText:'Password',hintText:'At least 6 characters',suffixIcon:IconButton(onPressed:()=>setState(()=>obscure=!obscure),icon:Icon(obscure?Icons.visibility_outlined:Icons.visibility_off_outlined)))),
    if(error!=null) ...[const SizedBox(height:14),Text(error!,style:const TextStyle(color:danger,fontSize:12))],const SizedBox(height:22),
    SizedBox(width:double.infinity,height:52,child:FilledButton(onPressed:busy?null:submit,style:FilledButton.styleFrom(backgroundColor:lime,foregroundColor:ink),child:Text(busy?'PLEASE WAIT':register?'CREATE ACCOUNT':'SIGN IN',style:const TextStyle(fontWeight:FontWeight.w800,letterSpacing:1)))),const SizedBox(height:18),
    Center(child:TextButton(onPressed:busy?null:()=>setState((){register=!register;error=null;}),child:Text(register?'Already have an account? Sign in':'New here? Create an account',style:const TextStyle(color:lime)))),const SizedBox(height:35),
    const Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(Icons.verified_user_outlined,color:muted,size:15),SizedBox(width:7),Text('Secure sign-in through your Next.js server',style:TextStyle(color:muted,fontSize:10))]),
  ]))))));
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.user, required this.onSignOut});
  final AppUser user; final VoidCallback onSignOut;
  @override State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int tab = 0;
  bool loading = true;
  List<WorkoutEntry> workouts = [];
  List<WeightEntry> weights = [];
  Timer? syncTimer;
  @override void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); refresh(); syncTimer = Timer.periodic(const Duration(seconds: 8), (_) => refresh(silent: true)); }
  @override void dispose() { syncTimer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) refresh(silent: true); }

  Future<void> refresh({bool silent = false}) async {
    try {
      final results = await Future.wait([ApiService.instance.getWorkouts(), ApiService.instance.getWeights()]);
      if (!mounted) return;
      setState(() { workouts = results[0] as List<WorkoutEntry>; weights = results[1] as List<WeightEntry>; loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; });
      if (e is ApiException && e.message.toLowerCase().contains('session expired')) {
        await ApiService.instance.signOut();
        widget.onSignOut();
        return;
      }
      if (!silent) _message(e is ApiException ? e.message : 'Unable to reach the server.');
    }
  }

  void _message(String message) { if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating)); }
  Future<void> _logout() async { await ApiService.instance.logout(); widget.onSignOut(); }
  Future<void> _deleteWorkout(WorkoutEntry item) async {
    final yes = await _confirm('Delete workout?', 'Remove ${item.title} from ${prettyDate(item.dateKey)}?');
    if (!mounted || yes != true) return;
    try { await ApiService.instance.deleteWorkout(item.id); await refresh(silent: true); _message('Workout deleted'); }
    catch (e) { _message(e.toString()); }
  }
  Future<void> _deleteWeight(WeightEntry item) async {
    final yes = await _confirm('Delete weight entry?', 'Remove ${item.weightKg.toStringAsFixed(1)} kg?');
    if (!mounted || yes != true) return;
    try { await ApiService.instance.deleteWeight(item.id); await refresh(silent: true); _message('Weight entry deleted'); }
    catch (e) { _message(e.toString()); }
  }
  Future<bool?> _confirm(String title, String detail) => showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:Text(title),content:Text(detail),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete',style:TextStyle(color:danger))) ]));

  Future<void> _editWorkout({WorkoutEntry? entry}) async {
    final title = TextEditingController(text: entry?.title ?? '');
    final exercises = TextEditingController(text: entry?.exercises ?? '');
    final duration = TextEditingController(text: '${entry?.durationMinutes ?? 60}');
    final notes = TextEditingController(text: entry?.notes ?? '');
    DateTime selected = DateTime.tryParse(entry?.dateKey ?? '') ?? DateTime.now();
    final result = await showDialog<bool>(context:context, builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      backgroundColor: panel, scrollable: true, title: Text(entry==null?'Log a workout':'Edit workout'),
      content: SizedBox(width:460, child: Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('01 / SESSION DATE · START HERE',style:TextStyle(color:lime,fontSize:10,letterSpacing:1.1)),const SizedBox(height:8),
        OutlinedButton.icon(onPressed:()async{final picked=await showDatePicker(context:ctx,initialDate:selected,firstDate:DateTime(2000),lastDate:DateTime(2100));if(picked!=null)setDialog(()=>selected=picked);},icon:const Icon(Icons.calendar_month),label:Text(prettyDate(dateKey(selected)))),const SizedBox(height:14),
        TextField(controller:title,decoration:const InputDecoration(labelText:'Workout name',hintText:'Push day · Chest & triceps')),const SizedBox(height:12),
        TextField(controller:exercises,maxLines:5,decoration:const InputDecoration(labelText:'Exercises & sets',hintText:'Bench press — 3 × 10 @ 40 kg')),const SizedBox(height:12),
        TextField(controller:duration,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Duration (minutes)')),const SizedBox(height:12),
        TextField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Notes (optional)')),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),style:FilledButton.styleFrom(backgroundColor:lime,foregroundColor:ink),child:Text(entry==null?'SAVE WORKOUT':'SAVE CHANGES'))],
    )));
    if (!mounted) { title.dispose(); exercises.dispose(); duration.dispose(); notes.dispose(); return; }
    if (result == true) {
      try {
        if (title.text.trim().isEmpty) throw const ApiException('Workout name is required.');
        final item = WorkoutEntry(id:entry?.id ?? '',dateKey:dateKey(selected),title:title.text.trim(),exercises:exercises.text.trim(),durationMinutes:int.tryParse(duration.text)??0,notes:notes.text.trim());
        await ApiService.instance.saveWorkout(item,isNew:entry==null); await refresh(silent:true); _message(entry==null?'Workout saved':'Workout updated');
      } catch(e) { _message(e is ApiException?e.message:'Could not save workout.'); }
    }
    title.dispose(); exercises.dispose(); duration.dispose(); notes.dispose();
  }

  Future<void> _editWeight({WeightEntry? entry}) async {
    final weight = TextEditingController(text:entry==null?'':entry.weightKg.toStringAsFixed(1));
    final note = TextEditingController(text:entry?.note??'');
    DateTime selected = DateTime.tryParse(entry?.dateKey??'') ?? DateTime.now();
    final result = await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      backgroundColor:panel,title:Text(entry==null?'Log your weight':'Edit weight'),
      content:SizedBox(width:440,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('01 / ENTRY DATE · START HERE',style:TextStyle(color:lime,fontSize:10,letterSpacing:1.1)),const SizedBox(height:8),
        OutlinedButton.icon(onPressed:()async{final picked=await showDatePicker(context:ctx,initialDate:selected,firstDate:DateTime(2000),lastDate:DateTime(2100));if(picked!=null)setDialog(()=>selected=picked);},icon:const Icon(Icons.calendar_month),label:Text(prettyDate(dateKey(selected)))),const SizedBox(height:14),
        TextField(controller:weight,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Body weight (kg)',hintText:'60.0')),const SizedBox(height:12),
        TextField(controller:note,decoration:const InputDecoration(labelText:'Note (optional)',hintText:'Morning, fasted…')),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),style:FilledButton.styleFrom(backgroundColor:lime,foregroundColor:ink),child:Text(entry==null?'SAVE WEIGHT':'SAVE CHANGES'))],
    )));
    if (!mounted) { weight.dispose(); note.dispose(); return; }
    if (result == true) {
      try {
        final value = double.tryParse(weight.text);
        if (value == null || value <= 0 || value > 500) throw const ApiException('Enter a valid body weight.');
        final item = WeightEntry(id:entry?.id??'',dateKey:dateKey(selected),weightKg:value,note:note.text.trim());
        await ApiService.instance.saveWeight(item,isNew:entry==null); await refresh(silent:true); _message(entry==null?'Weight saved':'Weight updated');
      } catch(e) { _message(e is ApiException?e.message:'Could not save weight.'); }
    }
    weight.dispose(); note.dispose();
  }

  Future<void> _copyWorkout(WorkoutEntry item) async {
    final text = 'WORKOUT — ${prettyDate(item.dateKey)}\n${item.title}\n\n${item.exercises.isEmpty?'No exercise details added.':item.exercises}\n\nDuration: ${item.durationMinutes} min${item.notes.isEmpty?'':'\nNotes: ${item.notes}'}\n\nLogged with FORM Gym Tracker';
    await Clipboard.setData(ClipboardData(text:text)); _message('Workout copied — ready to share');
  }

  @override Widget build(BuildContext context) {
    final pages = [
      OverviewPage(workouts:workouts,weights:weights,onAddWorkout:()=>_editWorkout(),onAddWeight:()=>_editWeight(),onWorkouts:()=>setState(()=>tab=1),onCopy:_copyWorkout,onRefresh:()=>refresh()),
      WorkoutsPage(workouts:workouts,onAdd:()=>_editWorkout(),onEdit:(item)=>_editWorkout(entry:item),onDelete:_deleteWorkout,onCopy:_copyWorkout),
      WeightsPage(weights:weights,onAdd:()=>_editWeight(),onEdit:(item)=>_editWeight(entry:item),onDelete:_deleteWeight),
    ];
    return Scaffold(
      appBar:AppBar(title:const Row(children:[Icon(Icons.fitness_center,color:lime),SizedBox(width:10),Text('FORM',style:TextStyle(fontWeight:FontWeight.w800,letterSpacing:2)),Text('.',style:TextStyle(color:lime,fontWeight:FontWeight.w800))]),actions:[if(loading)const Padding(padding:EdgeInsets.symmetric(horizontal:10),child:Center(child:SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:lime)))),IconButton(tooltip:'Refresh',onPressed:()=>refresh(),icon:const Icon(Icons.sync)),PopupMenuButton<String>(onSelected:(value){if(value=='logout')_logout();},itemBuilder:(_)=>[PopupMenuItem(value:'profile',enabled:false,child:Text(widget.user.email,style:const TextStyle(fontSize:11))),const PopupMenuDivider(),const PopupMenuItem(value:'logout',child:Text('Sign out'))])]),
      body:IndexedStack(index:tab,children:pages),
      bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(value)=>setState(()=>tab=value),destinations:const [NavigationDestination(icon:Icon(Icons.grid_view_outlined),selectedIcon:Icon(Icons.grid_view),label:'Home'),NavigationDestination(icon:Icon(Icons.fitness_center_outlined),selectedIcon:Icon(Icons.fitness_center),label:'Workouts'),NavigationDestination(icon:Icon(Icons.monitor_weight_outlined),selectedIcon:Icon(Icons.monitor_weight),label:'Weight')]),
    );
  }
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key,required this.workouts,required this.weights,required this.onAddWorkout,required this.onAddWeight,required this.onWorkouts,required this.onCopy,required this.onRefresh});
  final List<WorkoutEntry> workouts; final List<WeightEntry> weights; final VoidCallback onAddWorkout,onAddWeight,onWorkouts; final ValueChanged<WorkoutEntry> onCopy; final Future<void> Function() onRefresh;
  @override Widget build(BuildContext context) {
    final now=DateTime.now(); final weekStart=now.subtract(Duration(days:(now.weekday-1))); final weekCount=workouts.where((w){final date=DateTime.parse(w.dateKey);return !date.isBefore(DateTime(weekStart.year,weekStart.month,weekStart.day));}).length;
    final latest=weights.isEmpty?null:weights.first; final delta=weights.length<2?null:weights[0].weightKg-weights[1].weightKg;
    final days=workouts.map((w)=>w.dateKey).toSet(); var cursor=DateTime(now.year,now.month,now.day); if(!days.contains(dateKey(cursor)))cursor=cursor.subtract(const Duration(days:1)); var streak=0; while(days.contains(dateKey(cursor))){streak++;cursor=cursor.subtract(const Duration(days:1));}
    final monthCount=workouts.where((w)=>w.dateKey.startsWith(DateFormat('yyyy-MM').format(now))).length;
    return RefreshIndicator(color:lime,onRefresh:onRefresh,child:ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[
      Text(DateFormat('EEEE, d MMMM').format(now).toUpperCase(),style:const TextStyle(color:muted,fontSize:10,letterSpacing:1.5)),const SizedBox(height:8),
      const Text('Keep showing up.',style:TextStyle(fontSize:29,fontWeight:FontWeight.w800,letterSpacing:-.8)),const SizedBox(height:5),const Text('Your progress, one session at a time.',style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:20),
      GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.45,crossAxisSpacing:10,mainAxisSpacing:10,children:[
        KpiCard(label:'TOTAL WORKOUTS',value:'${workouts.length}',hint:'$monthCount this month',icon:Icons.fitness_center),KpiCard(label:'THIS WEEK',value:'$weekCount',hint:'Sessions since Monday',icon:Icons.bolt_outlined),KpiCard(label:'CURRENT WEIGHT',value:latest==null?'—':'${latest.weightKg.toStringAsFixed(1)} kg',hint:latest==null?'Add your first weigh-in':prettyDate(latest.dateKey),icon:Icons.monitor_weight_outlined),KpiCard(label:'DAY STREAK',value:'$streak',hint:streak==0?'Start a new streak':'Keep the momentum',icon:Icons.local_fire_department_outlined),
      ]),const SizedBox(height:18),
      Row(children:[const Expanded(child:Text('RECENT WORKOUTS',style:TextStyle(color:muted,fontSize:10,letterSpacing:1.3,fontWeight:FontWeight.w700))),TextButton(onPressed:onWorkouts,child:const Text('View all'))]),
      if(workouts.isEmpty) EmptyPanel(text:'Your log is waiting. Add your first workout.',action:'LOG WORKOUT',onPressed:onAddWorkout)
      else ...workouts.take(3).map((w)=>WorkoutTile(item:w,onEdit:onWorkouts,onDelete:onWorkouts,onCopy:()=>onCopy(w))),
      const SizedBox(height:12),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:onAddWorkout,icon:const Icon(Icons.add),label:const Text('Log workout'))),const SizedBox(width:10),Expanded(child:OutlinedButton.icon(onPressed:onAddWeight,icon:const Icon(Icons.monitor_weight_outlined),label:const Text('Add weight')))]),
      if(delta!=null)Padding(padding:const EdgeInsets.only(top:15),child:Text('Weight change vs previous entry: ${delta>0?'+':''}${delta.toStringAsFixed(1)} kg',style:const TextStyle(color:muted,fontSize:11))),
    ]));
  }
}

class WorkoutsPage extends StatefulWidget {
  const WorkoutsPage({super.key,required this.workouts,required this.onAdd,required this.onEdit,required this.onDelete,required this.onCopy});
  final List<WorkoutEntry> workouts; final VoidCallback onAdd; final ValueChanged<WorkoutEntry> onEdit,onDelete,onCopy;
  @override State<WorkoutsPage> createState()=>_WorkoutsPageState();
}
class _WorkoutsPageState extends State<WorkoutsPage>{String? selectedDate;
  @override Widget build(BuildContext context){final items=selectedDate==null?widget.workouts:widget.workouts.where((w)=>w.dateKey==selectedDate).toList();return ListView(padding:const EdgeInsets.fromLTRB(18,20,18,28),children:[const Text('THE WORK',style:TextStyle(color:lime,fontSize:10,letterSpacing:1.4)),const SizedBox(height:8),const Text('Workout log.',style:TextStyle(fontSize:30,fontWeight:FontWeight.w800)),const SizedBox(height:4),const Text('Every session counts. Log today or fill a missed date.',style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:18),Row(children:[Expanded(child:Text('${widget.workouts.length} TOTAL SESSIONS',style:const TextStyle(color:muted,fontSize:10,letterSpacing:1))),IconButton(onPressed:()async{final picked=await showDatePicker(context:context,initialDate:DateTime.tryParse(selectedDate??'')??DateTime.now(),firstDate:DateTime(2000),lastDate:DateTime(2100));if(picked!=null && mounted)setState(()=>selectedDate=dateKey(picked));},icon:const Icon(Icons.calendar_month,color:lime)),if(selectedDate!=null)IconButton(onPressed:()=>setState(()=>selectedDate=null),icon:const Icon(Icons.filter_alt_off,color:muted)),FilledButton.icon(onPressed:widget.onAdd,icon:const Icon(Icons.add,size:17),label:const Text('Add'))]),const SizedBox(height:8),if(items.isEmpty)EmptyPanel(text:selectedDate==null?'No workouts logged yet.':'No workout on ${prettyDate(selectedDate!)}.',action:'ADD WORKOUT',onPressed:widget.onAdd)else ...items.map((item)=>WorkoutTile(item:item,onEdit:()=>widget.onEdit(item),onDelete:()=>widget.onDelete(item),onCopy:()=>widget.onCopy(item))) ]);}
}

class WeightsPage extends StatelessWidget {
  const WeightsPage({super.key,required this.weights,required this.onAdd,required this.onEdit,required this.onDelete});
  final List<WeightEntry> weights; final VoidCallback onAdd; final ValueChanged<WeightEntry> onEdit,onDelete;
  @override Widget build(BuildContext context){final latest=weights.isEmpty?null:weights.first;final delta=weights.length<2?null:weights[0].weightKg-weights[1].weightKg;return ListView(padding:const EdgeInsets.fromLTRB(18,20,18,28),children:[const Text('BODY METRICS',style:TextStyle(color:lime,fontSize:10,letterSpacing:1.4)),const SizedBox(height:8),const Text('Weight tracker.',style:TextStyle(fontSize:30,fontWeight:FontWeight.w800)),const SizedBox(height:4),const Text('Track the trend, not just the number.',style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:18),Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(color:panel,border:Border.all(color:line),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('LATEST RECORDED',style:TextStyle(color:muted,fontSize:10,letterSpacing:1.2)),const SizedBox(height:8),Text(latest==null?'—':'${latest.weightKg.toStringAsFixed(1)} kg',style:const TextStyle(fontSize:37,fontWeight:FontWeight.w800)),Text(latest==null?'No entries yet':prettyDate(latest.dateKey),style:const TextStyle(color:muted,fontSize:11)),if(delta!=null)Text('Change: ${delta>0?'+':''}${delta.toStringAsFixed(1)} kg',style:const TextStyle(color:lime,fontSize:12))])),const SizedBox(height:18),Row(children:[const Expanded(child:Text('WEIGHT HISTORY',style:TextStyle(color:muted,fontSize:10,letterSpacing:1.2))),Text('${weights.length} ENTRIES',style:const TextStyle(color:muted,fontSize:10)),const SizedBox(width:8),FilledButton.icon(onPressed:onAdd,icon:const Icon(Icons.add,size:16),label:const Text('Add'))]),const SizedBox(height:8),if(weights.isEmpty)EmptyPanel(text:'Log your first weight to begin tracking.',action:'ADD WEIGHT',onPressed:onAdd)else ...weights.map((item)=>Card(child:ListTile(leading:const Icon(Icons.monitor_weight_outlined,color:lime),title:Text('${item.weightKg.toStringAsFixed(1)} kg',style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${prettyDate(item.dateKey)}${item.note.isEmpty?'':' · ${item.note}'}',style:const TextStyle(color:muted,fontSize:11)),trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')onEdit(item);if(v=='delete')onDelete(item);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))])))) ]);}
}

class KpiCard extends StatelessWidget {
  const KpiCard({super.key,required this.label,required this.value,required this.hint,required this.icon});
  final String label,value,hint;final IconData icon;
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(15),border:Border.all(color:line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Row(children:[Expanded(child:Text(label,style:const TextStyle(color:muted,fontSize:9,letterSpacing:1))),Icon(icon,color:lime,size:18)]),Text(value,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800)),Text(hint,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:muted,fontSize:10))]));
}

class WorkoutTile extends StatelessWidget {
  const WorkoutTile({super.key,required this.item,required this.onEdit,required this.onDelete,required this.onCopy});
  final WorkoutEntry item;final VoidCallback onEdit,onDelete,onCopy;
  @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.symmetric(vertical:4),child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:4),leading:Container(width:42,height:48,decoration:BoxDecoration(color:panel2,borderRadius:BorderRadius.circular(10)),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(item.dateKey.substring(8),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17)),Text(DateFormat('MMM').format(DateTime.parse(item.dateKey)).toUpperCase(),style:const TextStyle(color:lime,fontSize:9))])),title:Text(item.title,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),subtitle:Text('${item.durationMinutes} min · ${item.exercises.isEmpty?'No exercise details':item.exercises.split('\n').take(2).join(' · ')}',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:muted,fontSize:10)),trailing:PopupMenuButton<String>(onSelected:(v){if(v=='copy')onCopy();if(v=='edit')onEdit();if(v=='delete')onDelete();},itemBuilder:(_)=>const [PopupMenuItem(value:'copy',child:Text('Copy summary')),PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]))));
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({super.key,required this.text,required this.action,required this.onPressed});
  final String text,action;final VoidCallback onPressed;
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(15),border:Border.all(color:line)),child:Column(children:[const Icon(Icons.fitness_center,color:lime,size:26),const SizedBox(height:10),Text(text,textAlign:TextAlign.center,style:const TextStyle(color:muted,fontSize:12)),const SizedBox(height:12),OutlinedButton(onPressed:onPressed,child:Text(action))]));
}
