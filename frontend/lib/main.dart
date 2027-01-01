import 'dart:convert';
import 'dart:async';
import 'dart:ui' show FontFeature;
import 'leader_photos.dart';
import 'arena_fonts.dart';
import 'startup.dart';
import 'splash_bridge_stub.dart' if (dart.library.js_interop) 'splash_bridge_web.dart';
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
const snapshotBase = String.fromEnvironment('SNAPSHOT_BASE', defaultValue: '');
const orange = Color(0xfff46b32);
const gold = Color(0xffffc35a);
const violet = Color(0xffad91ff);
const green = Color(0xff39c99a);
// The same typography hierarchy is used by the main screens and the analytics
// dialogs, while retaining the original color schemes and accessible text sizes.
TextTheme modernTextTheme(TextTheme t)=>t.copyWith(
  displayLarge:t.displayLarge?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-1.5
  ),
  displayMedium:t.displayMedium?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-1.2
  ),
  displaySmall:t.displaySmall?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-1
  ),
  headlineLarge:t.headlineLarge?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-.8
  ),
  headlineMedium:t.headlineMedium?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-.65
  ),
  headlineSmall:t.headlineSmall?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-.45
  ),
  titleLarge:t.titleLarge?.copyWith(
    fontFamily:arenaDisplay,
    fontWeight:FontWeight.w700,
    letterSpacing:-.35
  ),
  titleMedium:t.titleMedium?.copyWith(fontWeight:FontWeight.w700,letterSpacing:-.1),
  titleSmall:t.titleSmall?.copyWith(fontWeight:FontWeight.w700,letterSpacing:.05),
  bodyLarge:t.bodyLarge?.copyWith(fontWeight:FontWeight.w400,letterSpacing:.02,height:1.35),
  bodyMedium:t.bodyMedium?.copyWith(fontWeight:FontWeight.w400,letterSpacing:.05,height:1.35),
  bodySmall:t.bodySmall?.copyWith(fontWeight:FontWeight.w400,letterSpacing:.12,height:1.3),
  labelLarge:t.labelLarge?.copyWith(fontWeight:FontWeight.w700,letterSpacing:.15),
  labelMedium:t.labelMedium?.copyWith(fontWeight:FontWeight.w700,letterSpacing:.18),
  labelSmall:t.labelSmall?.copyWith(fontWeight:FontWeight.w700,letterSpacing:.24),
);
ThemeData withModernTypography(ThemeData theme){
  return theme.copyWith(
    textTheme:modernTextTheme(theme.textTheme),
    primaryTextTheme:modernTextTheme(theme.primaryTextTheme),
    appBarTheme:theme.appBarTheme.copyWith(
      titleTextStyle:theme.textTheme.titleLarge?.copyWith(
        fontFamily:arenaDisplay,
        fontSize:21,
        fontWeight:FontWeight.w700,
        letterSpacing:-.3,
        color:theme.colorScheme.onSurface
      ),
    ),
    navigationBarTheme:theme.navigationBarTheme.copyWith(
      labelTextStyle:WidgetStateProperty.resolveWith<TextStyle>(
        (states)=>TextStyle(
          fontFamily:arenaSans,
          fontWeight:states.contains(WidgetState.selected)?FontWeight.w700:FontWeight.w500,
          fontSize:11.5,
          letterSpacing:.03,
          color:theme.colorScheme.onSurface,
        )
      ),
    ),
  );
}
ThemeData arenaTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: orange, brightness: brightness);
  return withModernTypography(
    ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily:arenaSans,
      fontFamilyFallback:arenaFallback,
      scaffoldBackgroundColor: dark ? const Color(0xff111216) : const Color(0xfff6f3ef),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xff18191f) : Colors.white,
        elevation: 0
      ),
      cardTheme: CardThemeData(
        color: dark ? const Color(0xff1d2028) : Colors.white,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant)
        )
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: dark ? const Color(0xff18191f) : Colors.white
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15)
        )
      ),
    )
  );
}
ThemeData analyticsTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed( seedColor: orange, brightness: brightness, ).copyWith(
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
  return withModernTypography(
    ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily:arenaSans,
      fontFamilyFallback:arenaFallback,
      scaffoldBackgroundColor: dark ? const Color(0xff0b1018) : const Color(0xfff3f6fa),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant)
        )
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 20, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: scheme.primary, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))
        )
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          side: BorderSide(color: scheme.outlineVariant)
        )
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: .16),
        height: 68,
        elevation: 0
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(scheme.primary.withValues(alpha: .08)),
        headingTextStyle: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
        dataRowMinHeight: 54,
        dataRowMaxHeight: 72,
        dividerThickness: 1
      ),
    )
  );
}
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Decode and register local font bytes while reading preferences. No network
  // request or arbitrary startup delay; a font error must never block launch.
  final fontTask=loadArenaFonts().timeout(const Duration(milliseconds:1800)).catchError(
    (Object _){}
  );
  try {
    final prefs=await SharedPreferences.getInstance().timeout(const Duration(milliseconds:1800));
    themeMode.value=prefs.getBool('light')==true?ThemeMode.light:ThemeMode.dark;
  } catch(_) {}
  // Storage failure must not prevent first paint.
  await fontTask;
  runApp(
    ValueListenableBuilder<ThemeMode>(
      valueListenable:themeMode,
      builder:(context,mode,_)=>MaterialApp(
        debugShowCheckedModeBanner:false,
        title:'Infernos MVP Arena',
        themeMode:mode,
        theme:arenaTheme(Brightness.light),
        darkTheme:arenaTheme(Brightness.dark),
        home:const Arena()
      )
    )
  );
}
class Arena extends StatefulWidget {
  const Arena({super.key});
  @override State<Arena> createState()=>_ArenaState();
}
class _ArenaState extends State<Arena>{
  String? token;
  int tab=0;
  bool busy=false;
  String? error;
  List<dynamic> ranks=[],matches=[];
  String sort='mvp';
  bool stale=false;
  String? lastSync;
  List<dynamic> deleted=[],activity=[];
  String? compareA,compareB;
  String search='';
  bool? compactCards;
  final searchController=TextEditingController();
  bool showStartup=true;
  Timer? startupLimit;
  Map<String,String> get headers=>{
    'Content-Type':'application/json',
    if(token!=null)'Authorization':'Bearer $token'
  };
  Future<dynamic> read(http.Response r) async {
    if(r.statusCode>=400){
      if(r.statusCode==401&&token!=null&&mounted)setState(()=>token=null);
      String msg='HTTP ${r.statusCode}';
      try{
        msg=jsonDecode(r.body)['message']??msg;
      }catch(_){}
      throw Exception(msg);
    }
    return r.body.isEmpty?null:jsonDecode(utf8.decode(r.bodyBytes));
  }
  Future<dynamic> get(String path) async=>read(
    await http.get(
      Uri.parse('$base/api/$path'),
      headers:path.startsWith('admin/')&&token!=null?{'Authorization':'Bearer $token'}:null
    ).timeout(const Duration(seconds:120))
  );
  Future<dynamic> send(String method,String path,[Object? body]) async {
    final req=http.Request(method,Uri.parse('$base/api/$path'))..headers.addAll(headers);
    if(body!=null)req.body=jsonEncode(body);
    return read(
      await http.Response.fromStream(await req.send().timeout(const Duration(seconds:90)))
    );
  }
  Future<void> run(Future<void> Function() f) async {
    if(busy)return;
    setState(
      (){
        busy=true;
        error=null;
      }
    );
    try{
      await f();
    }catch(e){
      if(mounted){
        setState(()=>error=e.toString());
        toast(e.toString());
      }
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }
  // Visitors read the edge snapshot first. JWTs and admin reads never go to the Worker.
  Future<dynamic> publicSnapshot() async {
    if(token==null && snapshotBase.isNotEmpty) {
      try {
        final url=snapshotBase.replaceAll(RegExp(r'/+$'),'');
        final response=await http.get(Uri.parse('$url/api/snapshot')) .timeout(
          const Duration(seconds:5)
        );
        if(response.statusCode==200) {
          final result=jsonDecode(utf8.decode(response.bodyBytes));
          if(
            result is Map && result['ranks'] is List && result['matches'] is List && result[
              'publishedAt'
            ] is String && DateTime.tryParse(result['publishedAt'] as String)!=null
          ) {
            return result;
          }
        }
      } catch(_) {
        // A missing or unreachable edge cache must not break the existing app.
      }
    }
    return get('snapshot');
  }
  Future<void> refresh() async {
    try {
      final result=await publicSnapshot();
      final a=result['ranks'] as List,b=result['matches'] as List;
      final fromEdge=result['publishedAt'] is String;
      final now=fromEdge ? result['publishedAt'] as String : DateTime.now().toIso8601String();
      if(mounted)setState(
        (){
          ranks=a;
          matches=b;
          stale=false;
          lastSync=now;
        }
      );
      try {
        final prefs=await SharedPreferences.getInstance();
        await prefs.setString('public_snapshot_v2',jsonEncode({'ranks':a,'matches':b,'at':now}));
      } catch(_) {}
    } catch(e) {
      if(mounted)setState(()=>stale=true);
      rethrow;
    }
  }
  void finishStartup(){
    startupLimit?.cancel();
    if(!mounted||!showStartup)return;
    setState(()=>showStartup=false);
    // Web uses only the inline HTML fire screen: release it after the first
    // cached/live data frame, or the existing 1.8s startup safety timer.
    if(kIsWeb){
      WidgetsBinding.instance.addPostFrameCallback((_)=>notifyFlutterReady());
    }
  }
  Future<void> start() async {
    try {
      final p=await SharedPreferences.getInstance();
      final raw=p.getString('public_snapshot_v2');
      if(raw!=null&&mounted){
        final x=jsonDecode(raw);
        setState(
          (){
            ranks=x['ranks'];
            matches=x['matches'];
            lastSync=x['at'];
            stale=true;
          }
        );
        finishStartup();
        // Render the offline snapshot immediately.
      }
    } catch(_) {} try {
      if(mounted)await run(refresh);
    } finally {
      finishStartup();
      // Don't keep users trapped behind a failed request.
    }
  }
  Future<void> loadAdmin() async {
    final result=await Future.wait([get('admin/deleted'),get('admin/activity')]);
    if(mounted)setState(
      (){
        deleted=result[0];
        activity=result[1];
      }
    );
  }
  List<Map> history(String name){
    final out=<Map>[];
    for(final g in matches){
      for(final p in g['scores']){
        if(norm(p['name'])==norm(name))out.add(
          {...Map.from(p),'date':g['date'],'id':g['id'],'opponent':g['opponent']}
        );
      }
    }
    out.sort((a,b)=>('${a['date']} ${a['id']}').compareTo('${b['date']} ${b['id']}'));
    return out;
  }
  String norm(String s)=>s.trim().replaceAll(RegExp(r'\s+'),' ').toLowerCase();
  double mean(List<Map> h)=>h.isEmpty?0:h.fold<double>(0,(a,p)=>a+(p['mvp'] as num).toDouble())/h.length;
  double? consistency(List<Map> h){
    if(h.length<3)return null;
    final avg=mean(h);
    final sd=math.sqrt(
      h.fold<double>(0,(a,p)=>a+math.pow((p['mvp'] as num)-avg,2).toDouble())/h.length
    );
    if(avg<=0)return null;
    return 100/(1+sd/avg);
  }
  // Use fixed precision (the database stores four decimal places).
  int scoreUnits(Map p,String category)=>((p[category] as num)*10000).round();
  List<Map> orderByCategory(Iterable<dynamic> rows,String category){
    final ordered=rows.cast<Map>().toList();
    ordered.sort(
      (a,b){
        final c=scoreUnits(b,category).compareTo(scoreUnits(a,category));
        return c!=0?c:norm(a['name']).compareTo(norm(b['name']));
      }
    );
    return ordered;
  }
  Map<String,int> competitionRanks(List<Map> ordered,String category){
    final result=<String,int>{};
    int? previous;
    var rank=0;
    for(var i=0;i<ordered.length;i++){
      final value=scoreUnits(ordered[i],category);
      if(previous==null||previous!=value)rank=i+1;
      result[norm(ordered[i]['name'])]=rank;
      previous=value;
    }
    return result;
  }
  Map<String,int> previousCategoryRanks(String category){
    if(matches.length<2)return {};
    final ordered=[...matches]..sort(
      (a,b)=>('${a['date']} ${a['id']}').compareTo('${b['date']} ${b['id']}')
    );
    final totals=<String,int>{};
    for(final g in ordered.take(ordered.length-1)){
      for(final p in g['scores']){
        final k=norm(p['name']);
        totals[k]=(totals[k]??0)+scoreUnits(p,category);
      }
    }
    final values=totals.values.toList()..sort((a,b)=>b.compareTo(a));
    final ranksByTotal=<int,int>{};
    for(var i=0;i<values.length;i++){
      ranksByTotal.putIfAbsent(values[i],()=>i+1);
    }
    return totals.map((name,points)=>MapEntry(name,ranksByTotal[points]!));
  }
  String movement(Map p,int rank,Map<String,int> previous){
    if(matches.length<2)return '—';
    final oldRank=previous[norm(p['name'])];
    if(oldRank==null)return 'NEW';
    final diff=oldRank-rank;
    return diff>0?'↑$diff':diff<0?'↓${-diff}':'—';
  }
  String shortCategory(String category)=>category=='mvp'?'MVP':metricLabel(category);
  String dayLabel(dynamic value){
    final day=DateTime.tryParse('$value');
    if(day==null)return '$value';
    const months=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${day.day} ${months[day.month-1]} ${day.year}';
  }
  Widget logo({double size=48}) => ClipRRect(
    borderRadius: BorderRadius.circular(size*.2),
    child: Image.asset(
      'assets/team_logo.png',
      width:size,
      height:size,
      fit:BoxFit.cover,
      errorBuilder:(context,error,stack)=>Icon(Icons.local_fire_department,size:size,color:orange)
    ),
  );
  Widget panel(Widget child,{EdgeInsets padding=const EdgeInsets.all(16)}) => Card(
    child:Padding(padding:padding,child:child)
  );
  Widget section(String title,String description,{IconData? icon})=> Padding(
    padding:const EdgeInsets.only(top:12,bottom:8),
    child:Row(
      crossAxisAlignment:CrossAxisAlignment.start,
      children:[
        if(icon!=null)...[
          Icon(icon,color:Theme.of(context).colorScheme.primary),
          const SizedBox(width:10)
        ],
        Expanded(
          child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,
            children:[
              Text(
                title,
                style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)
              ),
              if(description.isNotEmpty)Text(
                description,
                style:Theme.of(context).textTheme.bodySmall
              ),
            ]
          )
        ),
      ]
    ),
  );
  IconData metricIcon(String key)=>switch(key){
    'batting'=>Icons.sports_cricket,
    'bowling'=>Icons.sports_baseball,
    'fielding'=>Icons.back_hand,
    'matchesPlayed'=>Icons.calendar_today,
    'avg'=>Icons.trending_up,
    'consistency'=>Icons.equalizer,
    _=>Icons.emoji_events,
  };
  Color metricColor(String key)=>switch(key){
    'batting'=>orange,
    'bowling'=>violet,
    'fielding'=>green,
    _=>gold
  };
  String metricLabel(String key)=>switch(key){
    'batting'=>'Batting',
    'bowling'=>'Bowling',
    'fielding'=>'Fielding',
    'matchesPlayed'=>'Matches',
    'avg'=>'Average MVP',
    'consistency'=>'Consistency',
    'mvp'=>'MVP points',
    _=>key
  };
  Widget metricChip(String key,dynamic value)=>Chip(
    avatar:Icon(metricIcon(key),size:17,color:Theme.of(context).colorScheme.onSurface),
    label:Text('${metricLabel(key)}  ${fmt(value)}'),
    visualDensity:VisualDensity.compact
  );
  Widget avatar(String name,{double radius=23})=>CircleAvatar(
    radius:radius,
    backgroundColor:Theme.of(context).colorScheme.primaryContainer,
    foregroundColor:Theme.of(context).colorScheme.onPrimaryContainer,
    child:Text(
      name.trim().isEmpty?'?':name.trim().split(RegExp(r'\s+')).take(2).map(
        (x)=>x.substring(0,1).toUpperCase()
      ).join(),
      style:const TextStyle(fontWeight:FontWeight.w800)
    )
  );
  // Layered typography gives the titles and scores depth without a remote font.
  TextStyle awardPointsStyle(Color accent,{required bool featured})=>TextStyle(
    color:accent,
    fontFamily:arenaDisplay,
    fontSize:featured?33:25,
    fontWeight:FontWeight.w700,
    height:1.02,
    letterSpacing:-.9,
    fontFeatures:const [FontFeature.tabularFigures()],
    shadows:[
      const Shadow(color:Color(0xff080707),offset:Offset(0,3),blurRadius:1),
      Shadow(color:Color.lerp(accent,Colors.black,.63)!,offset:const Offset(0,1.5),blurRadius:0),
      Shadow(color:accent.withValues(alpha:.26),blurRadius:12),
    ],
  );
  TextStyle awardNameStyle({required bool featured})=>TextStyle(
    color:const Color(0xfff8f5f0),
    fontFamily:arenaSans,
    fontSize:featured?19:16,
    fontWeight:FontWeight.w700,
    height:1.12,
    letterSpacing:-.35,
    shadows:const [Shadow(color:Color(0xaa000000),offset:Offset(0,2),blurRadius:3)],
  );
  Widget awardCard(
    {
      required String category,
      required String title,
      required String names,
      required dynamic points,
      required Color shade,
      required Color accent,
      bool featured=false,
      VoidCallback? onTap,
    }
  ){
    final scale=math.max(1.0,MediaQuery.textScalerOf(context).scale(16)/16);
    final height=(featured?132.0:112.0)*scale;
    final radius=BorderRadius.circular(featured?20:16);
    return SizedBox(
      height:height,
      child:DecoratedBox(
        decoration:BoxDecoration(
          color:shade,
          borderRadius:radius,
          boxShadow:[
            const BoxShadow(color:Color(0x52000000),blurRadius:10,offset:Offset(0,5)),
            BoxShadow(
              color:accent.withValues(alpha:featured ? .20 : .11),
              blurRadius:16,
              offset:const Offset(0,3)
            ),
          ]
        ),
        child:ClipRRect(
          borderRadius:radius,
          child:LayoutBuilder(
            builder:(context,limits){
              final pictureWidth=math.min(limits.maxWidth*.63,featured?245.0:215.0);
              return Stack(
                fit:StackFit.expand,
                children:[
                  Positioned.fill(
                    child:DecoratedBox(
                      decoration:BoxDecoration(
                        gradient:LinearGradient(
                          begin:Alignment.topLeft,
                          end:Alignment.bottomRight,
                          colors:[
                            Color.lerp(shade,accent,.10)!,
                            shade,
                            Color.lerp(shade,Colors.black,.25)!
                          ]
                        ),
                      )
                    )
                  ),
                  Positioned(
                    right:0,
                    top:0,
                    bottom:0,
                    width:pictureWidth,
                    child:Stack(
                      fit:StackFit.expand,
                      children:[
                        Image.memory(
                          leaderPhoto(category),
                          fit:BoxFit.cover,
                          alignment:Alignment(0,featured ? -.15 : 0),
                          excludeFromSemantics:true,
                          errorBuilder:(_,__,___)=>const SizedBox.shrink()
                        ),
                        DecoratedBox(
                          decoration:BoxDecoration(
                            gradient:LinearGradient(
                              begin:Alignment.centerLeft,
                              end:Alignment.centerRight,
                              colors:[
                                shade,
                                shade.withValues(alpha:.90),
                                shade.withValues(alpha:.43),
                                shade.withValues(alpha:.10)
                              ],
                              stops:const [0,.24,.62,1],
                            )
                          )
                        ),
                      ]
                    )
                  ),
                  DecoratedBox(
                    decoration:BoxDecoration(
                      borderRadius:radius,
                      border:Border.all(color:accent.withValues(alpha:featured ? .52 : .35)),
                      gradient:LinearGradient(
                        begin:Alignment.topCenter,
                        end:Alignment.bottomCenter,
                        colors:[
                          Colors.white.withValues(alpha:.05),
                          Colors.transparent,
                          Colors.black.withValues(alpha:.23)
                        ],
                        stops:const [0,.33,1]
                      ),
                    )
                  ),
                  Positioned(
                    left:0,
                    top:16,
                    bottom:16,
                    width:3,
                    child:DecoratedBox(
                      decoration:BoxDecoration(
                        color:accent.withValues(alpha:.88),
                        borderRadius:BorderRadius.circular(4),
                        boxShadow:[BoxShadow(color:accent.withValues(alpha:.5),blurRadius:7)]
                      ),
                    )
                  ),
                  Padding(
                    padding:EdgeInsets.fromLTRB(featured?16:13,8,10,8),
                    child:Align(
                      alignment:Alignment.centerLeft,
                      child:FractionallySizedBox(
                        widthFactor:.76,
                        child:Column(
                          mainAxisSize:MainAxisSize.min,
                          crossAxisAlignment:CrossAxisAlignment.start,
                          children:[
                            Row(
                              children:[
                                Icon(
                                  metricIcon(category),
                                  color:accent,
                                  size:featured?17:14,
                                  shadows:const [
                                    Shadow(color:Colors.black,offset:Offset(0,1),blurRadius:2)
                                  ]
                                ),
                                const SizedBox(width:5),
                                Flexible(
                                  child:FittedBox(
                                    fit:BoxFit.scaleDown,
                                    alignment:Alignment.centerLeft,
                                    child:Text(
                                      title,
                                      style:TextStyle(
                                        color:accent,
                                        fontFamily:arenaDisplay,
                                        fontSize:featured?11:10,
                                        letterSpacing:featured?1.4:1.05,
                                        fontWeight:FontWeight.w900,
                                        shadows:const [
                                          Shadow(color:Colors.black,offset:Offset(0,1),blurRadius:2)
                                        ]
                                      )
                                    )
                                  )
                                ),
                              ]
                            ),
                            SizedBox(height:featured?6:4),
                            Tooltip(
                              message:names,
                              child:Text(
                                names,
                                maxLines:2,
                                overflow:TextOverflow.ellipsis,
                                style:awardNameStyle(featured:featured)
                              )
                            ),
                            const SizedBox(height:3),
                            FittedBox(
                              fit:BoxFit.scaleDown,
                              alignment:Alignment.centerLeft,
                              child:Row(
                                crossAxisAlignment:CrossAxisAlignment.baseline,
                                textBaseline:TextBaseline.alphabetic,
                                children:[
                                  Text(fmt(points),style:awardPointsStyle(accent,featured:featured)),
                                  const SizedBox(width:5),
                                  Text(
                                    featured?'MVP PTS':'PTS',
                                    style:TextStyle(
                                      color:accent.withValues(alpha:.9),
                                      fontSize:featured?10:9,
                                      fontWeight:FontWeight.w800,
                                      letterSpacing:.6
                                    )
                                  ),
                                ]
                              )
                            ),
                          ]
                        ),
                      )
                    ),
                  ),
                  // The featured card keeps the existing tap-to-open player profile action.
                  if(onTap!=null)Positioned.fill(
                    child:Material(
                      color:Colors.transparent,
                      child:InkWell(borderRadius:radius,onTap:onTap)
                    )
                  ),
                ]
              );
            }
          )
        ),
      )
    );
  }
  Widget currentMvpCard(Map top){
    final names=ranks.where((p)=>p['rank']==1).map((p)=>p['name']).join(', ');
    return awardCard(
      category:'mvp',
      title:'CURRENT MVP',
      names:names,
      points:top['mvp'],
      shade:const Color(0xff332019),
      accent:gold,
      featured:true,
      onTap:()=>player(top)
    );
  }
  Widget leaderCards()=>LayoutBuilder(
    builder:(context,limits){
      final width=limits.maxWidth>=690?(limits.maxWidth-16)/3:limits.maxWidth;
      return Wrap(
        spacing:8,
        runSpacing:9,
        children:[
          for(final k in ['batting','bowling','fielding']) if(ranks.isNotEmpty) Builder(
            builder:(context){
              final ordered=orderByCategory(ranks,k);
              final top=ordered.first[k];
              final names=ordered.where((p)=>scoreUnits(p,k)==scoreUnits(ordered.first,k)).map(
                (p)=>p['name']
              ).join(', ');
              final shade=switch(k){
                'batting'=>const Color(0xff301b16),
                'bowling'=>const Color(0xff211a30),
                _=>const Color(0xff102b24)
              };
              return SizedBox(
                width:width,
                child:awardCard(
                  category:k,
                  title:'${metricLabel(k).toUpperCase()} LEADER',
                  names:names,
                  points:top,
                  shade:shade,
                  accent:metricColor(k)
                )
              );
            }
          ),
        ]
      );
    }
  );
  Future<void> explainConsistency() async {
    await showDialog<void>(
      context:context,
      builder:(c)=>AlertDialog(
        icon:const Icon(Icons.equalizer),
        title:const Text('What is consistency?'),
        content:const SingleChildScrollView(
          child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,
            children:[
              Text(
                'Consistency measures how stable a player’s MVP scores are across matches, not how many points they have earned.'
              ),
              SizedBox(height:14),
              Text('Our formula (0–100)',style:TextStyle(fontWeight:FontWeight.bold)),
              SizedBox(height:8),
              Text('Average = sum of MVP points ÷ matches played'),
              Text('SD = √(sum of (each MVP − average)² ÷ matches played)'),
              Text('Consistency = 100 ÷ (1 + SD ÷ average)'),
              SizedBox(height:14),
              Text(
                'Example: 50, 50, 50 → 100.0; 20, 50, 80 → 67.1. Both players average 50, but the first is more stable.'
              ),
              SizedBox(height:12),
              Text(
                'At least 3 matches and a positive average are required. N/A means there is not enough eligible data. This is an Infernos metric, not an official CricHeroes rating.'
              ),
            ]
          )
        ),
        actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Got it'))],
      )
    );
  }
  String initials(String name) => name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).take(
    2
  ).map((s) => String.fromCharCode(s.runes.first).toUpperCase()).join();
  Widget analyticsAvatar(String name, Color color, {double radius = 21}) => CircleAvatar(
    radius: radius,
    backgroundColor: color.withValues(alpha: .14),
    child: Text(
      initials(name),
      style: TextStyle(color: color, fontSize: radius * .7, fontWeight: FontWeight.w800)
    )
  );
  Widget pill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20)
    ),
    child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
  );
  Widget analyticsSection(String eyebrow, String title, String subtitle, ThemeData theme) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
            fontSize: 11,
            letterSpacing: 2
          )
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
            height: 1.12
          )
        ),
        const SizedBox(height: 6),
        Text(subtitle, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
      ]
    ),
  );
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
    final theme = analyticsTheme(Theme.of(context).brightness);
    final colors = theme.colorScheme;
    final leftColor = colors.brightness == Brightness.dark ? orange : const Color(0xffb84312);
    final rightColor = colors.brightness == Brightness.dark ? const Color(0xff9cb8db) : const Color(
      0xff42678e
    );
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
                items: names.map(
                  (name) => DropdownMenuItem<String>(
                    value: name,
                    child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  )
                ).toList(),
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
          analyticsAvatar(p['name'] as String, color, radius: 30),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Text(
                p['name'] as String,
                textAlign: TextAlign.center,
                softWrap: true,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)
              )
            ),
          ),
          const SizedBox(height: 4),
          pill('MVP Rank #${p['rank']}', color),
        ],
      );
    }
    Widget bar(num? value, double scale, Color color, bool left) {
      final fraction = value == null || scale <= 0 ? 0.0 : (value.abs() / scale).clamp(0.0, 1.0).toDouble(
      );
      return ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 12,
          color: colors.onSurface.withValues(alpha: 0.10),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => FractionallySizedBox(
              alignment: left ? Alignment.centerRight : Alignment.centerLeft,
              widthFactor: value,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [color.withValues(alpha: .65), color]),
                  borderRadius: BorderRadius.circular(7)
                )
              ),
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
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: score(l, leftColor, leftWins, TextAlign.left)),
                const SizedBox(width: 8),
                Expanded(child: score(r, rightColor, rightWins, TextAlign.right)),
              ]
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: bar(l, scale, leftColor, true)),
                const SizedBox(width: 8),
                Expanded(child: bar(r, scale, rightColor, false)),
              ]
            ),
            if ((l ?? 0) < 0 || (r ?? 0) < 0) Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Bar length shows absolute points; signs are shown above.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
              )
            ),
          ],
        ),
      );
    }
    return Theme(
      data: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          analyticsSection(
            'PLAYER ANALYTICS  /  HEAD TO HEAD',
            'Player Face Off',
            'Compare performances across every category.',
            theme
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: selector('Player 1', a, (v) => setState(() => compareA = v))),
              const SizedBox(width: 10),
              Expanded(child: selector('Player 2', b, (v) => setState(() => compareB = v))),
            ]
          ),
          if (a == b) const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Choose different players for a useful comparison.'),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: identity(x, leftColor)),
                      Padding(
                        padding: const EdgeInsets.only(top: 14, left: 5, right: 5),
                        child: Text(
                          'VS',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.bold
                          )
                        )
                      ),
                      Expanded(child: identity(y, rightColor)),
                    ]
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  for (final (label, l, r) in metrics) ...[
                    metric(label, l, r),
                    if (label != metrics.last.$1) const Divider(height: 1)
                  ],
                ]
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Bars use a shared scale for each metric. Bold scores indicate the higher value. Consistency requires at least 3 matches and a positive average.',
            style: theme.textTheme.bodySmall
          ),
          TextButton.icon(
            onPressed: explainConsistency,
            icon: const Icon(Icons.info_outline),
            label: const Text('How consistency works')
          ),
        ],
      )
    );
  }
  @override void initState(){
    super.initState();
    startupLimit=Timer(const Duration(milliseconds:1800),finishStartup);
    start();
  }
  @override void dispose(){
    startupLimit?.cancel();
    searchController.dispose();
    super.dispose();
  }
  String fmt(dynamic x)=>x is num?x.toStringAsFixed(x%1==0?0:2):'$x';
  void toast(String s){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  }
  Future<bool> confirm(String text) async=>await showDialog<bool>(
    context:context,
    builder:(c)=>AlertDialog(
      title:const Text('Confirm'),
      content:Text(text),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm'))
      ]
    )
  )??false;
  Future<void> login() async {
    final u=TextEditingController(text:'admin'),p=TextEditingController();
    final ok=await showDialog<bool>(
      context:context,
      builder:(c)=>AlertDialog(
        title:const Text('Admin sign in'),
        content:Column(
          mainAxisSize:MainAxisSize.min,
          children:[
            TextField(controller:u,decoration:const InputDecoration(labelText:'Username')),
            TextField(
              controller:p,
              obscureText:true,
              decoration:const InputDecoration(labelText:'Password')
            )
          ]
        ),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Sign in'))
        ]
      )
    );
    final user=u.text,pass=p.text;
    u.dispose();
    p.dispose();
    if(ok==true)await run(
      ()async{
        final result=await send('POST','auth/login',{'username':user,'password':pass});
        if(mounted)setState(()=>token=result['token']);
        toast('Signed in');
        await refresh();
        await loadAdmin();
      }
    );
  }
  String newMatchId(){
    // Random 128-bit value; no shared counter, so simultaneous devices cannot reuse a sequence.
    final rng=math.Random.secure();
    final hex=List.generate(16,(_)=>rng.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
    return 'INF-2027-${DateTime.now().millisecondsSinceEpoch}-$hex';
  }
  Future<void> upload([Map? old]) async {
    final mid=(old?['id'] as String?) ?? newMatchId();
    final current=DateTime.now();
    DateTime? date=DateTime.tryParse('${old?['date']??''}');
    String? dateError;
    final opp=TextEditingController(text:old?['opponent']?.toString()??'');
    final form=GlobalKey<FormState>();
    final ok=await showDialog<bool>(
      context:context,
      builder:(c)=>StatefulBuilder(
        builder:(c,update)=>AlertDialog(
          icon:Icon(old==null?Icons.upload_file:Icons.edit_calendar),
          title:Text(old==null?'New match':'Replace match'),
          content:SizedBox(
            width:480,
            child:SingleChildScrollView(
              child:Form(
                key:form,
                child:Column(
                  crossAxisAlignment:CrossAxisAlignment.stretch,
                  mainAxisSize:MainAxisSize.min,
                  children:[
                    const Text(
                      '1 / 3  •  Match details',
                      style:TextStyle(fontWeight:FontWeight.bold)
                    ),
                    const SizedBox(height:12),
                    const Text('Match date (used for season history)'),
                    const SizedBox(height:12),
                    OutlinedButton.icon(
                      onPressed:()async{
                        final picked=await showDatePicker(
                          context:c,
                          initialDate:date??(current.year==2027?current:DateTime(2027,1,1)),
                          firstDate:DateTime(2027,1,1),
                          lastDate:DateTime(2027,12,31)
                        );
                        if(picked!=null&&c.mounted)update(
                          (){
                            date=picked;
                            dateError=null;
                          }
                        );
                      },
                      icon:const Icon(Icons.calendar_today),
                      label:Text(date==null?'Select match date':dayLabel(date!.toIso8601String()))
                    ),
                    if(dateError!=null)Text(
                      dateError!,
                      style:TextStyle(color:Theme.of(c).colorScheme.error)
                    ),
                    const SizedBox(height:12),
                    TextFormField(
                      controller:opp,
                      maxLength:150,
                      decoration:const InputDecoration(
                        labelText:'Opponent',
                        prefixIcon:Icon(Icons.groups)
                      ),
                      validator:(v)=>v==null||v.trim().isEmpty?'Enter opponent name':null
                    ),
                    const Text('2 / 3  •  Choose your .xlsx file next.'),
                  ]
                )
              )
            )
          ),
          actions:[
            TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
            FilledButton.icon(
              onPressed:(){
                final valid=form.currentState?.validate()==true;
                if(date==null){
                  update(()=>dateError='Select the date the match was played');
                  return;
                }
                if(valid)Navigator.pop(c,true);
              },
              icon:const Icon(Icons.attach_file),
              label:const Text('Choose Excel')
            )
          ],
        )
      )
    );
    final opponent=opp.text.trim();
    opp.dispose();
    if(ok!=true||!mounted)return;
    final d=date!.toIso8601String().substring(0,10);
    if(old==null&&matches.any((g)=>g['date']==d&&norm('${g['opponent']}')==norm(opponent))){
      if(
        !await confirm('A match against $opponent already exists on $d. Is this a different match?')
      )return;
    }
    await run(
      ()async{
        final selected=await FilePicker.platform.pickFiles(
          type:FileType.custom,
          allowedExtensions:['xlsx'],
          withData:true
        );
        if(selected==null)return;
        final f=selected.files.single;
        if(f.bytes==null)throw Exception('File could not be read. Choose it again.');
        final req=http.MultipartRequest('POST',Uri.parse('$base/api/admin/preview'));
        req.headers['Authorization']='Bearer $token';
        req.fields.addAll({'id':mid,'date':d,'opponent':opponent});
        req.files.add(http.MultipartFile.fromBytes('file',f.bytes!,filename:f.name));
        final game=await read(
          await http.Response.fromStream(await req.send().timeout(const Duration(seconds:120)))
        );
        if(!mounted)return;
        final approved=await showDialog<bool>(
          context:context,
          builder:(c)=>AlertDialog(
            icon:const Icon(Icons.fact_check),
            title:const Text('Review & publish'),
            content:SizedBox(
              width:540,
              child:SingleChildScrollView(
                child:Column(
                  crossAxisAlignment:CrossAxisAlignment.stretch,
                  children:[
                    const Text('3 / 3  •  Verify player scores'),
                    const SizedBox(height:12),
                    Text('vs ${game['opponent']}',style:Theme.of(c).textTheme.titleLarge),
                    Text('${dayLabel(game['date'])}  •  ${(game['scores'] as List).length} players'),
                    Text(f.name),
                    scoreTable(game['scores']),
                    const Text('Publishing will immediately update the season leaderboard.'),
                  ]
                )
              )
            ),
            actions:[
              TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
              FilledButton.icon(
                onPressed:()=>Navigator.pop(c,true),
                icon:const Icon(Icons.check),
                label:const Text('Publish match')
              )
            ],
          )
        );
        if(approved!=true)return;
        await send(
          old==null?'POST':'PUT',
          old==null?'admin/matches':'admin/matches/${old['id']}',
          game
        );
        await refresh();
        await loadAdmin();
        toast('Match saved. Rankings updated.');
      }
    );
  }
  Widget scoreTable(List rows){
    final ordered=orderByCategory(rows,'mvp');
    final positions=competitionRanks(ordered,'mvp');
    return SingleChildScrollView(
      scrollDirection:Axis.horizontal,
      child:DataTable(
        columnSpacing:16,
        sortColumnIndex:2,
        sortAscending:false,
        columns:[
          const DataColumn(label:Text('Rank'),numeric:true),
          const DataColumn(label:Text('Name')),
          for(final k in ['mvp','batting','bowling','fielding'])DataColumn(
            numeric:true,
            label:Row(
              children:[ Icon(metricIcon(k),size:16),const SizedBox(width:5),Text(metricLabel(k)), ]
            )
          )
        ],
        rows:ordered.map(
          (p)=>DataRow(
            cells:[
              DataCell(Text('${positions[norm(p['name'])]}')),
              DataCell(Text('${p['name']}')),
              for(final k in ['mvp','batting','bowling','fielding']) DataCell(
                Text(fmt(p[k]),style:k=='mvp'?const TextStyle(fontWeight:FontWeight.w800):null)
              ),
            ]
          )
        ).toList(),
      )
    );
  }
  Future<void> file(String path,String name) async {
    await run(
      ()async{
        final r=await http.get(Uri.parse('$base/api/$path'),headers:headers).timeout(
          const Duration(seconds:90)
        );
        if(r.statusCode>=400){
          await read(r);
          return;
        }
        if(kIsWeb){
          downloadBytes(r.bodyBytes,name);
        }else{
          await Share.shareXFiles(
            [
              XFile.fromData(
                r.bodyBytes,
                mimeType:name.endsWith('json')?'application/json':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                name:name
              )
            ],
            fileNameOverrides:[name],
            sharePositionOrigin:const Rect.fromLTWH(10,10,100,100)
          );
        }
      }
    );
  }
  Future<void> restore() async {
    if(
      !await confirm(
        'Restore replaces ALL current match records. Download a backup first. Continue?'
      )
    )return;
    await run(
      ()async{
        final f=await FilePicker.platform.pickFiles(
          type:FileType.custom,
          allowedExtensions:['json'],
          withData:true
        );
        if(f==null)return;
        final data=jsonDecode(utf8.decode(f.files.single.bytes!));
        if(
          !await confirm('Replace existing records with ${data['matches'].length} backup matches?')
        )return;
        await send('POST','admin/restore',data);
        await refresh();
        await loadAdmin();
        toast('Backup restored');
      }
    );
  }
  Future<void> player(Map p) async {
    final profileTheme = analyticsTheme(Theme.of(context).brightness);
    final accent = profileTheme.colorScheme.primary;
    final muted = profileTheme.colorScheme.onSurfaceVariant;
    final h = history(p['name']);
    if(h.isEmpty) return;
    final recent = h.reversed.take(5).toList();
    final c = consistency(h);
    await showDialog(
      context: context,
      builder: (dialogContext) => Theme(
        data: analyticsTheme(Theme.of(dialogContext).brightness),
        child: AlertDialog(
          title: Row(
            children: [
              analyticsAvatar(p['name'], accent, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['name'],
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22)
                    ),
                    Text(
                      'MVP Rank #${p['rank']} • ${p['matchesPlayed']} matches',
                      style: TextStyle(color: muted, fontSize: 12)
                    )
                  ]
                )
              )
            ]
          ),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL MVP',
                          style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700)
                        ),
                        Text(
                          fmt(p['mvp']),
                          style: TextStyle(color: accent, fontSize: 36, fontWeight: FontWeight.w900)
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            pill('Avg ${fmt(mean(h))}', accent),
                            pill('Best ${fmt(h.map<num>((x)=>x['mvp']).reduce(math.max))}', accent),
                            pill('Consistency ${c==null?'N/A':fmt(c)}', muted)
                          ]
                        )
                      ]
                    )
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Category points',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for(final k in ['batting','bowling','fielding']) pill(
                        '${k[0].toUpperCase()}${k.substring(1)} ${fmt(p[k])}',
                        accent
                      )
                    ]
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Recent form · latest first',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for(final x in recent) pill(fmt(x['mvp']), accent)]
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'MVP progression',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)
                  ),
                  Text(
                    'Points per match · oldest to newest',
                    style: TextStyle(color: muted, fontSize: 12)
                  ),
                  const SizedBox(height: 12),
                  panel(
                    SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: Trend(
                          h.map<double>((x)=>(x['mvp'] as num).toDouble()).toList(),
                          Theme.of(dialogContext).colorScheme.onSurface
                        )
                      )
                    )
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Match-by-match history',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)
                  ),
                  const SizedBox(height: 8),
                  for(final x in h.reversed) Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: panel(
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'vs ${x['opponent']}',
                                  style: const TextStyle(fontWeight: FontWeight.w800)
                                ),
                                Text(
                                  dayLabel(x['date']),
                                  style: TextStyle(color: muted, fontSize: 12)
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Bat ${fmt(x['batting'])} • Bowl ${fmt(x['bowling'])} • Field ${fmt(x['fielding'])}',
                                  style: TextStyle(color: muted, fontSize: 12)
                                )
                              ]
                            )
                          ),
                          const SizedBox(width: 8),
                          Text(
                            fmt(x['mvp']),
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w900,
                              fontSize: 18
                            )
                          )
                        ]
                      ),
                      padding: const EdgeInsets.all(12)
                    )
                  ),
                  TextButton.icon(
                    onPressed: explainConsistency,
                    icon: const Icon(Icons.info_outline),
                    label: const Text('What is consistency?')
                  ),
                  if(c == null) Text(
                    'Consistency requires at least 3 matches and a positive average.',
                    style: TextStyle(color: muted, fontSize: 12)
                  ),
                ]
              )
            )
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))
          ],
        )
      )
    );
  }
  Widget leaderboard(){
    final all=orderByCategory(ranks,sort);
    final positions=competitionRanks(all,sort);
    final previous=previousCategoryRanks(sort);
    final ordered=all.where((p)=>norm('${p['name']}').contains(norm(search))).toList();
    int position(Map p)=>positions[norm(p['name'])]!;
    String move(Map p)=>movement(p,position(p),previous);
    final top=ranks.isEmpty?null:ranks.first as Map;
    final scheme=Theme.of(context).colorScheme;
    final cards=compactCards??(MediaQuery.sizeOf(context).width<650);
    return Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,
      children:[
        Container(
          padding:const EdgeInsets.all(19),
          decoration:BoxDecoration(
            borderRadius:BorderRadius.circular(24),
            gradient:const LinearGradient(
              colors:[Color(0xff441d14),Color(0xff1a171c)],
              begin:Alignment.topLeft,
              end:Alignment.bottomRight
            )
          ),
          child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,
            children:[
              Row(
                children:[
                  logo(size:72),
                  const SizedBox(width:13),
                  const Expanded(
                    child:Column(
                      crossAxisAlignment:CrossAxisAlignment.start,
                      children:[
                        Text(
                          'SEASON 2027',
                          style:TextStyle(
                            color:gold,
                            fontSize:11,
                            letterSpacing:2,
                            fontWeight:FontWeight.bold
                          )
                        ),
                        Text(
                          'Play with fire.',
                          style:TextStyle(
                            color:Colors.white,
                            fontFamily:arenaDisplay,
                            fontSize:25,
                            fontWeight:FontWeight.w700,
                            letterSpacing:-.65,
                            shadows:[
                              Shadow(color:Color(0xff482114),offset:Offset(0,2),blurRadius:1),
                              Shadow(color:Color(0x66ff7934),blurRadius:12)
                            ]
                          )
                        ),
                        Text(
                          'Infernos Cricket Team',
                          style:TextStyle(color:Colors.white70,fontSize:10,letterSpacing:1.2)
                        ),
                      ]
                    )
                  )
                ]
              ),
              const SizedBox(height:18),
              Row(
                children:[
                  const Icon(Icons.calendar_today,size:16,color:Colors.white70),
                  const SizedBox(width:5),
                  Text('${matches.length} matches',style:const TextStyle(color:Colors.white)),
                  const SizedBox(width:18),
                  const Icon(Icons.groups,size:18,color:Colors.white70),
                  const SizedBox(width:5),
                  Text('${ranks.length} players',style:const TextStyle(color:Colors.white))
                ]
              ),
            ]
          )
        ),
        if(top!=null)...[
          const SizedBox(height:10),
          SizedBox(width:double.infinity,child:currentMvpCard(top)),
        ],
        section('Category leaders','Season performance by discipline.'),
        leaderCards(),
        section('Leaderboard','Tap a player for their performance profile.',icon:Icons.leaderboard),
        TextField(
          controller:searchController,
          onChanged:(v)=>setState(()=>search=v),
          decoration:InputDecoration(
            hintText:'Find a player',
            prefixIcon:const Icon(Icons.search),
            suffixIcon:search.isEmpty?null:IconButton(
              tooltip:'Clear search',
              onPressed:(){
                searchController.clear();
                setState(()=>search='');
              },
              icon:const Icon(Icons.close)
            )
          )
        ),
        const SizedBox(height:8),
        // Four equal-width controls; labels scale down on even the narrowest screens.
        Container(
          padding:const EdgeInsets.all(3),
          decoration:BoxDecoration(
            color:scheme.surfaceContainerHighest,
            borderRadius:BorderRadius.circular(13)
          ),
          child:Row(
            children:[
              for(final k in ['mvp','batting','bowling','fielding']) Expanded(
                child:Padding(
                  padding:const EdgeInsets.symmetric(horizontal:1),
                  child:Semantics(
                    button:true,
                    selected:sort==k,
                    child:Material(
                      color:sort==k?scheme.primaryContainer:Colors.transparent,
                      borderRadius:BorderRadius.circular(10),
                      child:InkWell(
                        borderRadius:BorderRadius.circular(10),
                        onTap:()=>setState(()=>sort=k),
                        child:SizedBox(
                          height:44,
                          child:Padding(
                            padding:const EdgeInsets.symmetric(horizontal:4),
                            child:Center(
                              child:FittedBox(
                                fit:BoxFit.scaleDown,
                                child:Text(
                                  shortCategory(k),
                                  style:TextStyle(
                                    fontWeight:sort==k?FontWeight.w800:FontWeight.w600,
                                    fontSize:13,
                                    color:sort==k?scheme.onPrimaryContainer:scheme.onSurface
                                  )
                                )
                              )
                            )
                          )
                        ),
                      ),
                    )
                  ),
                )
              ),
            ]
          ),
        ),
        Row(
          mainAxisAlignment:MainAxisAlignment.end,
          children:[
            IconButton(
              tooltip:cards?'Show table':'Show player cards',
              onPressed:()=>setState(()=>compactCards=!cards),
              icon:Icon(cards?Icons.table_rows:Icons.view_agenda)
            ),
            IconButton(
              tooltip:'What is consistency?',
              onPressed:explainConsistency,
              icon:const Icon(Icons.info_outline)
            ),
          ]
        ),
        if(ordered.isEmpty)panel(
          Text(
            ranks.isEmpty?'No matches yet. The admin can upload the first match.':'No players match your search.'
          )
        ),
        if(cards) ...[ for(final p in ordered) playerCard(p,position(p),move(p)), ] else if(
          ordered.isNotEmpty
        ) panel(
          SingleChildScrollView(
            scrollDirection:Axis.horizontal,
            child:DataTable(
              columnSpacing:15,
              headingRowColor:WidgetStatePropertyAll(scheme.surfaceContainerHighest),
              columns:[
                for(
                  final h in [
                    'Rank',
                    'Move',
                    'Name',
                    'MP',
                    'MVP',
                    'Avg',
                    'Consistency',
                    'Bat',
                    'Bowl',
                    'Field',
                    'Recent form · latest first'
                  ]
                )DataColumn(
                  label:Row(
                    children:[
                      if(h=='Bat'||h=='Bowl'||h=='Field')... [
                        Icon(metricIcon(h=='Bat'?'batting':h=='Bowl'?'bowling':'fielding'),size:16),
                        const SizedBox(width:4)
                      ],
                      Text(h),
                    ]
                  )
                )
              ],
              rows:ordered.map(
                (p)=>DataRow(
                  cells:[
                    DataCell(Text('${position(p)}')),
                    DataCell(
                      Text(
                        move(p),
                        style:TextStyle(
                          color:move(p).startsWith('↑')?Colors.green:move(p).startsWith('↓')?Colors.red:null
                        )
                      )
                    ),
                    DataCell(
                      Text(
                        p['name'],
                        style:TextStyle(color:scheme.primary,fontWeight:FontWeight.bold)
                      ),
                      onTap:()=>player(p)
                    ),
                    DataCell(Text(fmt(p['matchesPlayed']))),
                    DataCell(Text(fmt(p['mvp']),style:const TextStyle(fontWeight:FontWeight.w900))),
                    DataCell(Text(fmt(mean(history(p['name']))))),
                    DataCell(
                      Text(
                        consistency(history(p['name']))==null?'N/A':fmt(
                          consistency(history(p['name']))
                        )
                      ),
                      onTap:explainConsistency
                    ),
                    for(final k in ['batting','bowling','fielding'])DataCell(Text(fmt(p[k]))),
                    DataCell(
                      history(p['name']).isEmpty ? const Text('—') : Row(
                        mainAxisSize:MainAxisSize.min,
                        children:[
                          for(final item in history(p['name']).reversed.take(5)) Padding(
                            padding:const EdgeInsets.only(right:6),
                            child:pill(fmt(item['mvp']),scheme.primary)
                          )
                        ]
                      )
                    ),
                  ]
                )
              ).toList(),
            )
          ),
          padding:EdgeInsets.zero
        ),
        const SizedBox(height:8),
        Text(
          'Rank and movement: ${shortCategory(sort)}. Equal scores share a rank; the next rank skips tied positions.',
          style:const TextStyle(fontSize:12)
        ),
      ]
    );
  }
  Widget playerCard(Map p,int position,String move){
    final h=history(p['name']), c=consistency(h);
    final scheme=Theme.of(context).colorScheme;
    return panel(
      InkWell(
        onTap:()=>player(p),
        child:Column(
          children:[
            Row(
              children:[
                SizedBox(
                  width:33,
                  child:Column(
                    children:[
                      Text(
                        '#$position',
                        style:const TextStyle(fontWeight:FontWeight.w900,fontSize:17)
                      ),
                      Text(
                        move,
                        style:TextStyle(
                          fontSize:11,
                          color:move.startsWith('↑')?Colors.green:move.startsWith('↓')?Colors.red:null
                        )
                      )
                    ]
                  )
                ),
                const SizedBox(width:8),
                avatar(p['name']),
                const SizedBox(width:10),
                Expanded(
                  child:Column(
                    crossAxisAlignment:CrossAxisAlignment.start,
                    children:[
                      Text(p['name'],style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),
                      Text(
                        '${p['matchesPlayed']} played • Avg ${fmt(mean(h))}',
                        style:Theme.of(context).textTheme.bodySmall
                      ),
                    ]
                  )
                ),
                Column(
                  crossAxisAlignment:CrossAxisAlignment.end,
                  children:[
                    Text(
                      fmt(p[sort]),
                      style:TextStyle(
                        color:scheme.primary,
                        fontFamily:arenaDisplay,
                        fontWeight:FontWeight.w700,
                        fontSize:23,
                        letterSpacing:-.6,
                        fontFeatures:const [FontFeature.tabularFigures()]
                      )
                    ),
                    Text(shortCategory(sort).toUpperCase(),style:const TextStyle(fontSize:10))
                  ]
                ),
                const Icon(Icons.chevron_right,size:17)
              ]
            ),
            const Divider(),
            Wrap(
              spacing:6,
              runSpacing:0,
              children:[
                for(final k in ['mvp','batting','bowling','fielding'])if(k!=sort)metricChip(k,p[k]),
                metricChip('consistency',c==null?'N/A':fmt(c))
              ]
            ),
            const SizedBox(height:10),
            Align(
              alignment:Alignment.centerLeft,
              child:Text('Recent form · latest first',style:Theme.of(context).textTheme.labelMedium)
            ),
            const SizedBox(height:6),
            Align(
              alignment:Alignment.centerLeft,
              child:h.isEmpty?const Text('—'):Wrap(
                spacing:6,
                runSpacing:6,
                children:[
                  for(final item in h.reversed.take(5))pill(fmt(item['mvp']),scheme.primary)
                ]
              )
            ),
          ]
        )
      )
    );
  }
  Widget games(){
    final recent=matches.cast<Map>().toList()..sort(
      (a,b)=>('${b['date']} ${b['id']}').compareTo('${a['date']} ${a['id']}')
    );
    return Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,
      children:[
        const Text('Match history',style:TextStyle(fontSize:28,fontWeight:FontWeight.bold)),
        if(recent.isEmpty)...[
          Text(
            busy?'Loading matches…':(error!=null||stale)?'Unable to load matches.':'No matches yet.'
          ),
          if(!busy&&(error!=null||stale))OutlinedButton.icon(
            onPressed:()=>run(refresh),
            icon:const Icon(Icons.refresh),
            label:const Text('Retry')
          ),
        ],
        for(final g in recent)Card(
          key:ValueKey('match-${g['id']}'),
          child:ExpansionTile(
            title:Text('vs ${g['opponent']}'),
            subtitle:Text('Played on ${dayLabel(g['date'])}'),
            children:[
              if(g['scores'] is List)scoreTable(g['scores'])else const Padding(
                padding:EdgeInsets.all(12),
                child:Text('Match scores unavailable. Refresh to try again.')
              ),
              if(token!=null)Wrap(
                alignment:WrapAlignment.end,
                children:[
                  TextButton(onPressed:busy?null:()=>upload(g),child:const Text('Replace Excel')),
                  TextButton(
                    onPressed:busy?null:()async{
                      if(
                        await confirm(
                          'Delete the match against ${g['opponent']} and recalculate rankings?'
                        )
                      ){
                        await run(
                          ()async{
                            await send('DELETE','admin/matches/${g['id']}');
                            await refresh();
                            await loadAdmin();
                            toast('Match deleted. Undo from Admin.');
                          }
                        );
                      }
                    },
                    child:const Text('Delete')
                  ),
                ]
              ),
            ],
          )
        ),
      ]
    );
  }
  Widget adminAction(String title,String subtitle,IconData icon,VoidCallback? action)=>ListTile(
    leading:Icon(icon,color:Theme.of(context).colorScheme.primary),
    title:Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),
    subtitle:Text(subtitle),
    trailing:const Icon(Icons.chevron_right),
    onTap:action,
  );
  Widget admin()=>Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,
    children:[
      section(
        'Admin control room',
        'Manage match results, backups and team updates.',
        icon:Icons.admin_panel_settings
      ),
      if(token==null)panel(
        Column(
          children:[
            logo(size:82),
            const SizedBox(height:12),
            const Text('Authorized administrators only',style:TextStyle(fontWeight:FontWeight.bold)),
            const SizedBox(height:12),
            FilledButton.icon(
              onPressed:busy?null:login,
              icon:const Icon(Icons.lock_open),
              label:const Text('Admin sign in')
            ),
          ]
        )
      ) else ...[
        panel(
          Row(
            children:[
              logo(size:52),
              const SizedBox(width:12),
              Expanded(
                child:Column(
                  crossAxisAlignment:CrossAxisAlignment.start,
                  children:[
                    const Text('Admin session active',style:TextStyle(fontWeight:FontWeight.w800)),
                    Text('${matches.length} matches • ${ranks.length} players'),
                  ]
                )
              ),
              IconButton(
                tooltip:'Sign out',
                onPressed:busy?null:()=>setState(
                  (){
                    token=null;
                    deleted=[];
                    activity=[];
                  }
                ),
                icon:const Icon(Icons.logout)
              )
            ]
          )
        ),
        const SizedBox(height:8),
        FilledButton.icon(
          onPressed:busy?null:()=>upload(),
          icon:const Icon(Icons.add),
          label:const Text('Upload new match')
        ),
        section('Match operations','Add or correct results without editing the database.'),
        panel(
          Column(
            children:[
              adminAction(
                'Match history',
                'Review, replace or delete existing matches',
                Icons.sports_cricket,
                ()=>setState(()=>tab=1)
              ),
              const Divider(height:1),
              adminAction(
                'Publish public rankings',
                'Sync the Cloudflare cache now; use once after setup or to retry',
                Icons.cloud_upload,
                busy?null:()=>run(
                  ()async{
                    await send('POST','admin/cache/publish');
                    await refresh();
                    toast('Public rankings published. Allow time for regional caches to update.');
                  }
                )
              ),
              const Divider(height:1),
              adminAction(
                'Download Excel template',
                'Fixed five-column format',
                Icons.description,
                busy?null:()=>file('template','Match_MVP_Template.xlsx')
              ),
            ]
          ),
          padding:const EdgeInsets.symmetric(vertical:4)
        ),
        section('Data protection','Keep a safe copy of active match data.'),
        panel(
          Column(
            children:[
              adminAction(
                'Download full backup',
                'Save active matches as JSON',
                Icons.cloud_download,
                busy?null:()=>file('admin/backup','Infernos_backup.json')
              ),
              const Divider(height:1),
              adminAction(
                'Restore backup',
                'Replaces active match records; confirmation required',
                Icons.restore,
                busy?null:restore
              ),
            ]
          ),
          padding:const EdgeInsets.symmetric(vertical:4)
        ),
        section('Recycle bin','${deleted.length} deleted matches available to undo.'),
        panel(
          Column(
            children:[
              if(deleted.isEmpty)const ListTile(
                leading:Icon(Icons.check_circle_outline),
                title:Text('Recycle bin is empty')
              ),
              for(final d in deleted)ListTile(
                leading:const Icon(Icons.delete_outline),
                title:Text(d['id']),
                subtitle:Text('${d['deleted_at']}'),
                trailing:TextButton.icon(
                  onPressed:busy?null:()async{
                    if(await confirm('Restore ${d['id']}?'))await run(
                      ()async{
                        await send('POST','admin/matches/${d['id']}/undo');
                        await refresh();
                        await loadAdmin();
                        toast('Match restored');
                      }
                    );
                  },
                  icon:const Icon(Icons.undo),
                  label:const Text('Undo')
                )
              ),
            ]
          ),
          padding:const EdgeInsets.symmetric(vertical:4)
        ),
        section('Notifications & audit','Monitor administration activity.'),
        panel(
          Column(
            children:[
              adminAction(
                'Send test notification',
                'Check opted-in device alerts',
                Icons.notifications_active,
                busy?null:()=>run(
                  ()async{
                    await send('POST','admin/push/test');
                    toast('Test notification queued');
                  }
                )
              ),
              const Divider(height:1),
              adminAction(
                'Refresh admin history',
                'Reload recycle bin and audit records',
                Icons.refresh,
                busy?null:()=>run(loadAdmin)
              ),
              const Divider(height:1),
              ExpansionTile(
                leading:const Icon(Icons.history),
                title:Text('Activity history (${activity.length})'),
                subtitle:const Text('Latest 200 operations'),
                children:[
                  if(activity.isEmpty)const ListTile(title:Text('No recorded activity yet.')),
                  for(final a in activity)ListTile(
                    leading:const Icon(Icons.receipt_long),
                    title:Text('${a['action']} ${a['match_id']??''}'),
                    subtitle:Text('${a['actor']} • ${a['occurred_at']}')
                  ),
                ]
              ),
            ]
          ),
          padding:const EdgeInsets.symmetric(vertical:4)
        ),
      ],
    ]
  );
  Future<void> settings() async {
    Future<String> status=appStatus();
    bool changing=false;
    String? notice;
    await showModalBottomSheet<void>(
      context:context,
      isScrollControlled:true,
      showDragHandle:true,
      builder:(c)=>StatefulBuilder(
        builder:(c,update)=>SafeArea(
          child:Padding(
            padding:const EdgeInsets.fromLTRB(16,0,16,20),
            child:SingleChildScrollView(
              child:Column(
                mainAxisSize:MainAxisSize.min,
                crossAxisAlignment:CrossAxisAlignment.stretch,
                children:[
                  Row(
                    children:[
                      logo(size:46),
                      const SizedBox(width:10),
                      const Expanded(
                        child:Text(
                          'App preferences',
                          style:TextStyle(fontSize:22,fontWeight:FontWeight.w800)
                        )
                      )
                    ]
                  ),
                  SwitchListTile(
                    contentPadding:EdgeInsets.zero,
                    secondary:const Icon(Icons.brightness_6),
                    title:const Text('Light theme'),
                    value:themeMode.value==ThemeMode.light,
                    onChanged:(v)async{
                      themeMode.value=v?ThemeMode.light:ThemeMode.dark;
                      update((){});
                      final prefs=await SharedPreferences.getInstance();
                      await prefs.setBool('light',v);
                    }
                  ),
                  if(kIsWeb)FutureBuilder<String>(
                    future:status,
                    builder:(c,snapshot){
                      if(snapshot.connectionState!=ConnectionState.done)return const LinearProgressIndicator(
                      );
                      if(snapshot.hasError||snapshot.data==null)return const Text(
                        'Device settings unavailable. Reopen the app preferences.'
                      );
                      final state=jsonDecode(snapshot.data!) as Map;
                      final installed=state['installed']==true,canInstall=state['canInstall']==true,ios=state[
                        'ios'
                      ]==true;
                      final alerts=state['alerts'] as String? ?? 'unsupported';
                      Future<void> change(Future<String> Function() action)async{
                        update(()=>changing=true);
                        try{
                          final message=await action();
                          if(c.mounted)update(
                            (){
                              notice=message;
                              status=appStatus();
                            }
                          );
                        } catch(e){
                          if(c.mounted)update(()=>notice='$e');
                        } finally{
                          if(c.mounted)update(()=>changing=false);
                        }
                      }
                      return Column(
                        crossAxisAlignment:CrossAxisAlignment.stretch,
                        children:[
                          if(!installed&&canInstall)ListTile(
                            contentPadding:EdgeInsets.zero,
                            leading:const Icon(Icons.install_mobile),
                            title:const Text('Install Infernos'),
                            subtitle:const Text('Add to your home screen'),
                            trailing:const Icon(Icons.chevron_right),
                            onTap:changing?null:()=>change(installApp)
                          ),
                          if(!installed&&!canInstall&&ios)const ListTile(
                            contentPadding:EdgeInsets.zero,
                            leading:Icon(Icons.ios_share),
                            title:Text('Add to Home Screen'),
                            subtitle:Text('In Safari: Share → Add to Home Screen.')
                          ),
                          if(!installed&&!canInstall&&!ios)const ListTile(
                            contentPadding:EdgeInsets.zero,
                            leading:Icon(Icons.info_outline),
                            title:Text('App installation'),
                            subtitle:Text('If available, install from your browser menu.')
                          ),
                          if(installed)const ListTile(
                            contentPadding:EdgeInsets.zero,
                            leading:Icon(Icons.check_circle_outline),
                            title:Text('Installed app')
                          ),
                          if(alerts=='on'||alerts=='off')SwitchListTile(
                            contentPadding:EdgeInsets.zero,
                            secondary:const Icon(Icons.notifications_none),
                            title:const Text('Match alerts'),
                            subtitle:Text(
                              alerts=='on'?'Enabled on this device':'Notify me when rankings change'
                            ),
                            value:alerts=='on',
                            onChanged:changing?null:(v)=>change(()=>notifications(base,v))
                          ),
                          if(alerts=='blocked')const ListTile(
                            contentPadding:EdgeInsets.zero,
                            leading:Icon(Icons.notifications_off),
                            title:Text('Alerts blocked'),
                            subtitle:Text('Allow notifications in your browser or device settings.')
                          ),
                          if(alerts=='unsupported')const ListTile(
                            contentPadding:EdgeInsets.zero,
                            leading:Icon(Icons.notifications_off),
                            title:Text('Alerts unavailable'),
                            subtitle:Text(
                              'Use a supported browser; on iPhone install the app first.'
                            )
                          ),
                          if(changing)const LinearProgressIndicator(),
                          if(notice!=null)Padding(
                            padding:const EdgeInsets.all(8),
                            child:Text(notice!)
                          ),
                        ]
                      );
                    }
                  ),
                  const Divider(),
                  const Text('Infernos MVP Arena • 2.1',textAlign:TextAlign.center),
                  TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Close')),
                ]
              )
            ),
          )
        )
      )
    );
  }
  @override Widget build(BuildContext context)=>Stack(
    fit:StackFit.expand,
    children:[
      Scaffold(
        appBar:AppBar(
          toolbarHeight:72,
          title:Row(
            children:[
              logo(size:52),
              const SizedBox(width:9),
              const Expanded(
                child:Column(
                  crossAxisAlignment:CrossAxisAlignment.start,
                  children:[
                    FittedBox(
                      fit:BoxFit.scaleDown,
                      child:Text(
                        'Infernos Cricket Team',
                        style:TextStyle(fontFamily:arenaSans,fontWeight:FontWeight.w800,fontSize:19)
                      )
                    ),
                    Text(
                      'MVP ARENA',
                      style:TextStyle(
                        fontFamily:arenaSans,
                        fontWeight:FontWeight.w700,
                        fontSize:10,
                        letterSpacing:1.6
                      )
                    ),
                  ]
                )
              )
            ]
          ),
          actions:[
            IconButton(
              tooltip:'Refresh rankings',
              onPressed:busy?null:()=>run(refresh),
              icon:const Icon(Icons.refresh)
            ),
            IconButton(
              tooltip:'App preferences',
              onPressed:settings,
              icon:const Icon(Icons.settings_outlined)
            ),
          ]
        ),
        body:SafeArea(
          child:Center(
            child:ConstrainedBox(
              constraints:const BoxConstraints(maxWidth:1050),
              child:RefreshIndicator(
                onRefresh:()=>run(refresh),
                child:ListView(
                  physics:const AlwaysScrollableScrollPhysics(),
                  padding:const EdgeInsets.fromLTRB(14,10,14,20),
                  children:[
                    if(busy)const LinearProgressIndicator(),
                    if(stale)panel(
                      Row(
                        children:[
                          const Icon(Icons.cloud_off),
                          const SizedBox(width:10),
                          Expanded(
                            child:Text(
                              lastSync==null?'Connecting to server…':'Showing saved data • Last sync $lastSync'
                            )
                          )
                        ]
                      )
                    ),
                    if(error!=null)panel(
                      Row(
                        children:[
                          const Icon(Icons.error_outline),
                          const SizedBox(width:10),
                          Expanded(child:Text(error!)),
                          IconButton(
                            tooltip:'Dismiss',
                            onPressed:()=>setState(()=>error=null),
                            icon:const Icon(Icons.close)
                          )
                        ]
                      )
                    ),
                    const SizedBox(height:6),
                    [leaderboard,games,comparison,admin][tab](),
                  ]
                ),
              )
            )
          )
        ),
        bottomNavigationBar:NavigationBar(
          selectedIndex:tab,
          onDestinationSelected:(i)=>setState(()=>tab=i),
          destinations:const [
            NavigationDestination(icon:Icon(Icons.leaderboard),label:'Rankings'),
            NavigationDestination(icon:Icon(Icons.sports_cricket),label:'Matches'),
            NavigationDestination(icon:Icon(Icons.compare_arrows),label:'Compare'),
            NavigationDestination(icon:Icon(Icons.admin_panel_settings),label:'Admin'),
          ]
        ),
      ),
      if(!kIsWeb)Positioned.fill(
        child:IgnorePointer(
          ignoring:!showStartup,
          child:AnimatedSwitcher(
            duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(
              milliseconds:220
            ),
            child:showStartup?const FlameStartup(key:ValueKey('startup')):const SizedBox.shrink(
              key:ValueKey('ready')
            ),
          ),
        )
      )
    ]
  );
}
class Trend extends CustomPainter {
  final List<double> values;
  final Color ink;
  Trend(this.values,this.ink);
  @override void paint(Canvas canvas,Size size){
    if(values.isEmpty)return;
    final min=values.fold<double>(0,math.min),max=values.fold<double>(0,math.max);
    final span=math.max(1.0,max-min);
    final w=math.max(1.0,size.width-36),h=math.max(1.0,size.height-36);
    final paint=Paint()..color=orange..strokeWidth=2.5..style=PaintingStyle.stroke;
    final path=Path();
    for(var i=0;i<values.length;i++){
      final x=18+w*(values.length==1 ? 0.5 : i/(values.length-1));
      final y=18+h*(max-values[i])/span;
      if(i==0)path.moveTo(x,y);
      else path.lineTo(x,y);
      canvas.drawCircle(Offset(x,y),3,Paint()..color=orange);
      final label=TextPainter(
        text:TextSpan(
          text:values[i].toStringAsFixed(1),
          style:TextStyle(
            color:ink,
            fontSize:10,
            fontFamily:arenaDisplay,
            fontWeight:FontWeight.w700,
            fontFeatures:const [FontFeature.tabularFigures()]
          )
        ),
        textDirection:TextDirection.ltr
      )..layout();
      if(values.length<=12||i==values.length-1)label.paint(canvas,Offset(x-label.width/2,y-15));
    }
    canvas.drawPath(path,paint);
  }
  @override bool shouldRepaint(Trend old)=>true;
}
