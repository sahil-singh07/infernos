import 'package:flutter/material.dart';
/// Runs only during the initial load, not on every refresh or tab switch.
class FlameStartup extends StatefulWidget {
  const FlameStartup({super.key});
  @override State<FlameStartup> createState() => _FlameStartupState();
}
class _FlameStartupState extends State<FlameStartup> {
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
                TickerMode(
                  enabled: !MediaQuery.disableAnimationsOf(context),
                  child: Image.asset('assets/loading.webp', width: 480, fit: BoxFit.contain),
                ),
                const SizedBox(height: 16),
                const Text(
                  'INFERNOS',
                  style: TextStyle(color: Colors.white, fontFamily: 'InfernosSerif', fontSize: 52, fontWeight: FontWeight.w700, letterSpacing: 2),
                ),
                const Text(
                  'CRICKET TEAM',
                  style: TextStyle(color: Colors.white, fontFamily: 'InfernosSerif', fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: 3),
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
