import sys

path = sys.argv[1]
s = open(path).read()
if 'integration_test:' in s:
    print('integration_test already declared')
else:
    needle = "dev_dependencies:\n  flutter_test:\n    sdk: flutter"
    if needle not in s:
        raise SystemExit('unexpected pubspec shape')
    s = s.replace(
        needle,
        "dev_dependencies:\n  flutter_test:\n    sdk: flutter\n  integration_test:\n    sdk: flutter",
    )
    open(path, 'w').write(s)
    print('added integration_test dev dependency')
print(open(path).read()[-260:])
