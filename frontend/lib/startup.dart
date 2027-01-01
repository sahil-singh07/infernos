import 'package:flutter/material.dart';
/// Runs only during the initial load, not on every refresh or tab switch.
class FlameStartup extends StatefulWidget {
  const FlameStartup({super.key});
  @override State<FlameStartup> createState() => _FlameStartupState();
}
class _FlameStartupState extends State<FlameStartup> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  @override void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }
  @override void dispose() {
    _motion.dispose();
    super.dispose();
  }
  @override Widget build(BuildContext context) => Material(
    color: const Color(0xff101318),
    child: Stack(
      fit: StackFit.expand,
      children: [
        SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 220,
                  height: 130,
                  child: CustomPaint(painter: _WicketPainter(_motion))
                ),
                const SizedBox(height: 16),
                const Text(
                  'INFERNOS\nCRICKET TEAM',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    shadows: [
                      Shadow(color: Color(0xff65524a), offset: Offset(0,2)),
                      Shadow(color: Color(0x99ff6b20), blurRadius: 18)
                    ],
                  )
                ),
                const SizedBox(height: 7),
                const Text(
                  'PLAY WITH FIRE',
                  style: TextStyle(
                    color: Color(0xffff9147),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                  )
                ),
                const SizedBox(height: 22),
                const Text('Entering the arena…', style: TextStyle(color: Colors.white60)),
              ],
            )
          )
        ),
      ]
    ),
  );
}
/// A ball is bowled into the stumps and the bails fly.
class _WicketPainter extends CustomPainter {
  _WicketPainter(this.motion) : super(repaint: motion);
  final Animation<double> motion;
  @override void paint(Canvas canvas, Size size) {
    final t = motion.value;
    final hit = ((t - .5) / .4).clamp(0.0, 1.0).toDouble();
    final wood = Paint()..color = const Color(0xffffd28a)..strokeWidth = 7..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final x = 150.0 + i * 20;
      canvas.drawLine(Offset(x, 120), Offset(x + (i - 1) * 14 * hit, 45), wood);
    }
    for (var i = 0; i < 2; i++) {
      final centre = Offset(160.0 + i * 20 + (i == 0 ? -25 : 30) * hit, 40 - 35 * hit);
      final turn = Offset.fromDirection((i == 0 ? -3 : 3) * hit, 8);
      canvas.drawLine(centre - turn, centre + turn, wood..strokeWidth = 5);
    }
    final travel = (t / .5).clamp(0.0, 1.0).toDouble();
    final ball = Offset(10 + 135 * travel + 20 * hit, 25 + 55 * travel + 30 * hit);
    canvas.drawCircle(ball, 13, Paint()..color = const Color(0xffc62828));
    canvas.drawLine(
      ball + const Offset(-8, 9),
      ball + const Offset(8, -9),
      Paint()..color = Colors.white..strokeWidth = 2
    );
    canvas.drawLine(
      const Offset(0, 123),
      const Offset(220, 123),
      Paint()..color = Colors.white24..strokeWidth = 2
    );
  }
  @override bool shouldRepaint(covariant _WicketPainter oldDelegate) => oldDelegate.motion != motion;
}
