import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class NeuroWebViewPage extends StatefulWidget {
  final String title;
  final String url;

  const NeuroWebViewPage({
    super.key,
    required this.title,
    required this.url,
  });

  @override
  State<NeuroWebViewPage> createState() => _NeuroWebViewPageState();
}

class _NeuroWebViewPageState extends State<NeuroWebViewPage> {
  late final WebViewController _controller;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _controller.reload(),
          ),
        ],
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2.5),
                child: LinearProgressIndicator(value: _progress / 100),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}