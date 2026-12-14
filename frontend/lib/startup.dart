import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Runs only during the initial load, not on every refresh or tab switch.
class FlameStartup extends StatefulWidget {
  const FlameStartup({super.key});
  @override
  State<FlameStartup> createState() => _FlameStartupState();
}

class _FlameStartupState extends State<FlameStartup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xff101318),
    child: Stack(fit: StackFit.expand, children: [
      RepaintBoundary(child: CustomPaint(painter: _FirePainter(_motion))),
      SafeArea(child: Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Native Flutter starts with fire too; no separate logo-only frame.
          AnimatedBuilder(animation:_motion,builder:(context,child){
            final pulse=1+.07*math.sin(_motion.value*2*math.pi);
            return Transform.scale(scale:pulse,child:child);
          },child:const Icon(Icons.local_fire_department,
            size:88,color:Color(0xffff8b34),shadows:[
              Shadow(color:Color(0xff5b1b08),offset:Offset(0,3),blurRadius:2),
              Shadow(color:Color(0x88ff6c25),blurRadius:24),
            ],
          )),
          const SizedBox(height: 16),
          const Text('INFERNOS', style: TextStyle(
            color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900,
            letterSpacing: 5, shadows: [Shadow(color: Color(0xff65524a), offset: Offset(0,2)), Shadow(color: Color(0x99ff6b20), blurRadius: 18)],
          )),
          const SizedBox(height: 7),
          const Text('PLAY WITH FIRE', style: TextStyle(
            color: Color(0xffff9147), fontSize: 13, fontWeight: FontWeight.w800,
            letterSpacing: 4,
          )),
          const SizedBox(height: 22),
          const Text('Entering the arena…', style: TextStyle(color: Colors.white60)),
        ],
      ))),
    ]),
  );
}

class _FirePainter extends CustomPainter {
  _FirePainter(this.motion) : super(repaint: motion);
  final Animation<double> motion;
  @override
  void paint(Canvas canvas, Size size) {
    final phase = motion.value * 2 * math.pi;
    final height = math.min(size.height * .36, 270.0);
    final base = size.height + 8;
    final glow = Rect.fromLTWH(0, size.height-height*1.3, size.width, height*1.3);
    canvas.drawRect(glow, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0x00000000), Color(0x88532a0d), Color(0xaae44710)],
      stops: [0,.65,1],
    ).createShader(glow));

    for (var i = 0; i < 12; i++) {
      final x = size.width*(i+.5)/12;
      final width = size.width/7.5;
      final wave = math.sin(phase + i*1.81);
      final h = height*(.45+.24*math.sin(i*1.4).abs()+.15*wave);
      final bend = width*.48*math.sin(phase+i*.7);
      final tip = Offset(x+bend, base-h);
      final path = Path()..moveTo(x-width*.72,base)
        ..cubicTo(x-width*.85,base-h*.4,x-width*.16,base-h*.42,tip.dx,tip.dy)
        ..cubicTo(x+width*.05,base-h*.53,x+width*.72,base-h*.36,x+width*.69,base)
        ..close();
      final rect = Rect.fromLTWH(x-width,base-h,width*2,h);
      canvas.drawPath(path,Paint()..shader = const LinearGradient(
        begin: Alignment.topCenter,end: Alignment.bottomCenter,
        colors:[Color(0x00ff771a),Color(0xd9ff6d18),Color(0xeaffc54c),Color(0xffc7320c)],
        stops:[0,.3,.72,1],
      ).createShader(rect));
    }
    for (var i=0;i<30;i++) {
      final t=(motion.value+i*.137)%1.0;
      final x=(size.width*(.04+.92*((i*.6180339)%1)))+
          11*math.sin(phase+i);
      final y=base-height*.15-t*height*1.8;
      final opacity=(math.sin(math.pi*t)*.83).clamp(0.0,1.0).toDouble();
      canvas.drawCircle(Offset(x,y),1.1+(i%3)*.55,
        Paint()..color=const Color(0xffffb55a).withValues(alpha:opacity));
    }
  }
  @override
  bool shouldRepaint(covariant _FirePainter oldDelegate) => oldDelegate.motion != motion;
}
