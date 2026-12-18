import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// The question this answers: can the official YouTube embed be the audio
/// engine while our own screen is the only thing the person sees?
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

/// A foreground media service that owns no audio of its own: the sound comes
/// from the WebView, this keeps the process alive and gives the system a
/// session to talk to.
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
  bool _playing = false;
  String _status = 'loading';
  Timer? _ticker;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (String url) {
          setState(() => _status = 'ready');
          _playing = true;
          _startTicker();
          probeHandler.play();
        },
      ))
      ..loadRequest(Uri.parse(
          'https://www.youtube.com/embed/${widget.videoId}'
          '?autoplay=1&playsinline=1&rel=0&modestbranding=1&controls=0'));

    _allowAutoplay();
    probeHandler.mediaItem.add(const MediaItem(
      id: 'probe',
      title: 'Embed probe',
      artist: 'Cassette',
      duration: Duration(minutes: 3),
    ));
  }

  /// Android only: let the embed start without a tap.
  Future<void> _allowAutoplay() async {
    final WebViewPlatform? platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setMediaPlaybackRequiresUserGesture(false);
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_playing) return;
      setState(() => _position += const Duration(seconds: 1));
    });
  }

  Future<void> _js(String code) async {
    try {
      await _controller.runJavaScript(code);
    } catch (_) {}
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                const SizedBox(height: 24),
                Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    color: const Color(0xFF26262E),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: const Text('COVER',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ),
                const SizedBox(height: 24),
                const Text('Embed probe',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('EMBED PROBE $_status  ${_position.inSeconds}s',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 12)),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    IconButton(
                      iconSize: 44,
                      color: Colors.white,
                      icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                      onPressed: () {
                        setState(() => _playing = !_playing);
                        _js(_playing
                            ? 'document.querySelector("video").play()'
                            : 'document.querySelector("video").pause()');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
            Positioned(
              left: 0,
              top: 0,
              child: Opacity(
                opacity: 0.0,
                child: SizedBox(
                  width: 1,
                  height: 1,
                  child: WebViewWidget(controller: _controller),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
