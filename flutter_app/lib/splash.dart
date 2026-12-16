import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
    _timer = Timer(const Duration(milliseconds: 2400), widget.onFinished);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kNavy,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/sunn_pulse_cover.jpeg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const ColoredBox(color: kNavy),
        ),
        const ColoredBox(color: Color(0xB3082D46)),
        Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/sunn_orgtrack_logo_transparent.png',
                  width: 260,
                  height: 72,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.account_balance,
                    size: 110,
                    color: kGold,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'SUNN OrgHub',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 22),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: kGold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
