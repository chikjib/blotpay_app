import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../widgets/logo_spinner.dart';
import '../services/live_chat_service.dart';

Future<void> openLiveChat(BuildContext context) async {
  await Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const LiveChatPage()));
}

class LiveChatPage extends StatefulWidget {
  const LiveChatPage({super.key});

  @override
  State<LiveChatPage> createState() => _LiveChatPageState();
}

class _LiveChatPageState extends State<LiveChatPage> {
  WebViewController? _controller;
  bool _openedInBrowser = false;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadChat();
  }

  Future<void> _loadChat() async {
    setState(() {
      _controller = null;
      _openedInBrowser = false;
      _loading = true;
      _failed = false;
    });
    try {
      final uri = await LiveChatService.fetchChatUri();
      if (!mounted) return;
      if (uri == null) {
        setState(() => _loading = false);
        return;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        var opened = false;
        try {
          opened = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        } on PlatformException {
          // Try the system browser if iOS could not load the in-app browser.
        }
        if (!mounted) return;
        if (!opened) {
          opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        if (!mounted) return;
        setState(() {
          _openedInBrowser = opened;
          _loading = false;
          _failed = !opened;
        });
        return;
      }
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
            },
            onWebResourceError: (error) {
              if (mounted && error.isForMainFrame == true) {
                setState(() {
                  _loading = false;
                  _failed = true;
                });
              }
            },
            onNavigationRequest: (request) {
              final target = Uri.tryParse(request.url);
              return target?.scheme == 'https'
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            },
          ),
        )
        ..loadRequest(uri);
      setState(() {});
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loader = ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: Semantics(
          label: 'Loading live chat',
          child: const LogoSpinner(size: 70),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Live Chat')),
      body: _failed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Unable to load live chat. Check your connection.',
                  ),
                  TextButton(onPressed: _loadChat, child: const Text('Retry')),
                ],
              ),
            )
          : _controller == null
          ? _loading
                ? loader
                : _openedInBrowser
                ? Center(
                    child: FilledButton(
                      onPressed: _loadChat,
                      child: const Text('Open Live Chat'),
                    ),
                  )
                : const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Live chat is unavailable. Please contact support by email or WhatsApp.',
                      ),
                    ),
                  )
          : Stack(
              children: [
                WebViewWidget(controller: _controller!),
                if (_loading) Positioned.fill(child: loader),
              ],
            ),
    );
  }
}
