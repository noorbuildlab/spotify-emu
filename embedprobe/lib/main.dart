import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// The smallest possible test of one question: does the official YouTube
/// embed play audio inside a WebView on this device?
void main() => runApp(const ProbeApp());

class ProbeApp extends StatelessWidget {
  const ProbeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: EmbedProbe(videoId: 'dQw4w9WgXcQ'),
    );
  }
}

class EmbedProbe extends StatefulWidget {
  const EmbedProbe({super.key, required this.videoId});
  final String videoId;

  @override
  State<EmbedProbe> createState() => _EmbedProbeState();
}

class _EmbedProbeState extends State<EmbedProbe> {
  late final WebViewController _controller;
  String _status = 'loading';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setMediaPlaybackRequiresUserGesture(false)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (String url) => setState(() => _status = 'finished $url'),
      ))
      ..loadRequest(Uri.parse(
          'https://www.youtube.com/embed/${widget.videoId}'
          '?autoplay=1&playsinline=1&rel=0&modestbranding=1'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              color: Colors.black,
              padding: const EdgeInsets.all(8),
              child: Text('EMBED PROBE $_status',
                  style: const TextStyle(color: Colors.white, fontSize: 11)),
            ),
            Expanded(child: WebViewWidget(controller: _controller)),
          ],
        ),
      ),
    );
  }
}
