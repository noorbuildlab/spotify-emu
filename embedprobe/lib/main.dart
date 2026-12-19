import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Four web views, one screenshot: does the embed play when the view is
/// visible, and when it is full size but covered? And does the app's own page
/// (listening + nudging) change the answer?
void main() => runApp(const MaterialApp(home: Probe()));

const String vid = 'dQw4w9WgXcQ';

String plainPage() {
  final String src = 'https://www.youtube.com/embed/$vid'
      '?autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1'
      '&origin=https%3A%2F%2Fcassette.app';
  return '''
<!doctype html><html><head><meta name="viewport" content="width=device-width">
<style>html,body{margin:0;background:#000}iframe{border:0;width:100%;height:100%}</style>
</head><body>
<iframe id="f" src="$src" allow="autoplay; encrypted-media"></iframe>
<script>
window.addEventListener('message', function (e) {
  var d; try { d = JSON.parse(e.data); } catch (err) { return; }
  if (d.event === 'onStateChange') console.log('PLAIN state ' + d.info);
});
</script></body></html>''';
}

String appPage() {
  final String src = 'https://www.youtube.com/embed/$vid'
      '?autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1'
      '&origin=https%3A%2F%2Fcassette.app';
  return '''
<!doctype html><html><head><meta name="viewport" content="width=device-width">
<style>html,body{margin:0;background:#000}iframe{border:0;width:100%;height:100%}</style>
</head><body>
<iframe id="f" src="$src" allow="autoplay; encrypted-media"></iframe>
<script>
var f = document.getElementById('f');
function post(o){ try { f.contentWindow.postMessage(JSON.stringify(o), '*'); } catch (e) {} }
window.addEventListener('message', function (e) {
  var d; try { d = JSON.parse(e.data); } catch (err) { return; }
  if (d.event === 'onStateChange') console.log('APPED state ' + d.info);
});
var tries = 0;
var kick = setInterval(function () {
  if (tries++ > 12) { clearInterval(kick); return; }
  post({event:'listening', id: 1});
  post({event:'command', func:'playVideo', args:''});
}, 1500);
</script></body></html>''';
}

class Probe extends StatefulWidget {
  const Probe({super.key});
  @override
  State<Probe> createState() => _ProbeState();
}

class _ProbeState extends State<Probe> {
  Widget view(String key, String page) {
    return InAppWebView(
      initialSettings: InAppWebViewSettings(
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        javaScriptEnabled: true,
        useHybridComposition: true,
      ),
      onConsoleMessage: (InAppWebViewController c, ConsoleMessage m) {
        // ignore: avoid_print
        print('[probe] $key ${m.message}');
      },
      onWebViewCreated: (InAppWebViewController c) {
        c.loadData(
          data: page,
          mimeType: 'text/html',
          encoding: 'utf-8',
          baseUrl: WebUri('https://cassette.app/'),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const Text('VISIBLE plain | app page',
                style: TextStyle(color: Colors.white, fontSize: 11)),
            Row(
              children: <Widget>[
                SizedBox(width: 170, height: 100, child: view('VIS-PLAIN', plainPage())),
                SizedBox(width: 170, height: 100, child: view('VIS-APPED', appPage())),
              ],
            ),
            const SizedBox(height: 8),
            const Text('COVERED full size plain | app page',
                style: TextStyle(color: Colors.white, fontSize: 11)),
            SizedBox(
              height: 260,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(child: view('COV-PLAIN', plainPage())),
                  Positioned.fill(child: view('COV-APPED', appPage())),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(color: const Color(0xFF101014)),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const Text('probe 6', style: TextStyle(color: Colors.white38, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
