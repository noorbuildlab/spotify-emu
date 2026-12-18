import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Does the official YouTube embed keep playing when the app is not in front?
/// inappwebview never pauses the web view on its own, which is the whole point
/// of this probe.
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
  final InAppWebViewKeepAlive _keepAlive = InAppWebViewKeepAlive();
  String _status = 'loading';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // The engine: hidden, one pixel, never paused by us.
            SizedBox(
              height: 1,
              width: 1,
              child: Opacity(
                opacity: 0.0,
                child: InAppWebView(
                  keepAlive: _keepAlive,
                  initialSettings: InAppWebViewSettings(
                    mediaPlaybackRequiresUserGesture: false,
                    allowsInlineMediaPlayback: true,
                    javaScriptEnabled: true,
                    useHybridComposition: true,
                  ),
                  onWebViewCreated: (InAppWebViewController controller) {
                    controller.loadData(
                      data: _page(widget.videoId),
                      mimeType: 'text/html',
                      encoding: 'utf-8',
                      baseUrl: WebUri('https://cassette.app/'),
                    );
                    setState(() => _status = 'created');
                    probeHandler.play();
                  },
                ),
              ),
            ),
            const SizedBox(height: 40),
            Text('EMBED PROBE $_status',
                style: const TextStyle(color: Colors.white, fontSize: 12)),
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
