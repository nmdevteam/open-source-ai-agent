import 'dart:math';

import 'package:flutter/material.dart';

abstract final class Bx {
  static const bot = IconData(0xe9fa, fontFamily: 'Boxicons');
  static const chat = IconData(0xeb78, fontFamily: 'Boxicons');
  static const cog = IconData(0xea6e, fontFamily: 'Boxicons');
  static const send = IconData(0xebfc, fontFamily: 'Boxicons');
  static const stop = IconData(0xec2b, fontFamily: 'Boxicons');
  static const trash = IconData(0xec50, fontFamily: 'Boxicons');
  static const mail = IconData(0xeac1, fontFamily: 'Boxicons');
  static const lock = IconData(0xeb4a, fontFamily: 'Boxicons');
  static const user = IconData(0xec63, fontFamily: 'Boxicons');
  static const google = IconData(0xe93c, fontFamily: 'Boxicons');
  static const shield = IconData(0xec08, fontFamily: 'Boxicons');
  static const doc = IconData(0xead5, fontFamily: 'Boxicons');
  static const out = IconData(0xeb4f, fontFamily: 'Boxicons');
  static const userx = IconData(0xec6a, fontFamily: 'Boxicons');
  static const play = IconData(0xebbd, fontFamily: 'Boxicons');
  static const chip = IconData(0xea5a, fontFamily: 'Boxicons');
  static const show = IconData(0xec0c, fontFamily: 'Boxicons');
  static const hide = IconData(0xeb0e, fontFamily: 'Boxicons');
  static const bulb = IconData(0xea0d, fontFamily: 'Boxicons');
  static const code = IconData(0xea69, fontFamily: 'Boxicons');
  static const pen = IconData(0xebb1, fontFamily: 'Boxicons');
  static const refresh = IconData(0xebd9, fontFamily: 'Boxicons');
}

const blue = Color(0xFF4C8DFF);
const violet = Color(0xFF9B7BFF);
const ink = Color(0xFF070B18);
const panel = Color(0xFF121A33);
const gradient = LinearGradient(colors: [blue, violet]);

ThemeData appTheme() {
  final round = BorderRadius.circular(18);
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
        seedColor: blue, surface: ink, brightness: Brightness.dark),
    scaffoldBackgroundColor: ink,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: panel,
      border:
          OutlineInputBorder(borderRadius: round, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: round,
          borderSide: const BorderSide(color: blue, width: 1.5)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52))),
  );
}

/// Slowly drifting colour glows behind a screen.
class Aurora extends StatefulWidget {
  const Aurora({super.key, required this.child});
  final Widget child;

  @override
  State<Aurora> createState() => _AuroraState();
}

class _AuroraState extends State<Aurora> with SingleTickerProviderStateMixin {
  late final c =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.of(context).disableAnimations
        ? c.stop()
        : c.repeat(reverse: true);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Widget glow(Color color, Alignment at) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
              center: at,
              radius: 1.1,
              colors: [color.withAlpha(60), color.withAlpha(0)]),
        ),
      );

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        AnimatedBuilder(
          animation: c,
          builder: (_, __) => Stack(fit: StackFit.expand, children: [
            glow(blue, Alignment(-1 + c.value, -1)),
            glow(violet, Alignment(1, 1 - c.value)),
          ]),
        ),
        widget.child,
      ]);
}

class Rise extends StatelessWidget {
  const Rise({super.key, required this.child, this.order = 0});
  final Widget child;
  final int order;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 450 + order * 90),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(
            opacity: v,
            child:
                Transform.translate(offset: Offset(0, 24 * (1 - v)), child: c)),
        child: child,
      );
}

class GradientButton extends StatelessWidget {
  const GradientButton(this.label, this.onPressed, {super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: gradient, borderRadius: BorderRadius.circular(30)),
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52)),
          onPressed: onPressed,
          child: Text(label),
        ),
      );
}

class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final c =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))
        ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.all(3),
              child: Transform.translate(
                offset: Offset(0, -4 * max(0, sin((c.value - i * .18) * 2 * pi))),
                child: const CircleAvatar(radius: 4, backgroundColor: violet),
              ),
            ),
        ]),
      );
}
