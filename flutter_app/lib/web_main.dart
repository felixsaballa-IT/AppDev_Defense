import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String kServerUrl = 'http://127.0.0.1/org-tracker/index.php';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: WebShell()),
  );
}

class WebShell extends StatefulWidget {
  const WebShell({super.key});
  @override
  State<WebShell> createState() => _WebShellState();
}

class _WebShellState extends State<WebShell>
    with SingleTickerProviderStateMixin {
  late final WebViewController _c;
  late final AnimationController _coverController;
  late final Animation<double> _coverFade;
  bool _showCover = true;
  bool _loading = true;
  int _progress = 0;
  String? _error;
  Timer? _coverTimer;

  @override
  void initState() {
    super.initState();

    _coverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _coverFade = CurvedAnimation(
      parent: _coverController,
      curve: Curves.easeOut,
    );
    _coverController.forward();

    _c = WebViewController()
      ..setBackgroundColor(Colors.white)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _progress = 0;
              _error = null;
            });
          },
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress);
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _progress = 100;
            });
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = '${error.errorCode}: ${error.description}';
            });
          },
          onNavigationRequest: (_) => NavigationDecision.navigate,
        ),
      )
      ..loadRequest(Uri.parse(kServerUrl));

    _coverTimer = Timer(const Duration(milliseconds: 2400), () async {
      await _coverController.reverse();
      if (!mounted) return;
      setState(() => _showCover = false);
    });
  }

  @override
  void dispose() {
    _coverTimer?.cancel();
    _coverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Stack(
        children: [
          WebViewWidget(controller: _c),
          if (_loading)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: _progress == 0 ? null : _progress / 100,
              ),
            ),
          if (_error != null)
            Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.red.shade700,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'Could not load SUNN Pulse: $_error',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          if (_showCover)
            Positioned.fill(
              child: FadeTransition(
                opacity: _coverFade,
                child: Container(
                  color: const Color(0xFFF7F8F4),
                  child: Image.asset(
                    'assets/sunn_pulse_cover.jpeg',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => const WebShell();
}
