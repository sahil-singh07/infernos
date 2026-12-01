import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'download.dart';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import 'platform.dart';
const base = String.fromEnvironment('API_BASE', defaultValue: 'http://localhost:8080');
const orange = Color(0xffff7138);
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
ThemeData arenaTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: orange, brightness: brightness,
  ).copyWith(
    primary: dark ? const Color(0xffff8a50) : const Color(0xffb5400b),
    onPrimary: dark ? const Color(0xff241008) : Colors.white,
    surface: dark ? const Color(0xff151b25) : Colors.white,
    onSurface: dark ? const Color(0xfff1f4fa) : const Color(0xff182333),
    onSurfaceVariant: dark ? const Color(0xffa7b3c4) : const Color(0xff536378),
    outlineVariant: dark ? const Color(0xff303b4a) : const Color(0xffdce3eb),
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xff0b1018) : const Color(0xfff3f6fa),
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, foregroundColor: scheme.onSurface, elevation: 0, surfaceTintColor: Colors.transparent),
    cardTheme: CardThemeData(color: scheme.surface, surfaceTintColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: scheme.outlineVariant))),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 20, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: scheme.surface, border: border, enabledBorder: border, focusedBorder: border.copyWith(borderSide: BorderSide(color: scheme.primary, width: 2)), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)), side: BorderSide(color: scheme.outlineVariant))),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent, indicatorColor: scheme.primary.withValues(alpha: .16), height: 68, elevation: 0),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    dataTableTheme: DataTableThemeData(headingRowColor: WidgetStatePropertyAll(scheme.primary.withValues(alpha: .08)), headingTextStyle: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant), dataRowMinHeight: 54, dataRowMaxHeight: 72, dividerThickness: 1),
  );
}
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  themeMode.value = prefs.getBool('light') == true ? ThemeMode.light : ThemeMode.dark;
  runApp(ValueListenableBuilder<ThemeMode>(
    valueListenable: themeMode,
    builder: (context, mode, _) => MaterialApp(
      debugShowCheckedModeBanner: false, title: 'Infernos MVP Arena',
      themeMode: mode, theme: arenaTheme(Brightness.light),
      darkTheme: arenaTheme(Brightness.dark), home: const Arena(),
    ),
  ));
}
class Arena extends StatefulWidget { const Arena({super.key}); @override State<Arena> createState()=>_ArenaState(); }
class _ArenaState extends State<Arena>{
 String? token; int tab=0; bool busy=false; String? error; List<dynamic> ranks=[],matches=[]; String sort='mvp'; bool stale=false; String? lastSync; List<dynamic> deleted=[],activity=[]; String? compareA,compareB;
 String search = "";
 final searchController = TextEditingController();
 @override void dispose() { searchController.dispose(); super.dispose(); }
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
 Color get accent => Theme.of(context).colorScheme.primary;
 Color get muted => Theme.of(context).colorScheme.onSurfaceVariant;
 bool get dark => Theme.of(context).brightness == Brightness.dark;
 Widget section(String eyebrow, String title, String subtitle) => Padding(
   padding: const EdgeInsets.only(bottom: 18),
   child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
     Text(eyebrow, style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 2)),
     const SizedBox(height: 5),
     Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.12)),
     const SizedBox(height: 6),
     Text(subtitle, style: TextStyle(color: muted, fontSize: 13)),
   ]),
 );
 Widget panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(16)}) => Card(child: Padding(padding: padding, child: child));
 Widget emptyState(IconData icon, String title, String detail) => panel(Column(children: [
   Icon(icon, color: accent, size: 34), const SizedBox(height: 12),
   Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
   const SizedBox(height: 6), Text(detail, textAlign: TextAlign.center, style: TextStyle(color: muted)),
 ]), padding: const EdgeInsets.all(24));
 String initials(String name) => name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).take(2).map((s) => String.fromCharCode(s.runes.first).toUpperCase()).join();
 Widget avatar(String name, Color color, {double radius = 21}) => CircleAvatar(radius: radius, backgroundColor: color.withValues(alpha: .14), child: Text(initials(name), style: TextStyle(color: color, fontSize: radius * .7, fontWeight: FontWeight.w800)));
 Widget pill(String label, Color color) => Container(
   padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
   decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
   child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
 );
 Widget leaderCards() {
   if (ranks.isEmpty) return const SizedBox.shrink();
   final categories = <(String, String, IconData, Color)>[
     ('batting','Batting', Icons.sports_cricket, accent),
     ('bowling','Bowling', Icons.track_changes, dark ? const Color(0xffb9a4ff) : const Color(0xff6841b4)),
     ('fielding','Fielding', Icons.back_hand_outlined, dark ? const Color(0xff65dec1) : const Color(0xff087c64)),
   ];
   return LayoutBuilder(builder: (context, constraints) {
     final columns = constraints.maxWidth >= 590 ? 3 : constraints.maxWidth >= 320 ? 2 : 1;
     final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
     return Wrap(spacing: 10, runSpacing: 10, children: [
       for (final (key, label, icon, color) in categories)
         SizedBox(width: columns == 2 && key == 'fielding' ? constraints.maxWidth : width, child: Builder(builder: (context) {
           final ordered = [...ranks]..sort((a,b) => (b[key] as num).compareTo(a[key] as num));
           final top = ordered.first[key];
           final names = ordered.where((p) => p[key] == top).map((p) => p['name']).join(', ');
           return panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Row(children: [Icon(icon, size: 19, color: color), const SizedBox(width: 6), Expanded(child: Text(label.toUpperCase(), style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .7)))]),
             const SizedBox(height: 11), Text(fmt(top), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 25)),
             const SizedBox(height: 2), Text(names, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
           ]), padding: const EdgeInsets.all(13));
         })),
     ]);
   });
 }
 Widget comparison() {
   if (ranks.length < 2) {
     return const Padding(
       padding: EdgeInsets.symmetric(vertical: 20),
       child: Text('Add at least two players to compare.'),
     );
   }

   final names = ranks.map<String>((p) => p['name'] as String).toList();
   final a = names.contains(compareA) ? compareA! : names.first;
   final b = names.contains(compareB) ? compareB! : names[1];
   final x = ranks.firstWhere((p) => p['name'] == a);
   final y = ranks.firstWhere((p) => p['name'] == b);
   final h1 = history(a), h2 = history(b);
   final theme = Theme.of(context);
   final colors = theme.colorScheme;
   final leftColor = colors.brightness == Brightness.dark
       ? orange : const Color(0xffb84312);
   final rightColor = colors.brightness == Brightness.dark
       ? const Color(0xff9cb8db) : const Color(0xff42678e);
   final metrics = <(String, num?, num?)>[
     ('Total MVP', x['mvp'] as num, y['mvp'] as num),
     ('Matches played', x['matchesPlayed'] as num, y['matchesPlayed'] as num),
     ('Batting points', x['batting'] as num, y['batting'] as num),
     ('Bowling points', x['bowling'] as num, y['bowling'] as num),
     ('Fielding points', x['fielding'] as num, y['fielding'] as num),
     ('Average MVP', mean(h1), mean(h2)),
     ('Consistency', consistency(h1), consistency(h2)),
   ];

   Widget selector(String label, String value, ValueChanged<String?> change) {
     return Column(
       crossAxisAlignment: CrossAxisAlignment.stretch,
       children: [
         Text(label, style: theme.textTheme.labelMedium),
         const SizedBox(height: 6),
         InputDecorator(
           decoration: const InputDecoration(
             border: OutlineInputBorder(),
             contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
           ),
           child: DropdownButtonHideUnderline(
             child: DropdownButton<String>(
               value: value,
               isExpanded: true,
               iconSize: 20,
               items: names.map((name) => DropdownMenuItem<String>(
                 value: name,
                 child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
               )).toList(),
               onChanged: change,
             ),
           ),
         ),
       ],
     );
   }

   Widget identity(Map p, Color color) {
     return Column(
       children: [
         avatar(p['name'] as String, color, radius: 30),
         const SizedBox(height: 8),
         ConstrainedBox(
           constraints: const BoxConstraints(minHeight: 48),
           child: Center(child: Text(p['name'] as String,
             textAlign: TextAlign.center, softWrap: true,
             style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
         ),
         const SizedBox(height: 4),
         pill('MVP Rank #${p['rank']}', color),
       ],
     );
   }

   Widget bar(num? value, double scale, Color color, bool left) {
     final fraction = value == null || scale <= 0
         ? 0.0 : (value.abs() / scale).clamp(0.0, 1.0).toDouble();
     return ClipRRect(
       borderRadius: BorderRadius.circular(7),
       child: Container(
         height: 12,
         color: colors.onSurface.withValues(alpha: 0.10),
         child: TweenAnimationBuilder<double>(
           tween: Tween<double>(begin: 0, end: fraction),
           duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic,
           builder: (context, value, _) => FractionallySizedBox(
             alignment: left ? Alignment.centerRight : Alignment.centerLeft,
             widthFactor: value,
             child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withValues(alpha: .65), color]), borderRadius: BorderRadius.circular(7))),
           ),
         ),
       ),
     );
   }

   Widget metric(String label, num? l, num? r) {
     final scale = math.max(l?.abs().toDouble() ?? 0.0, r?.abs().toDouble() ?? 0.0);
     final leftWins = a != b && l != null && r != null && l > r;
     final rightWins = a != b && l != null && r != null && r > l;
     Widget score(num? n, Color color, bool wins, TextAlign align) => Text(
       n == null ? 'N/A' : fmt(n),
       textAlign: align,
       style: theme.textTheme.titleMedium?.copyWith(
         color: n == null ? colors.onSurfaceVariant : color,
         fontWeight: wins ? FontWeight.w900 : FontWeight.w500,
       ),
     );
     return Padding(
       padding: const EdgeInsets.symmetric(vertical: 12),
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.stretch,
         children: [
           Text(label, textAlign: TextAlign.center,
             style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
           const SizedBox(height: 6),
           Row(children: [
             Expanded(child: score(l, leftColor, leftWins, TextAlign.left)),
             const SizedBox(width: 8),
             Expanded(child: score(r, rightColor, rightWins, TextAlign.right)),
           ]),
           const SizedBox(height: 6),
           Row(children: [
             Expanded(child: bar(l, scale, leftColor, true)),
             const SizedBox(width: 8),
             Expanded(child: bar(r, scale, rightColor, false)),
           ]),
           if ((l ?? 0) < 0 || (r ?? 0) < 0)
             Padding(padding: const EdgeInsets.only(top: 4),
               child: Text('Bar length shows absolute points; signs are shown above.',
                 textAlign: TextAlign.center, style: theme.textTheme.bodySmall)),
         ],
       ),
     );
   }

   return Column(
     crossAxisAlignment: CrossAxisAlignment.stretch,
     children: [
       section('PLAYER ANALYTICS  /  HEAD TO HEAD', 'Player Face Off', 'Compare performances across every category.'),
       Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
         Expanded(child: selector('Player 1', a, (v) => setState(() => compareA = v))),
         const SizedBox(width: 10),
         Expanded(child: selector('Player 2', b, (v) => setState(() => compareB = v))),
       ]),
       if (a == b) const Padding(
         padding: EdgeInsets.only(top: 12),
         child: Text('Choose different players for a useful comparison.'),
       ),
       const SizedBox(height: 16),
       Card(
         margin: EdgeInsets.zero,
         child: Padding(
           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
           child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
             Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
               Expanded(child: identity(x, leftColor)),
               Padding(padding: const EdgeInsets.only(top: 14, left: 5, right: 5),
                 child: Text('VS', style: theme.textTheme.labelLarge?.copyWith(
                   color: colors.onSurfaceVariant, fontWeight: FontWeight.bold))),
               Expanded(child: identity(y, rightColor)),
             ]),
             const SizedBox(height: 12),
             const Divider(),
             for (final (label, l, r) in metrics) ...[metric(label, l, r), if (label != metrics.last.$1) const Divider(height: 1)],
           ]),
         ),
       ),
       const SizedBox(height: 12),
       Text('Bars use a shared scale for each metric. Bold scores indicate the higher value. Consistency requires at least 3 matches and a positive average.',
         style: theme.textTheme.bodySmall),
     ],
   );
 }

 @override void initState(){super.initState();start();}
 String fmt(dynamic x)=>x is num?x.toStringAsFixed(x%1==0?0:2):'$x';
 void toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<bool> confirm(String text) async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Confirm'),content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm'))]))??false;
 Future<void> login() async {final u=TextEditingController(text:'admin'),p=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Admin sign in'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:u,decoration:const InputDecoration(labelText:'Username')),TextField(controller:p,obscureText:true,decoration:const InputDecoration(labelText:'Password'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Sign in'))]));final user=u.text,pass=p.text;u.dispose();p.dispose();if(ok==true)await run(()async{final result=await send('POST','auth/login',{'username':user,'password':pass});if(mounted)setState(()=>token=result['token']);toast('Signed in');await loadAdmin();});}
 Future<void> upload([Map? old]) async {final id=TextEditingController(text:old?['id']??''),date=TextEditingController(text:old?['date']??'2027-01-01'),opp=TextEditingController(text:old?['opponent']??'');final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(old==null?'New match':'Replace match'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:id,enabled:old==null,decoration:const InputDecoration(labelText:'Unique match ID (e.g. INF-001)')),TextField(controller:date,decoration:const InputDecoration(labelText:'Date (YYYY-MM-DD)')),TextField(controller:opp,decoration:const InputDecoration(labelText:'Opponent'))])),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Choose Excel'))]));final mid=id.text.trim(),d=date.text.trim(),o=opp.text.trim();id.dispose();date.dispose();opp.dispose();if(ok!=true)return;await run(()async{final selected=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['xlsx'],withData:true);if(selected==null)return;final f=selected.files.single;final req=http.MultipartRequest('POST',Uri.parse('$base/api/admin/preview'));req.headers['Authorization']='Bearer $token';req.fields.addAll({'id':mid,'date':d,'opponent':o});req.files.add(http.MultipartFile.fromBytes('file',f.bytes!,filename:f.name));final game=await read(await http.Response.fromStream(await req.send().timeout(const Duration(seconds:90))));if(!mounted)return;final approved=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text('Review ${game['id']}'),content:SizedBox(width:540,child:SingleChildScrollView(child:Column(children:[Text('${game['date']} • ${game['opponent']}'),scoreTable(game['scores'])]))),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Submit'))]));if(approved!=true)return;await send(old==null?'POST':'PUT',old==null?'admin/matches':'admin/matches/${old['id']}',game);await refresh();await loadAdmin();toast('Match saved. Rankings updated.');});}
 Widget scoreTable(List rows)=>SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(columns:const [DataColumn(label:Text('Name')),DataColumn(label:Text('MVP')),DataColumn(label:Text('Bat')),DataColumn(label:Text('Bowl')),DataColumn(label:Text('Field'))],rows:rows.map((p)=>DataRow(cells:['name','mvp','batting','bowling','fielding'].map((k)=>DataCell(Text(fmt(p[k])))).toList())).toList()));
 Future<void> file(String path,String name) async {await run(()async{final r=await http.get(Uri.parse('$base/api/$path'),headers:headers).timeout(const Duration(seconds:90));if(r.statusCode>=400){await read(r);return;}if(kIsWeb){downloadBytes(r.bodyBytes,name);}else{await Share.shareXFiles([XFile.fromData(r.bodyBytes,mimeType:name.endsWith('json')?'application/json':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',name:name)],fileNameOverrides:[name],sharePositionOrigin:const Rect.fromLTWH(10,10,100,100));}});}
 Future<void> restore() async {if(!await confirm('Restore replaces ALL current match records. Download a backup first. Continue?'))return;await run(()async{final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);if(f==null)return;final data=jsonDecode(utf8.decode(f.files.single.bytes!));if(!await confirm('Replace existing records with ${data['matches'].length} backup matches?'))return;await send('POST','admin/restore',data);await refresh();await loadAdmin();toast('Backup restored');});}
 Future<void> player(Map p) async {
   final h = history(p['name']); if(h.isEmpty) return;
   final recent = h.reversed.take(5).toList(); final c = consistency(h);
   await showDialog(context: context, builder: (dialogContext) => AlertDialog(
     title: Row(children: [avatar(p['name'], accent, radius: 22), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p['name'], style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22)), Text('MVP Rank #${p['rank']} • ${p['matchesPlayed']} matches', style: TextStyle(color: muted, fontSize: 12))]))]),
     content: SizedBox(width: 600, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
       panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('TOTAL MVP', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700)), Text(fmt(p['mvp']), style: TextStyle(color: accent, fontSize: 36, fontWeight: FontWeight.w900)), const SizedBox(height: 12), Wrap(spacing: 16, runSpacing: 8, children: [pill('Avg ${fmt(mean(h))}', accent), pill('Best ${fmt(h.map<num>((x)=>x['mvp']).reduce(math.max))}', accent), pill('Consistency ${c==null?'N/A':fmt(c)}', muted)])])),
       const SizedBox(height: 14), const Text('Category points', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for(final k in ['batting','bowling','fielding']) pill('${k[0].toUpperCase()}${k.substring(1)} ${fmt(p[k])}', accent)]),
       const SizedBox(height: 16), const Text('Recent form', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), const SizedBox(height: 8), Wrap(spacing: 6, runSpacing: 6, children: [for(final x in recent) pill(fmt(x['mvp']), accent)]),
       const SizedBox(height: 16), const Text('MVP progression', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), Text('Points per match · oldest to newest', style: TextStyle(color: muted, fontSize: 12)), const SizedBox(height: 12),
       panel(SizedBox(height: 190, width: double.infinity, child: CustomPaint(painter: Trend(h.map<double>((x)=>(x['mvp'] as num).toDouble()).toList(),Theme.of(dialogContext).colorScheme.onSurface)))),
       const SizedBox(height: 16), const Text('Match-by-match history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), const SizedBox(height: 8),
       for(final x in h.reversed) Padding(padding: const EdgeInsets.only(bottom: 8), child: panel(Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('vs ${x['opponent']}', style: const TextStyle(fontWeight: FontWeight.w800)), Text('${x['date']}', style: TextStyle(color: muted, fontSize: 12)), const SizedBox(height: 5), Text('Bat ${fmt(x['batting'])} • Bowl ${fmt(x['bowling'])} • Field ${fmt(x['fielding'])}', style: TextStyle(color: muted, fontSize: 12))])), const SizedBox(width: 8), Text(fmt(x['mvp']), style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 18))]), padding: const EdgeInsets.all(12))),
       if(c == null) Text('Consistency requires at least 3 appearances and a positive average.', style: TextStyle(color: muted, fontSize: 12)),
     ]))), actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))],
   ));
 }
 Widget leaderboard() {
   final ordered = [...ranks]..sort((a,b) => (b[sort] as num).compareTo(a[sort] as num));
   final visible = ordered.where((p) => norm(p['name']).contains(norm(search))).toList();
   return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
     section('SEASON 2027  /  PERFORMANCE', 'MVP leaderboard', '${matches.length} matches  •  ${ranks.length} players'),
     if (ranks.isNotEmpty) ...[
       Container(
         decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xff322019), Color(0xff1b202c), Color(0xff101722)]), border: Border.all(color: const Color(0xff77432f))),
         padding: const EdgeInsets.all(20),
         child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
           Row(children: [const Icon(Icons.emoji_events_rounded, color: Color(0xffffcc75), size: 24), const SizedBox(width: 8), const Expanded(child: Text('SEASON LEADER', style: TextStyle(color: Color(0xffffcc75), fontWeight: FontWeight.w800, letterSpacing: 1.7, fontSize: 11))), pill('MVP #1', const Color(0xffffbc8b))]),
           const SizedBox(height: 20),
           Row(children: [avatar(ranks.first['name'], const Color(0xffffa76a), radius: 30), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ranks.first['name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 25, height: 1.15)), const SizedBox(height: 5), Text('${ranks.first['matchesPlayed']} matches played', style: const TextStyle(color: Color(0xffc6cbd6)))]))]),
           const SizedBox(height: 15),
           Wrap(spacing: 24, runSpacing: 10, children: [
             Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(fmt(ranks.first['mvp']), style: const TextStyle(color: Color(0xffffa76a), fontSize: 39, fontWeight: FontWeight.w900, height: 1.05)), const Text('TOTAL MVP', style: TextStyle(color: Color(0xffc6cbd6), fontSize: 10, letterSpacing: 1.5))]),
             Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(fmt(mean(history(ranks.first['name']))), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)), const Text('AVG / MATCH', style: TextStyle(color: Color(0xffc6cbd6), fontSize: 10, letterSpacing: 1.2))]),
           ]),
         ]),
       ),
       const SizedBox(height: 18),
       const Text('Category leaders', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 10),
       leaderCards(), const SizedBox(height: 24),
     ],
     Row(children: [const Expanded(child: Text('Player rankings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))), IconButton(tooltip: 'Export Excel', onPressed: busy ? null : () => file('leaderboard/export','Infernos_MVP_2027.xlsx'), icon: const Icon(Icons.download_rounded))]),
     TextField(onChanged: (value) => setState(() => search = value), controller: searchController, decoration: const InputDecoration(hintText: 'Search player', prefixIcon: Icon(Icons.search_rounded))),
     const SizedBox(height: 10),
     Wrap(spacing: 8, runSpacing: 8, children: [for (final entry in {'mvp':'MVP','batting':'Batting','bowling':'Bowling','fielding':'Fielding'}.entries) ChoiceChip(label: Text(entry.value), selected: sort == entry.key, onSelected: (_) => setState(() => sort = entry.key))]),
     const SizedBox(height: 12),
     if (visible.isEmpty) emptyState(Icons.leaderboard_outlined, ranks.isEmpty ? 'No rankings yet' : 'No matching players', ranks.isEmpty ? 'The admin can upload the first match.' : 'Try another player name.') else
       LayoutBuilder(builder: (context, constraints) {
         if (constraints.maxWidth < 760) return Column(children: [for(final p in visible) Padding(padding: const EdgeInsets.only(bottom: 10), child: playerCard(p))]);
         return Card(child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(columnSpacing: 19,
           columns: ['Rank','Move','Name','MP','MVP','Avg','Recent 5','Consistency','Bat','Bowl','Field'].map((h) => DataColumn(label: Text(h))).toList(),
           rows: visible.map((p) {
             final h = history(p['name']); final c = consistency(h);
             return DataRow(cells: [DataCell(Text('${p['rank']}')), DataCell(moveLabel(p)), DataCell(Text(p['name'], style: TextStyle(color: accent, fontWeight: FontWeight.w700)), onTap: () => player(p)), DataCell(Text(fmt(p['matchesPlayed']))), DataCell(Text(fmt(p['mvp']), style: const TextStyle(fontWeight: FontWeight.w800))), DataCell(Text(fmt(mean(h)))), DataCell(Text(h.reversed.take(5).map((x) => fmt(x['mvp'])).join(' · '))), DataCell(Text(c == null ? 'N/A' : fmt(c))), for(final k in ['batting','bowling','fielding']) DataCell(Text(fmt(p[k])))]);
           }).toList(),
         ))));
       }),
     const SizedBox(height: 10), Text('Rank always reflects overall MVP. Tap a player for individual analytics.', style: TextStyle(fontSize: 12, color: muted)),
   ]);
 }
 Widget moveLabel(Map p) {
   final value = movement(p);
   final color = value.startsWith('↑') ? (dark ? const Color(0xff65dec1) : const Color(0xff087c64)) : value.startsWith('↓') ? (dark ? const Color(0xffff9295) : const Color(0xffb91c1c)) : muted;
   return pill(value, color);
 }
 Widget playerCard(Map p) {
   final h = history(p['name']); final c = consistency(h);
   Widget stat(String label, String value) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w600)), const SizedBox(height: 4), Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis)]));
   return Card(child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => player(p), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
     Row(children: [Text('#${p['rank']}', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 17)), const SizedBox(width: 9), avatar(p['name'], accent, radius: 18), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p['name'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)), const SizedBox(height: 4), moveLabel(p)])), const SizedBox(width: 8), Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(fmt(p['mvp']), style: TextStyle(color: accent, fontSize: 22, fontWeight: FontWeight.w900), textAlign: TextAlign.right), Text('MVP', style: TextStyle(color: muted, fontSize: 10))])), const SizedBox(width: 3), Icon(Icons.chevron_right, color: muted, size: 18)]),
     const Divider(), Row(children: [stat('MATCHES', fmt(p['matchesPlayed'])), stat('AVG MVP', fmt(mean(h))), stat('CONSISTENCY', c == null ? 'N/A' : fmt(c))]),
     const SizedBox(height: 12), Row(children: [stat('BATTING', fmt(p['batting'])), stat('BOWLING', fmt(p['bowling'])), stat('FIELDING', fmt(p['fielding']))]),
     const SizedBox(height: 12), Text('RECENT FORM · LATEST FIRST', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: .5)), const SizedBox(height: 6),
     Wrap(spacing: 6, runSpacing: 6, children: [for(final item in h.reversed.take(5)) pill(fmt(item['mvp']), accent)]),
   ]))));
 }
 Widget games() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
   section('MATCH CENTRE', 'Match history', '${matches.length} recorded matches · expand to see individual points'),
   if(matches.isEmpty) emptyState(Icons.sports_cricket_outlined, 'No matches yet', 'Match scorecards will appear here after upload.'),
   for(final g in matches) Padding(padding: const EdgeInsets.only(bottom: 12), child: Card(child: ExpansionTile(
     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
     leading: CircleAvatar(backgroundColor: accent.withValues(alpha: .12), child: Icon(Icons.sports_cricket, color: accent, size: 20)),
     title: Text('vs ${g['opponent']}', style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('${g['date']}  •  ${g['id']}  •  ${(g['scores'] as List).length} players'),
     children: [scoreTable(g['scores']), if(token != null) Padding(padding: const EdgeInsets.all(12), child: Align(alignment: Alignment.centerRight, child: Wrap(spacing: 10, runSpacing: 8, children: [
       OutlinedButton.icon(onPressed: busy ? null : () => upload(g), icon: const Icon(Icons.edit_outlined), label: const Text('Replace Excel')),
       TextButton.icon(onPressed: busy ? null : () async {if(await confirm('Delete ${g['id']} and recalculate rankings?')) await run(() async {await send('DELETE','admin/matches/${g['id']}');await refresh();await loadAdmin();toast('Match deleted. Undo from Admin.');});}, icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error), label: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error))),
     ])))],
   ))),
 ]);
 Widget admin() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
   section('TEAM OPERATIONS', 'Admin portal', 'Manage matches, backups and administrative activity'),
   if(token == null) panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
     Icon(Icons.lock_outline, size: 42, color: accent), const SizedBox(height: 14), const Text('Administrator access', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const SizedBox(height: 8), Text('Sign in to update team scores and manage match records.', textAlign: TextAlign.center, style: TextStyle(color: muted)), const SizedBox(height: 20), FilledButton.icon(onPressed: busy ? null : login, icon: const Icon(Icons.login), label: const Text('Admin sign in')),
   ])) else ...[
     panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
       Row(children: [Icon(Icons.verified_user_outlined, color: accent), const SizedBox(width: 8), const Expanded(child: Text('Admin session', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))), TextButton(onPressed: busy ? null : () => setState(() {token=null;deleted=[];activity=[];}), child: const Text('Sign out'))]),
       const SizedBox(height: 8), FilledButton.icon(onPressed: busy ? null : () => upload(), icon: const Icon(Icons.upload_file), label: const Text('Upload match Excel')), const SizedBox(height: 8), OutlinedButton.icon(onPressed: busy ? null : () => file('template','Match_MVP_Template.xlsx'), icon: const Icon(Icons.description_outlined), label: const Text('Download blank template')),
       const SizedBox(height: 8), Text('Edit or delete matches from Match history.', style: TextStyle(color: muted)),
     ])), const SizedBox(height: 14),
     panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const Text('Data protection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 12), OutlinedButton.icon(onPressed: busy ? null : () => file('admin/backup','Infernos_backup.json'), icon: const Icon(Icons.download_outlined), label: const Text('Download full backup')), const SizedBox(height: 8), OutlinedButton.icon(onPressed: busy ? null : restore, icon: const Icon(Icons.restore), label: const Text('Restore backup')), const Divider(), const Text('Deleted matches', style: TextStyle(fontWeight: FontWeight.w800)), if(deleted.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Recycle bin is empty.', style: TextStyle(color: muted))),
       for(final d in deleted) ListTile(contentPadding: EdgeInsets.zero, title: Text(d['id']), subtitle: Text('${d['deleted_at']}'), trailing: TextButton(onPressed: busy ? null : () async {if(await confirm('Restore ${d['id']}?')) await run(() async {await send('POST','admin/matches/${d['id']}/undo');await refresh();await loadAdmin();toast('Match restored');});}, child: const Text('Undo'))),
     ])), const SizedBox(height: 14),
     panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const Text('Activity & alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 12), OutlinedButton.icon(onPressed: busy ? null : () => run(loadAdmin), icon: const Icon(Icons.refresh), label: const Text('Refresh admin history')), const SizedBox(height: 8), OutlinedButton.icon(onPressed: busy ? null : () => run(() async {await send('POST','admin/push/test');toast('Test notification queued');}), icon: const Icon(Icons.notifications_active_outlined), label: const Text('Send test notification')), const Divider(), const Text('Admin activity (latest 200)', style: TextStyle(fontWeight: FontWeight.w800)), if(activity.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('No activity recorded.', style: TextStyle(color: muted))), for(final a in activity) ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.history, color: muted), title: Text('${a['action']} ${a['match_id']??''}', style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text('${a['actor']} • ${a['occurred_at']}')),
     ])),
   ],
 ]);
 @override Widget build(BuildContext context) {
   final colors = Theme.of(context).colorScheme;
   return Scaffold(
     appBar: AppBar(titleSpacing: 14, title: Row(children: [Container(width: 36, height: 36, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xffffa35c), Color(0xffe64c17)]), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.local_fire_department, color: Colors.white, size: 27)), const SizedBox(width: 9), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('INFERNOS', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.4)), Text('MVP ARENA', style: TextStyle(fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w600))]))]),
       actions: [IconButton(tooltip: 'Switch theme', onPressed: () async {themeMode.value=themeMode.value==ThemeMode.dark?ThemeMode.light:ThemeMode.dark;final p=await SharedPreferences.getInstance();await p.setBool('light',themeMode.value==ThemeMode.light);}, icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined)), IconButton(tooltip: 'Refresh', onPressed: busy ? null : () => run(refresh), icon: const Icon(Icons.refresh_rounded)),
       if(kIsWeb) PopupMenuButton<String>(tooltip: 'Notification settings', icon: const Icon(Icons.notifications_outlined), onSelected: (v) async {try{toast(await notifications(base,v=='enable'));}catch(e){toast('$e');}}, itemBuilder: (_) => const [PopupMenuItem(value:'enable',child:Text('Enable alerts')),PopupMenuItem(value:'disable',child:Text('Disable alerts'))])]),
     body: SafeArea(child: Column(children: [
       if(busy) const LinearProgressIndicator(minHeight: 2),
       Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1080), child: LayoutBuilder(builder: (context, constraints) => ListView(key: PageStorageKey('arena-page-$tab'), padding: EdgeInsets.fromLTRB(constraints.maxWidth < 420 ? 12 : 24, 14, constraints.maxWidth < 420 ? 12 : 24, 24), children: [
         if(kIsWeb || stale) Padding(padding: const EdgeInsets.only(bottom: 16), child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
           if(kIsWeb) OutlinedButton.icon(onPressed: () async {try{toast(await installApp());}catch(e){toast('$e');}}, icon: const Icon(Icons.install_mobile, size: 18), label: const Text('Install App')),
           if(stale) pill(lastSync == null ? 'Connecting to server…' : 'Saved data • ${lastSync!.replaceFirst('T',' ').split('.').first}', muted),
         ])),
         if(error != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: panel(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline, color: colors.error), const SizedBox(width: 9), Expanded(child: Text(error!, style: TextStyle(color: colors.error))), const SizedBox(width: 6), TextButton(onPressed: busy ? null : () => run(refresh), child: const Text('Retry'))]))),
         [leaderboard,games,comparison,admin][tab](),
       ]))))),
     ])),
     bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab=i), destinations: const [NavigationDestination(icon: Icon(Icons.emoji_events_outlined),selectedIcon:Icon(Icons.emoji_events),label:'Rankings'),NavigationDestination(icon:Icon(Icons.sports_cricket_outlined),selectedIcon:Icon(Icons.sports_cricket),label:'Matches'),NavigationDestination(icon:Icon(Icons.compare_arrows),label:'Compare'),NavigationDestination(icon:Icon(Icons.admin_panel_settings_outlined),selectedIcon:Icon(Icons.admin_panel_settings),label:'Admin')]),
   );
 }

}

class Trend extends CustomPainter {
 final List<double> values; final Color ink; Trend(this.values,this.ink);
 @override void paint(Canvas canvas,Size size){if(values.isEmpty)return;final min=values.fold<double>(0,math.min),max=values.fold<double>(0,math.max);final span=math.max(1.0,max-min);final w=math.max(1.0,size.width-36),h=math.max(1.0,size.height-36);final paint=Paint()..color=orange..strokeWidth=2.5..style=PaintingStyle.stroke;final path=Path();for(var i=0;i<values.length;i++){final x=18+w*(values.length==1 ? 0.5 : i/(values.length-1));final y=18+h*(max-values[i])/span;if(i==0)path.moveTo(x,y);else path.lineTo(x,y);canvas.drawCircle(Offset(x,y),3,Paint()..color=orange);final label=TextPainter(text:TextSpan(text:values[i].toStringAsFixed(1),style:TextStyle(color:ink,fontSize:10)),textDirection:TextDirection.ltr)..layout();if(values.length<=12||i==values.length-1)label.paint(canvas,Offset(x-label.width/2,y-15));}canvas.drawPath(path,paint);}
 @override bool shouldRepaint(Trend old)=>true;
}
