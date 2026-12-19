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
      home: EmbedProbe(videoId: 'tlkMyhxrA7I'),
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
    const String rick = 'dQw4w9WgXcQ';
    final String ar = id;
    String frame(String vid, String key, bool drive, [String host = 'www.youtube.com']) {
      final String q = drive
          ? '?autoplay=1&mute=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1&origin=https%3A%2F%2Fcassette.app'
          : '?autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1&origin=https%3A%2F%2Fcassette.app';
      return '<div class=row><div class=lab>' + key + '</div>'
          '<iframe id="' + key + '" src="https://' + host + '/embed/' + vid + q + '" '
          'allow="autoplay; encrypted-media" allowfullscreen></iframe></div>';
    }
    return '''
<!doctype html><html><head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;background:#111;color:#fff;font:10px monospace}
.row{position:relative;height:150px;margin:2px 0}
iframe{border:0;width:200px;height:112px}
.lab{position:absolute;left:205px;top:4px;font-size:11px}
</style></head><body>
''' + frame(rick, 'A-rick-plain', false) +
        frame(ar, 'B-ar-plain', false) +
        frame(ar, 'D-music-plain', false, 'music.youtube.com') +
        frame(ar, 'E-music-driven', true, 'music.youtube.com') + '''
<script>
function hook(key, drive) {
  var f = document.getElementById(key);
  var tries = 0;
  window.addEventListener('message', function (e) {
    if (e.source !== f.contentWindow) return;
    var d; try { d = JSON.parse(e.data); } catch (err) { return; }
    if (d.event === 'onReady') console.log(key + ' ready');
    if (d.event === 'onStateChange') console.log(key + ' state ' + d.info);
    if (d.event === 'infoDelivery' && d.info && d.info.playerState !== undefined)
      console.log(key + ' ps ' + d.info.playerState + ' t ' + d.info.currentTime);
  });
  if (!drive) return;
  var kick = setInterval(function () {
    if (tries++ > 20) { clearInterval(kick); return; }
    try {
      f.contentWindow.postMessage(JSON.stringify({event:'listening', id:1}), '*');
      f.contentWindow.postMessage(JSON.stringify({event:'command', func:'playVideo', args:''}), '*');
    } catch (err) {}
    console.log(key + ' kick ' + tries);
  }, 1500);
}
hook('A-rick-plain', false);
hook('B-ar-plain', false);
hook('D-music-plain', false);
hook('E-music-driven', true);
</script>
</body></html>
''';
  }

});
post({event:'listening', id: 1});
var kick = setInterval(function () {
  if (unmuted || tries++ > 20) { clearInterval(kick); return; }
  console.log('play attempt ' + tries);
  post({event:'listening', id: 1});
  post({event:'command', func:'playVideo', args:''});
}, 1500);
</script>
</body></html>
''';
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
              height: 620,
              width: 320,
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
                  onConsoleMessage: (InAppWebViewController c, ConsoleMessage m) {
                    // ignore: avoid_print
                    print('[probe] console: ${m.message}');
                  },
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
