import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'download.dart';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import 'platform.dart';
const base = String.fromEnvironment('API_BASE', defaultValue: 'http://localhost:8080');
const orange = Color(0xfff46b32);
const gold = Color(0xffffc35a);
const violet = Color(0xffad91ff);
const green = Color(0xff39c99a);
ThemeData arenaTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: orange, brightness: brightness);
  return ThemeData(
    useMaterial3: true, colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xff111216) : const Color(0xfff6f3ef),
    appBarTheme: AppBarTheme(backgroundColor: dark ? const Color(0xff18191f) : Colors.white, elevation: 0),
    cardTheme: CardThemeData(color: dark ? const Color(0xff1d2028) : Colors.white,
      elevation: 0, margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: scheme.outlineVariant))),
    inputDecorationTheme: InputDecorationTheme(filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    navigationBarTheme: NavigationBarThemeData(height: 70,
      backgroundColor: dark ? const Color(0xff18191f) : Colors.white),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15))),
  );
}
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
Future<void> main() async {WidgetsFlutterBinding.ensureInitialized();final prefs=await SharedPreferences.getInstance();themeMode.value=prefs.getBool('light')==true?ThemeMode.light:ThemeMode.dark;runApp(ValueListenableBuilder<ThemeMode>(valueListenable:themeMode,builder:(context,mode,_)=>MaterialApp(debugShowCheckedModeBanner:false,title:'Infernos MVP Arena',themeMode:mode,theme:arenaTheme(Brightness.light),darkTheme:arenaTheme(Brightness.dark),home:const Arena())));}
class Arena extends StatefulWidget { const Arena({super.key}); @override State<Arena> createState()=>_ArenaState(); }
class _ArenaState extends State<Arena>{
 String? token; int tab=0; bool busy=false; String? error; List<dynamic> ranks=[],matches=[]; String sort='mvp'; bool stale=false; String? lastSync; List<dynamic> deleted=[],activity=[]; String? compareA,compareB; String search=''; bool? compactCards; final searchController=TextEditingController();
 Map<String,String> get headers=>{'Content-Type':'application/json',if(token!=null)'Authorization':'Bearer $token'};
 Future<dynamic> read(http.Response r) async {if(r.statusCode>=400){if(r.statusCode==401&&token!=null&&mounted)setState(()=>token=null);String msg='HTTP ${r.statusCode}';try{msg=jsonDecode(r.body)['message']??msg;}catch(_){}throw Exception(msg);}return r.body.isEmpty?null:jsonDecode(utf8.decode(r.bodyBytes));}
 Future<dynamic> get(String path) async=>read(await http.get(Uri.parse('$base/api/$path'),headers:path.startsWith('admin/')&&token!=null?{'Authorization':'Bearer $token'}:null).timeout(const Duration(seconds:120)));
 Future<dynamic> send(String method,String path,[Object? body]) async {final req=http.Request(method,Uri.parse('$base/api/$path'))..headers.addAll(headers);if(body!=null)req.body=jsonEncode(body);return read(await http.Response.fromStream(await req.send().timeout(const Duration(seconds:90))));}
 Future<void> run(Future<void> Function() f) async {if(busy)return;setState((){busy=true;error=null;});try{await f();}catch(e){if(mounted){setState(()=>error=e.toString());toast(e.toString());}}finally{if(mounted)setState(()=>busy=false);}}
 Future<void> refresh() async {try{final result=await get('snapshot');final a=result['ranks'] as List,b=result['matches'] as List;final now=DateTime.now().toIso8601String();if(mounted)setState((){ranks=a;matches=b;stale=false;lastSync=now;});try{final prefs=await SharedPreferences.getInstance();await prefs.setString('public_snapshot_v2',jsonEncode({'ranks':a,'matches':b,'at':now}));}catch(_){} }catch(e){if(mounted)setState(()=>stale=true);rethrow;}}
 Future<void> start() async {try{final p=await SharedPreferences.getInstance();final raw=p.getString('public_snapshot_v2');if(raw!=null&&mounted){final x=jsonDecode(raw);setState((){ranks=x['ranks'];matches=x['matches'];lastSync=x['at'];stale=true;});}}catch(_){}if(mounted)await run(refresh);}
 Future<void> loadAdmin() async {final result=await Future.wait([get('admin/deleted'),get('admin/activity')]);if(mounted)setState((){deleted=result[0];activity=result[1];});}
 List<Map> history(String name){final out=<Map>[];for(final g in matches){for(final p in g['scores']){if(norm(p['name'])==norm(name))out.add({...Map.from(p),'date':g['date'],'id':g['id'],'opponent':g['opponent']});}}out.sort((a,b)=>('${a['date']} ${a['id']}').compareTo('${b['date']} ${b['id']}'));return out;}
 String norm(String s)=>s.trim().replaceAll(RegExp(r'\s+'),' ').toLowerCase();
 double mean(List<Map> h)=>h.isEmpty?0:h.fold<double>(0,(a,p)=>a+(p['mvp'] as num).toDouble())/h.length;
 double? consistency(List<Map> h){if(h.length<3)return null;final avg=mean(h);final sd=math.sqrt(h.fold<double>(0,(a,p)=>a+math.pow((p['mvp'] as num)-avg,2).toDouble())/h.length);if(avg<=0)return null;return 100/(1+sd/avg);}
 String movement(Map p){if(matches.length<2)return '—';final ordered=[...matches]..sort((a,b)=>('${a['date']} ${a['id']}').compareTo('${b['date']} ${b['id']}'));final totals=<String,int>{};for(final g in ordered.take(ordered.length-1)){for(final s in g['scores']){final k=norm(s['name']);totals[k]=(totals[k]??0)+((s['mvp'] as num)*10000).round();}}final prev=totals[norm(p['name'])];if(prev==null)return 'NEW';final oldRank=1+totals.values.where((v)=>v>prev).length;final diff=oldRank-(p['rank'] as num).toInt();return diff>0?'↑$diff':diff<0?'↓${-diff}':'—';}

 Widget logo({double size=48}) => ClipRRect(
   borderRadius: BorderRadius.circular(size*.2),
   child: Image.asset('assets/team_logo.png',width:size,height:size,fit:BoxFit.cover,
     errorBuilder:(context,error,stack)=>Icon(Icons.local_fire_department,size:size,color:orange)),
 );
 Widget panel(Widget child,{EdgeInsets padding=const EdgeInsets.all(16)}) => Card(child:Padding(padding:padding,child:child));
 Widget section(String title,String description,{IconData? icon})=> Padding(
   padding:const EdgeInsets.only(top:12,bottom:8),
   child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
     if(icon!=null)...[Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(width:10)],
     Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(title,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),
       if(description.isNotEmpty)Text(description,style:Theme.of(context).textTheme.bodySmall),
     ])),
   ]),
 );
 IconData metricIcon(String key)=>switch(key){
   'batting'=>Icons.sports_cricket,'bowling'=>Icons.sports_baseball,'fielding'=>Icons.back_hand,
   'matchesPlayed'=>Icons.calendar_today,'avg'=>Icons.trending_up,'consistency'=>Icons.equalizer,_=>Icons.emoji_events,
 };
 Color metricColor(String key)=>switch(key){'batting'=>orange,'bowling'=>violet,'fielding'=>green,_=>gold};
 String metricLabel(String key)=>switch(key){'batting'=>'Batting','bowling'=>'Bowling','fielding'=>'Fielding',
   'matchesPlayed'=>'Matches','avg'=>'Average MVP','consistency'=>'Consistency','mvp'=>'MVP points',_=>key};
 Widget metricChip(String key,dynamic value)=>Chip(avatar:Icon(metricIcon(key),size:17,color:Theme.of(context).colorScheme.onSurface),
   label:Text('${metricLabel(key)}  ${fmt(value)}'),visualDensity:VisualDensity.compact);
 Widget avatar(String name,{double radius=23})=>CircleAvatar(radius:radius,
   backgroundColor:Theme.of(context).colorScheme.primaryContainer,
   foregroundColor:Theme.of(context).colorScheme.onPrimaryContainer,
   child:Text(name.trim().isEmpty?'?':name.trim().split(RegExp(r'\s+')).take(2).map((x)=>x.substring(0,1).toUpperCase()).join(),
     style:const TextStyle(fontWeight:FontWeight.w800)));
 Widget leaderCards()=>LayoutBuilder(builder:(context,limits){
   final width=limits.maxWidth>=560?(limits.maxWidth-20)/3:limits.maxWidth;
   return Wrap(spacing:10,runSpacing:2,children:[
     for(final k in ['batting','bowling','fielding']) if(ranks.isNotEmpty)
       Builder(builder:(context){
         final ordered=[...ranks]..sort((a,b)=>(b[k] as num).compareTo(a[k] as num));
         final top=ordered.first[k]; final leaders=ordered.where((p)=>p[k]==top).map((p)=>p['name']).join(', ');
         return SizedBox(width:width,child:panel(Row(children:[
           Container(width:46,height:46,decoration:BoxDecoration(color:metricColor(k).withValues(alpha:.16),borderRadius:BorderRadius.circular(14)),child:Icon(metricIcon(k),color:Theme.of(context).colorScheme.onSurface)),
           const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
             Text('${metricLabel(k)} leader',style:Theme.of(context).textTheme.labelMedium),
             Text(leaders,style:const TextStyle(fontWeight:FontWeight.w800),maxLines:2,overflow:TextOverflow.ellipsis),
             Text('${fmt(top)} pts',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w900)),
           ])),
         ])));
       }),
   ]);
 });
 Future<void> explainConsistency() async {
   await showDialog<void>(context:context,builder:(c)=>AlertDialog(
     icon:const Icon(Icons.equalizer),title:const Text('What is consistency?'),
     content:const SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text('Consistency measures how stable a player’s MVP scores are across matches, not how many points they have earned.'),
       SizedBox(height:14),Text('Our formula (0–100)',style:TextStyle(fontWeight:FontWeight.bold)),
       SizedBox(height:8),Text('Average = sum of MVP points ÷ matches played'),
       Text('SD = √(sum of (each MVP − average)² ÷ matches played)'),
       Text('Consistency = 100 ÷ (1 + SD ÷ average)'),
       SizedBox(height:14),Text('Example: 50, 50, 50 → 100.0; 20, 50, 80 → 67.1. Both players average 50, but the first is more stable.'),
       SizedBox(height:12),Text('At least 3 matches and a positive average are required. N/A means there is not enough eligible data. This is an Infernos metric, not an official CricHeroes rating.'),
     ])),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Got it'))],
   ));
 }

 Widget comparison(){
   if(ranks.length<2)return panel(const Text('Add at least two players to compare.'));
   final names=ranks.map<String>((p)=>p['name'] as String).toList();
   final a=names.contains(compareA)?compareA!:names.first;
   final available=names.where((n)=>n!=a).toList();
   final b=available.contains(compareB)?compareB!:available.first;
   final x=ranks.firstWhere((p)=>p['name']==a) as Map;
   final y=ranks.firstWhere((p)=>p['name']==b) as Map;
   final h1=history(a),h2=history(b);
   Widget picker(String label,String value,List<String> options,ValueChanged<String?> change)=>DropdownButtonFormField<String>(
     key:ValueKey('$label-$value'),value:value,isExpanded:true,decoration:InputDecoration(labelText:label),
     items:options.map((n)=>DropdownMenuItem(value:n,child:Text(n,overflow:TextOverflow.ellipsis))).toList(),onChanged:change,
   );
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     section('Player face-off','Compare season totals, averages and consistency.',icon:Icons.compare_arrows),
     panel(Column(children:[
       Row(children:[Expanded(child:picker('Player A',a,names,(v)=>setState(()=>compareA=v))),
         IconButton(tooltip:'Swap players',onPressed:()=>setState((){compareA=b;compareB=a;}),icon:const Icon(Icons.swap_horiz)),
         Expanded(child:picker('Player B',b,available,(v)=>setState(()=>compareB=v)))]),
       const SizedBox(height:22),Row(children:[
         Expanded(child:Column(children:[avatar(a,radius:30),const SizedBox(height:8),Text(a,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),Text('Rank #${x['rank']}')])),
         const Text('VS',style:TextStyle(fontWeight:FontWeight.w900,fontSize:18)),
         Expanded(child:Column(children:[avatar(b,radius:30),const SizedBox(height:8),Text(b,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),Text('Rank #${y['rank']}')])),
       ]),
       const Divider(height:30),
       for(final k in ['mvp','matchesPlayed','batting','bowling','fielding']) comparisonMetric(k,x[k] as num,y[k] as num),
       comparisonMetric('avg',mean(h1),mean(h2)),
       comparisonMetric('consistency',consistency(h1),consistency(h2)),
       TextButton.icon(onPressed:explainConsistency,icon:const Icon(Icons.info_outline),label:const Text('How consistency works')),
     ])),
     section('Recent form','Last five appearances, oldest to newest.'),
     panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(a,style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),
       Wrap(spacing:6,children:[for(final p in h1.reversed.take(5).toList().reversed)Chip(label:Text(fmt(p['mvp'])))]),
       const Divider(),Text(b,style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),
       Wrap(spacing:6,children:[for(final p in h2.reversed.take(5).toList().reversed)Chip(label:Text(fmt(p['mvp'])))]),
     ])),
   ]);
 }
 Widget comparisonMetric(String key,num? a,num? b){
   final max=math.max(a?.abs().toDouble()??0.0,b?.abs().toDouble()??0.0);
   // Negative scores are printed with signs; bars are absolute magnitudes, explicitly labelled.
   final signed=(a??0)<0||(b??0)<0;
   final left=a!=null&&b!=null&&a>b, right=a!=null&&b!=null&&b>a;
   final scheme=Theme.of(context).colorScheme;
   final label=metricLabel(key);
   return Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Column(children:[
     Row(children:[Expanded(child:Text(a==null?'N/A':fmt(a),style:TextStyle(fontWeight:left?FontWeight.w900:FontWeight.w500,color:left?scheme.primary:null))),
       Icon(metricIcon(key),size:15),const SizedBox(width:5),Flexible(flex:2,child:Text(label+(signed?' (abs. bars)':''),textAlign:TextAlign.center,style:Theme.of(context).textTheme.labelMedium)),
       Expanded(child:Text(b==null?'N/A':fmt(b),textAlign:TextAlign.end,style:TextStyle(fontWeight:right?FontWeight.w900:FontWeight.w500,color:right?scheme.primary:null)))]),
     const SizedBox(height:7),
     Row(children:[Expanded(child:RotatedBox(quarterTurns:2,child:LinearProgressIndicator(value:max==0?0:(a?.abs().toDouble()??0)/max,minHeight:7,borderRadius:BorderRadius.circular(8),color:orange))),
       const SizedBox(width:10),Expanded(child:LinearProgressIndicator(value:max==0?0:(b?.abs().toDouble()??0)/max,minHeight:7,borderRadius:BorderRadius.circular(8),color:violet))]),
   ]));
 }

 @override void initState(){super.initState();start();}
 @override void dispose(){searchController.dispose();super.dispose();}
 String fmt(dynamic x)=>x is num?x.toStringAsFixed(x%1==0?0:2):'$x';
 void toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<bool> confirm(String text) async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Confirm'),content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm'))]))??false;
 Future<void> login() async {final u=TextEditingController(text:'admin'),p=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Admin sign in'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:u,decoration:const InputDecoration(labelText:'Username')),TextField(controller:p,obscureText:true,decoration:const InputDecoration(labelText:'Password'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Sign in'))]));final user=u.text,pass=p.text;u.dispose();p.dispose();if(ok==true)await run(()async{final result=await send('POST','auth/login',{'username':user,'password':pass});if(mounted)setState(()=>token=result['token']);toast('Signed in');await loadAdmin();});}

 String newMatchId(){
   // Random 128-bit value; no shared counter, so simultaneous devices cannot reuse a sequence.
   final rng=math.Random.secure();
   final hex=List.generate(16,(_)=>rng.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
   return 'INF-2027-${DateTime.now().millisecondsSinceEpoch}-$hex';
 }
 Future<void> upload([Map? old]) async {
   final mid=(old?['id'] as String?) ?? newMatchId();
   final current=DateTime.now();
   DateTime date=DateTime.tryParse('${old?['date']??''}')??(current.year==2027?current:DateTime(2027,1,1));
   final opp=TextEditingController(text:old?['opponent']?.toString()??'');
   final form=GlobalKey<FormState>();
   final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,update)=>AlertDialog(
     icon:Icon(old==null?Icons.upload_file:Icons.edit_calendar),
     title:Text(old==null?'New match':'Replace match'),
     content:SizedBox(width:480,child:SingleChildScrollView(child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
       const Text('1 / 3  •  Match details',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:12),
       Text(old==null?'Match ID generated automatically.':'Existing match ID will be retained.'),
       SelectableText(mid,style:Theme.of(c).textTheme.bodySmall),const SizedBox(height:12),
       OutlinedButton.icon(onPressed:()async{final picked=await showDatePicker(context:c,initialDate:date,firstDate:DateTime(2027,1,1),lastDate:DateTime(2027,12,31));if(picked!=null&&c.mounted)update(()=>date=picked);},
         icon:const Icon(Icons.calendar_today),label:Text(date.toIso8601String().substring(0,10))),
       const SizedBox(height:12),TextFormField(controller:opp,maxLength:150,decoration:const InputDecoration(labelText:'Opponent',prefixIcon:Icon(Icons.groups)),validator:(v)=>v==null||v.trim().isEmpty?'Enter opponent name':null),
       const Text('2 / 3  •  Choose your .xlsx file next.'),
     ])))),
     actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
       FilledButton.icon(onPressed:(){if(form.currentState?.validate()==true)Navigator.pop(c,true);},icon:const Icon(Icons.attach_file),label:const Text('Choose Excel'))],
   )));
   final opponent=opp.text.trim();opp.dispose();if(ok!=true||!mounted)return;
   final d=date.toIso8601String().substring(0,10);
   if(old==null&&matches.any((g)=>g['date']==d&&norm('${g['opponent']}')==norm(opponent))){
     if(!await confirm('A match against $opponent already exists on $d. Is this a different match?'))return;
   }
   await run(()async{
     final selected=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['xlsx'],withData:true);if(selected==null)return;
     final f=selected.files.single;if(f.bytes==null)throw Exception('File could not be read. Choose it again.');
     final req=http.MultipartRequest('POST',Uri.parse('$base/api/admin/preview'));
     req.headers['Authorization']='Bearer $token';req.fields.addAll({'id':mid,'date':d,'opponent':opponent});
     req.files.add(http.MultipartFile.fromBytes('file',f.bytes!,filename:f.name));
     final game=await read(await http.Response.fromStream(await req.send().timeout(const Duration(seconds:120))));
     if(!mounted)return;
     final approved=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
       icon:const Icon(Icons.fact_check),title:const Text('Review & publish'),
       content:SizedBox(width:540,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
         const Text('3 / 3  •  Verify player scores'),const SizedBox(height:12),
         Text('vs ${game['opponent']}',style:Theme.of(c).textTheme.titleLarge),
         Text('${game['date']}  •  ${(game['scores'] as List).length} players'),
         Text(f.name),scoreTable(game['scores']),
         const Text('Publishing will immediately update the season leaderboard.'),
       ]))),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
       FilledButton.icon(onPressed:()=>Navigator.pop(c,true),icon:const Icon(Icons.check),label:const Text('Publish match'))],
     ));
     if(approved!=true)return;
     await send(old==null?'POST':'PUT',old==null?'admin/matches':'admin/matches/${old['id']}',game);
     await refresh();await loadAdmin();toast('Match saved. Rankings updated.');
   });
 }

 Widget scoreTable(List rows)=>SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
   columnSpacing:16,columns:[const DataColumn(label:Text('Name')),for(final k in ['mvp','batting','bowling','fielding'])DataColumn(numeric:true,label:Row(children:[Icon(metricIcon(k),size:16),const SizedBox(width:5),Text(metricLabel(k))]))],
   rows:rows.map((p)=>DataRow(cells:['name','mvp','batting','bowling','fielding'].map((k)=>DataCell(Text(fmt(p[k])))).toList())).toList(),
 ));
 Future<void> file(String path,String name) async {await run(()async{final r=await http.get(Uri.parse('$base/api/$path'),headers:headers).timeout(const Duration(seconds:90));if(r.statusCode>=400){await read(r);return;}if(kIsWeb){downloadBytes(r.bodyBytes,name);}else{await Share.shareXFiles([XFile.fromData(r.bodyBytes,mimeType:name.endsWith('json')?'application/json':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',name:name)],fileNameOverrides:[name],sharePositionOrigin:const Rect.fromLTWH(10,10,100,100));}});}
 Future<void> restore() async {if(!await confirm('Restore replaces ALL current match records. Download a backup first. Continue?'))return;await run(()async{final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);if(f==null)return;final data=jsonDecode(utf8.decode(f.files.single.bytes!));if(!await confirm('Replace existing records with ${data['matches'].length} backup matches?'))return;await send('POST','admin/restore',data);await refresh();await loadAdmin();toast('Backup restored');});}
 Future<void> player(Map p) async {final h=history(p['name']);if(h.isEmpty)return;final recent=h.reversed.take(5).toList();final c=consistency(h);await showDialog(context:context,builder:(context)=>AlertDialog(title:Text(p['name']),content:SizedBox(width:500,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Rank #${p['rank']} • ${p['matchesPlayed']} matches'),Text('Total MVP: ${fmt(p['mvp'])}  |  Average: ${fmt(mean(h))}'),Text('Best match: ${fmt(h.map<num>((x)=>x['mvp']).reduce(math.max))}'),Wrap(spacing:6,children:[for(final k in ['batting','bowling','fielding'])metricChip(k,p[k])]),Text('Recent form: ${recent.map((x)=>fmt(x['mvp'])).join(' · ')}'),Text('Consistency: ${c==null?'N/A (3 matches and positive average required)':fmt(c)}'),TextButton.icon(onPressed:explainConsistency,icon:const Icon(Icons.info_outline),label:const Text('What is consistency?')),const SizedBox(height:16),const Text('MVP progression (per match)'),SizedBox(height:180,width:double.infinity,child:CustomPaint(painter:Trend(h.map<double>((x)=>(x['mvp'] as num).toDouble()).toList(),Theme.of(context).colorScheme.onSurface))),const Text('Oldest → newest'),const SizedBox(height:16),for(final x in h.reversed)ListTile(contentPadding:EdgeInsets.zero,title:Text('${x['date']} vs ${x['opponent']}'),subtitle:Text('Bat ${fmt(x['batting'])} • Bowl ${fmt(x['bowling'])} • Field ${fmt(x['fielding'])}'),trailing:Text(fmt(x['mvp']))) ]))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Close'))]));}

 Widget leaderboard(){
   final ordered=ranks.where((p)=>norm('${p['name']}').contains(norm(search))).toList()
     ..sort((a,b){final c=(b[sort] as num).compareTo(a[sort] as num);return c!=0?c:(a['rank'] as num).compareTo(b['rank'] as num);});
   final top=ranks.isEmpty?null:ranks.first as Map;
   final scheme=Theme.of(context).colorScheme;
   final cards=compactCards??(MediaQuery.sizeOf(context).width<650);
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),
       gradient:const LinearGradient(colors:[Color(0xff441d14),Color(0xff1a171c)],begin:Alignment.topLeft,end:Alignment.bottomRight)),
       child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
         Row(children:[logo(size:60),const SizedBox(width:13),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
           Text('SEASON 2027',style:TextStyle(color:gold,fontSize:11,letterSpacing:2,fontWeight:FontWeight.bold)),
           Text('Play with fire.',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.w900)),
           Text('INFERNOS MVP ARENA',style:TextStyle(color:Colors.white70,fontSize:10,letterSpacing:1.2)),
         ]))]),const SizedBox(height:18),
         Row(children:[const Icon(Icons.calendar_today,size:16,color:Colors.white70),const SizedBox(width:5),Text('${matches.length} matches',style:const TextStyle(color:Colors.white)),
           const SizedBox(width:18),const Icon(Icons.groups,size:18,color:Colors.white70),const SizedBox(width:5),Text('${ranks.length} players',style:const TextStyle(color:Colors.white))]),
         if(top!=null)...[const Divider(color:Colors.white24,height:26),InkWell(onTap:()=>player(top),child:Row(children:[
           const Icon(Icons.emoji_events,color:gold,size:42),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
             const Text('CURRENT MVP',style:TextStyle(color:Colors.white70,fontSize:11,letterSpacing:1)),
             Text(ranks.where((p)=>p['rank']==1).map((p)=>p['name']).join(', '),style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w800)),
           ])),Column(crossAxisAlignment:CrossAxisAlignment.end,children:[Text(fmt(top['mvp']),style:const TextStyle(color:gold,fontSize:32,fontWeight:FontWeight.w900)),const Text('MVP POINTS',style:TextStyle(color:Colors.white70,fontSize:10))]),
         ]))],
       ])),
     section('Category leaders','Season performance by discipline.'),leaderCards(),
     section('Leaderboard','Tap a player for their performance profile.',icon:Icons.leaderboard),
     TextField(controller:searchController,onChanged:(v)=>setState(()=>search=v),decoration:InputDecoration(hintText:'Find a player',prefixIcon:const Icon(Icons.search),suffixIcon:search.isEmpty?null:IconButton(tooltip:'Clear search',onPressed:(){searchController.clear();setState(()=>search='');},icon:const Icon(Icons.close)))),
     const SizedBox(height:8),Wrap(spacing:8,runSpacing:6,alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,children:[
       for(final k in ['mvp','batting','bowling','fielding'])ChoiceChip(label:Text(k=='mvp'?'MVP':metricLabel(k)),selected:sort==k,onSelected:(_)=>setState(()=>sort=k)),
       IconButton(tooltip:'Export Excel',onPressed:busy?null:()=>file('leaderboard/export','Infernos_MVP_2027.xlsx'),icon:const Icon(Icons.download)),
       IconButton(tooltip:cards?'Show table':'Show player cards',onPressed:()=>setState(()=>compactCards=!cards),icon:Icon(cards?Icons.table_rows:Icons.view_agenda)),
       IconButton(tooltip:'What is consistency?',onPressed:explainConsistency,icon:const Icon(Icons.info_outline)),
     ]),
     if(ordered.isEmpty)panel(Text(ranks.isEmpty?'No matches yet. The admin can upload the first match.':'No players match your search.')),
     if(cards) ...[
       for(final p in ordered) playerCard(p),
     ] else if(ordered.isNotEmpty) panel(SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
       columnSpacing:15,headingRowColor:WidgetStatePropertyAll(scheme.surfaceContainerHighest),
       columns:[for(final h in ['Rank','Move','Name','MP','MVP','Avg','Consistency','Bat','Bowl','Field'])DataColumn(label:Row(children:[
         if(h=='Bat'||h=='Bowl'||h=='Field')... [Icon(metricIcon(h=='Bat'?'batting':h=='Bowl'?'bowling':'fielding'),size:16),const SizedBox(width:4)],Text(h),
       ]))],
       rows:ordered.map((p)=>DataRow(cells:[
         DataCell(Text('${p['rank']}')),DataCell(Text(movement(p),style:TextStyle(color:movement(p).startsWith('↑')?Colors.green:movement(p).startsWith('↓')?Colors.red:null))),
         DataCell(Text(p['name'],style:TextStyle(color:scheme.primary,fontWeight:FontWeight.bold)),onTap:()=>player(p)),
         DataCell(Text(fmt(p['matchesPlayed']))),DataCell(Text(fmt(p['mvp']),style:const TextStyle(fontWeight:FontWeight.w900))),
         DataCell(Text(fmt(mean(history(p['name']))))),DataCell(Text(consistency(history(p['name']))==null?'N/A':fmt(consistency(history(p['name'])))),onTap:explainConsistency),
         for(final k in ['batting','bowling','fielding'])DataCell(Text(fmt(p[k]))),
       ])).toList(),
     )),padding:EdgeInsets.zero),
     const SizedBox(height:8),const Text('Rank = overall MVP rank. Category filters reorder the list without changing the overall rank.',style:TextStyle(fontSize:12)),
   ]);
 }
 Widget playerCard(Map p){
   final move=movement(p), h=history(p['name']), c=consistency(history(p['name']));
   final scheme=Theme.of(context).colorScheme;
   return panel(InkWell(onTap:()=>player(p),child:Column(children:[
     Row(children:[SizedBox(width:33,child:Column(children:[Text('#${p['rank']}',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:17)),Text(move,style:TextStyle(fontSize:11,color:move.startsWith('↑')?Colors.green:move.startsWith('↓')?Colors.red:null))])),
       const SizedBox(width:8),avatar(p['name']),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
         Text(p['name'],style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),Text('${p['matchesPlayed']} played • Avg ${fmt(mean(h))}',style:Theme.of(context).textTheme.bodySmall),
       ])),Column(crossAxisAlignment:CrossAxisAlignment.end,children:[Text(fmt(p['mvp']),style:TextStyle(color:scheme.primary,fontWeight:FontWeight.w900,fontSize:23)),const Text('MVP',style:TextStyle(fontSize:10))]),const Icon(Icons.chevron_right,size:17)]),
     const Divider(),Wrap(spacing:6,runSpacing:0,children:[for(final k in ['batting','bowling','fielding'])metricChip(k,p[k]),metricChip('consistency',c==null?'N/A':fmt(c))]),
   ])));
 }
 Widget games()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('Match history',style:TextStyle(fontSize:28,fontWeight:FontWeight.bold)),if(matches.isEmpty)const Text('No matches yet.'),for(final g in matches)Card(child:ExpansionTile(title:Text('vs ${g['opponent']}'),subtitle:Text('${g['date']}  •  ${g['id']}'),children:[scoreTable(g['scores']),if(token!=null)Row(mainAxisAlignment:MainAxisAlignment.end,children:[TextButton(onPressed:busy?null:()=>upload(g),child:const Text('Replace Excel')),TextButton(onPressed:busy?null:()async{if(await confirm('Delete ${g['id']} and recalculate rankings?'))await run(()async{await send('DELETE','admin/matches/${g['id']}');await refresh();await loadAdmin();toast('Match deleted. Undo from Admin.');});},child:const Text('Delete'))])]))]);

 Widget adminAction(String title,String subtitle,IconData icon,VoidCallback? action)=>ListTile(
   leading:Icon(icon,color:Theme.of(context).colorScheme.primary),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),
   subtitle:Text(subtitle),trailing:const Icon(Icons.chevron_right),onTap:action,
 );
 Widget admin()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   section('Admin control room','Manage match results, backups and team updates.',icon:Icons.admin_panel_settings),
   if(token==null)panel(Column(children:[logo(size:82),const SizedBox(height:12),const Text('Authorized administrators only',style:TextStyle(fontWeight:FontWeight.bold)),
     const SizedBox(height:12),FilledButton.icon(onPressed:busy?null:login,icon:const Icon(Icons.lock_open),label:const Text('Admin sign in')),
   ])) else ...[
     panel(Row(children:[logo(size:52),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       const Text('Admin session active',style:TextStyle(fontWeight:FontWeight.w800)),Text('${matches.length} matches • ${ranks.length} players'),
     ])),IconButton(tooltip:'Sign out',onPressed:busy?null:()=>setState((){token=null;deleted=[];activity=[];}),icon:const Icon(Icons.logout))])),
     const SizedBox(height:8),FilledButton.icon(onPressed:busy?null:()=>upload(),icon:const Icon(Icons.add),label:const Text('Upload new match')),
     section('Match operations','Add or correct results without editing the database.'),
     panel(Column(children:[
       adminAction('Match history','Review, replace or delete existing matches',Icons.sports_cricket,()=>setState(()=>tab=1)),
       const Divider(height:1),adminAction('Download Excel template','Fixed five-column format',Icons.description,busy?null:()=>file('template','Match_MVP_Template.xlsx')),
     ]),padding:const EdgeInsets.symmetric(vertical:4)),
     section('Data protection','Keep a safe copy of active match data.'),
     panel(Column(children:[
       adminAction('Download full backup','Save active matches as JSON',Icons.cloud_download,busy?null:()=>file('admin/backup','Infernos_backup.json')),
       const Divider(height:1),adminAction('Restore backup','Replaces active match records; confirmation required',Icons.restore,busy?null:restore),
     ]),padding:const EdgeInsets.symmetric(vertical:4)),
     section('Recycle bin','${deleted.length} deleted matches available to undo.'),
     panel(Column(children:[if(deleted.isEmpty)const ListTile(leading:Icon(Icons.check_circle_outline),title:Text('Recycle bin is empty')),
       for(final d in deleted)ListTile(leading:const Icon(Icons.delete_outline),title:Text(d['id']),subtitle:Text('${d['deleted_at']}'),trailing:TextButton.icon(onPressed:busy?null:()async{
         if(await confirm('Restore ${d['id']}?'))await run(()async{await send('POST','admin/matches/${d['id']}/undo');await refresh();await loadAdmin();toast('Match restored');});
       },icon:const Icon(Icons.undo),label:const Text('Undo'))),
     ]),padding:const EdgeInsets.symmetric(vertical:4)),
     section('Notifications & audit','Monitor administration activity.'),
     panel(Column(children:[
       adminAction('Send test notification','Check opted-in device alerts',Icons.notifications_active,busy?null:()=>run(()async{await send('POST','admin/push/test');toast('Test notification queued');})),
       const Divider(height:1),adminAction('Refresh admin history','Reload recycle bin and audit records',Icons.refresh,busy?null:()=>run(loadAdmin)),
       const Divider(height:1),ExpansionTile(leading:const Icon(Icons.history),title:Text('Activity history (${activity.length})'),subtitle:const Text('Latest 200 operations'),children:[
         if(activity.isEmpty)const ListTile(title:Text('No recorded activity yet.')),
         for(final a in activity)ListTile(leading:const Icon(Icons.receipt_long),title:Text('${a['action']} ${a['match_id']??''}'),subtitle:Text('${a['actor']} • ${a['occurred_at']}')),
       ]),
     ]),padding:const EdgeInsets.symmetric(vertical:4)),
   ],
 ]);
 Future<void> settings() async {
   Future<String> status=appStatus(); bool changing=false; String? notice;
   await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(c)=>StatefulBuilder(builder:(c,update)=>SafeArea(child:Padding(
     padding:const EdgeInsets.fromLTRB(16,0,16,20),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
       Row(children:[logo(size:46),const SizedBox(width:10),const Expanded(child:Text('App preferences',style:TextStyle(fontSize:22,fontWeight:FontWeight.w800)))]),
       SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.brightness_6),title:const Text('Light theme'),value:themeMode.value==ThemeMode.light,onChanged:(v)async{
         themeMode.value=v?ThemeMode.light:ThemeMode.dark;update((){});final prefs=await SharedPreferences.getInstance();await prefs.setBool('light',v);
       }),
       if(kIsWeb)FutureBuilder<String>(future:status,builder:(c,snapshot){
         if(snapshot.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
         if(snapshot.hasError||snapshot.data==null)return const Text('Device settings unavailable. Reopen the app preferences.');
         final state=jsonDecode(snapshot.data!) as Map;
         final installed=state['installed']==true,canInstall=state['canInstall']==true,ios=state['ios']==true;
         final alerts=state['alerts'] as String? ?? 'unsupported';
         Future<void> change(Future<String> Function() action)async{
           update(()=>changing=true);
           try{final message=await action();if(c.mounted)update((){notice=message;status=appStatus();});}
           catch(e){if(c.mounted)update(()=>notice='$e');}
           finally{if(c.mounted)update(()=>changing=false);}
         }
         return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
           if(!installed&&canInstall)ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.install_mobile),title:const Text('Install Infernos'),subtitle:const Text('Add to your home screen'),trailing:const Icon(Icons.chevron_right),onTap:changing?null:()=>change(installApp)),
           if(!installed&&!canInstall&&ios)const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.ios_share),title:Text('Add to Home Screen'),subtitle:Text('In Safari: Share → Add to Home Screen.')),
           if(!installed&&!canInstall&&!ios)const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.info_outline),title:Text('App installation'),subtitle:Text('If available, install from your browser menu.')),
           if(installed)const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.check_circle_outline),title:Text('Installed app')),
           if(alerts=='on'||alerts=='off')SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.notifications_none),title:const Text('Match alerts'),subtitle:Text(alerts=='on'?'Enabled on this device':'Notify me when rankings change'),value:alerts=='on',onChanged:changing?null:(v)=>change(()=>notifications(base,v))),
           if(alerts=='blocked')const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.notifications_off),title:Text('Alerts blocked'),subtitle:Text('Allow notifications in your browser or device settings.')),
           if(alerts=='unsupported')const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.notifications_off),title:Text('Alerts unavailable'),subtitle:Text('Use a supported browser; on iPhone install the app first.')),
           if(changing)const LinearProgressIndicator(),
           if(notice!=null)Padding(padding:const EdgeInsets.all(8),child:Text(notice!)),
         ]);
       }),
       const Divider(),const Text('Infernos MVP Arena • 2.1',textAlign:TextAlign.center),
       TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Close')),
     ])),
   ))));
 }

 @override Widget build(BuildContext context)=>Scaffold(
   appBar:AppBar(title:Row(children:[logo(size:38),const SizedBox(width:9),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text('INFERNOS',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.1,fontSize:18)),Text('MVP ARENA',style:TextStyle(fontSize:10,letterSpacing:2)),
   ]))]),actions:[
     IconButton(tooltip:'Refresh rankings',onPressed:busy?null:()=>run(refresh),icon:const Icon(Icons.refresh)),
     IconButton(tooltip:'App preferences',onPressed:settings,icon:const Icon(Icons.settings_outlined)),
   ]),
   body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1050),child:RefreshIndicator(
     onRefresh:()=>run(refresh),child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(14,10,14,20),children:[
       if(busy)const LinearProgressIndicator(),
       if(stale)panel(Row(children:[const Icon(Icons.cloud_off),const SizedBox(width:10),Expanded(child:Text(lastSync==null?'Connecting to server…':'Showing saved data • Last sync $lastSync'))])),
       if(error!=null)panel(Row(children:[const Icon(Icons.error_outline),const SizedBox(width:10),Expanded(child:Text(error!)),IconButton(tooltip:'Dismiss',onPressed:()=>setState(()=>error=null),icon:const Icon(Icons.close))])),
       const SizedBox(height:6),[leaderboard,games,comparison,admin][tab](),
     ]),
   )))),
   bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const [
     NavigationDestination(icon:Icon(Icons.leaderboard),label:'Rankings'),NavigationDestination(icon:Icon(Icons.sports_cricket),label:'Matches'),
     NavigationDestination(icon:Icon(Icons.compare_arrows),label:'Compare'),NavigationDestination(icon:Icon(Icons.admin_panel_settings),label:'Admin'),
   ]),
 );
}

class Trend extends CustomPainter {
 final List<double> values; final Color ink; Trend(this.values,this.ink);
 @override void paint(Canvas canvas,Size size){if(values.isEmpty)return;final min=values.fold<double>(0,math.min),max=values.fold<double>(0,math.max);final span=math.max(1.0,max-min);final w=math.max(1.0,size.width-36),h=math.max(1.0,size.height-36);final paint=Paint()..color=orange..strokeWidth=2.5..style=PaintingStyle.stroke;final path=Path();for(var i=0;i<values.length;i++){final x=18+w*(values.length==1 ? 0.5 : i/(values.length-1));final y=18+h*(max-values[i])/span;if(i==0)path.moveTo(x,y);else path.lineTo(x,y);canvas.drawCircle(Offset(x,y),3,Paint()..color=orange);final label=TextPainter(text:TextSpan(text:values[i].toStringAsFixed(1),style:TextStyle(color:ink,fontSize:10)),textDirection:TextDirection.ltr)..layout();if(values.length<=12||i==values.length-1)label.paint(canvas,Offset(x-label.width/2,y-15));}canvas.drawPath(path,paint);}
 @override bool shouldRepaint(Trend old)=>true;
}
