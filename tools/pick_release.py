import json
import os
import sys

sha = os.environ['APP_SHA']
data = json.load(open(sys.argv[1]))
hit = next((r for r in data if r.get('target_commitish') == sha), None)
if hit is None:
    raise SystemExit('no release published for commit ' + sha)
asset = hit['assets'][0]
print('RELEASE_TAG', hit['tag_name'])
print('RELEASE_SHA', hit['target_commitish'])
print('ASSET_URL', asset['browser_download_url'])
print('ASSET_SIZE', asset['size'])
open('/tmp/apk_url.txt', 'w').write(asset['browser_download_url'])
