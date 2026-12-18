import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Does the official YouTube embed play audio inside a WebView, and does it
/// keep playing when the app is not in front? The embed is shown on purpose
/// here so the screenshot shows what it is doing.
late ProbeHandler probeHandler;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  probeHandler = await AudioService.init<ProbeHandler>(
    builder: () => ProbeHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.embedprobe.channel',
      androidNotificationChannelName: 'Playback',
      androidNotificationOngoing: true,
    ),
  );
  runApp(const ProbeApp());
}

class ProbeHandler extends BaseAudioHandler {
  @override
  Future<void> play() async {
    playbackState.add(playbackState.value.copyWith(
      playing: true,
      processingState: AudioProcessingState.ready,
      controls: <MediaControl>[MediaControl.pause],
    ));
  }

  @override
  Future<void> pause() async {
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      controls: <MediaControl>[MediaControl.play],
    ));
  }
}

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
  String _video = 'no js yet';
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (String url) {
          setState(() => _status = 'ready');
          probeHandler.play();
        },
      ))
      ..loadHtmlString(_page(widget.videoId), baseUrl: 'https://cassette.app/');

    _allowAutoplay();
    probeHandler.mediaItem.add(const MediaItem(
      id: 'probe',
      title: 'Embed probe',
      artist: 'Cassette',
      duration: Duration(minutes: 3),
    ));
  }

  /// The embed has to sit inside a page with a real origin: a top level
  /// navigation straight to /embed is rejected with player error 153.
  String _page(String id) {
    return '<!doctype html><html><head>'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<style>html,body{margin:0;background:#000;height:100%}'
        'iframe{border:0;width:100%;height:100%}</style></head><body>'
        '<iframe src="https://www.youtube.com/embed/$id'
        '?autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1'
        '&origin=https%3A%2F%2Fcassette.app" '
        'allow="autoplay; encrypted-media" allowfullscreen></iframe>'
        '</body></html>';
  }

  Future<void> _allowAutoplay() async {
    final Object platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setMediaPlaybackRequiresUserGesture(false);
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // The engine only: one pixel, invisible, still playing.
            SizedBox(
              height: 1,
              width: 1,
              child: Opacity(
                opacity: 0.0,
                child: WebViewWidget(controller: _controller),
              ),
            ),
            Container(
              width: double.infinity,
              color: Colors.black,
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('EMBED PROBE $_status',
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text(_video,
                      maxLines: 4,
                      style: const TextStyle(
                          color: Colors.amber, fontSize: 10, height: 1.25)),
                ],
              ),
            ),
            const Spacer(),
            const Text('our screen',
                style: TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
