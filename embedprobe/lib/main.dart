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
    final String src = 'https://www.youtube.com/embed/$id'
        '?autoplay=1&mute=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1'
        '&origin=https%3A%2F%2Fcassette.app';
    return '''
<!doctype html><html><head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;background:#000;height:100%;overflow:hidden}
iframe{border:0;width:100%;height:100%}</style>
</head><body>
<iframe id="f" src="$src" allow="autoplay; encrypted-media" allowfullscreen></iframe>
<script>
var f = document.getElementById('f');
function send(o){ try { window.flutter_inappwebview.callHandler('yt', JSON.stringify(o)); } catch (e) {} }
function post(o){ try { f.contentWindow.postMessage(JSON.stringify(o), '*'); } catch (e) {} }
function cPlay(){ post({event:'command', func:'playVideo', args:''}); }
function cPause(){ post({event:'command', func:'pauseVideo', args:''}); }
function cStop(){ post({event:'command', func:'stopVideo', args:''}); }
function cSeek(s){ post({event:'command', func:'seekTo', args:[s, true]}); }
send({e:'log', m:'script ready'});
var tries = 0, unmuted = false, seen = {};
window.addEventListener('message', function (e) {
  var d;
  try { d = JSON.parse(e.data); } catch (err) { return; }
  if (d.event && !seen[d.event]) { seen[d.event] = 1; console.log('yt event ' + d.event); }
  if (d.event === 'onReady') { send({e:'ready'}); }
  if (d.event === 'onStateChange') { send({e:'state', v: d.info}); }
  if (d.event === 'infoDelivery' && d.info) {
    if (d.info.currentTime !== undefined) { send({e:'time', t: d.info.currentTime, d: d.info.duration || 0}); }
    if (d.info.playerState !== undefined) {
      send({e:'state', v: d.info.playerState});
      if (d.info.playerState === 1 && !unmuted) {
        unmuted = true;
        post({event:'command', func:'unMute', args:''});
        post({event:'command', func:'setVolume', args:[100]});
        console.log('unmuted');
      }
    }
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
              height: 420,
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
