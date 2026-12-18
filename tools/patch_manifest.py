from pathlib import Path
p = Path('probe/android/app/src/main/AndroidManifest.xml')
s = p.read_text()
if 'AudioService' not in s:
    perms = ('    <uses-permission android:name="android.permission.INTERNET"/>\n'
             '    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n'
             '    <uses-permission android:name="android.permission.WAKE_LOCK"/>\n'
             '    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>\n'
             '    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>\n')
    s = s.replace('<application', perms + '    <application', 1)
    service = ('        <service android:name="com.ryanheise.audioservice.AudioService"\n'
               '            android:foregroundServiceType="mediaPlayback"\n'
               '            android:exported="true" tools:ignore="Instantiatable">\n'
               '            <intent-filter>\n'
               '                <action android:name="android.media.browse.MediaBrowserService" />\n'
               '            </intent-filter>\n'
               '        </service>\n'
               '        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"\n'
               '            android:exported="true" tools:ignore="Instantiatable">\n'
               '            <intent-filter>\n'
               '                <action android:name="android.intent.action.MEDIA_BUTTON" />\n'
               '            </intent-filter>\n'
               '        </receiver>\n')
    s = s.replace('</application>', service + '    </application>', 1)
    s = s.replace('<manifest ', '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
    p.write_text(s)
print('manifest patched')
