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
                  child: Image.asset('assets/wicket.webp', width: 360, fit: BoxFit.contain),
                ),
                const SizedBox(height: 16),
                const Text(
                  'INFERNOS\nCRICKET TEAM',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 38,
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
