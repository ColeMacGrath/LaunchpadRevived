"""Check the structure and guardrails of an already signed release bundle."""
from pathlib import Path
import plistlib
import subprocess
import sys

def output(*args):
    return subprocess.check_output(args, stderr=subprocess.STDOUT, text=True)

def require(valid, message):
    if not valid:
        raise SystemExit(message)

app = Path(sys.argv[1]).resolve(strict=True)
grid = app / 'Contents/Helpers/Launchpad Grid.app'
require(set(app.rglob('*.app')) == {grid}, 'Unexpected nested applications')
require(not (app / 'Contents/Library').exists(), 'Unexpected service directory')
require(not any(p.is_symlink() for p in app.rglob('*')), 'Unexpected link')
team = None
main_id = plistlib.loads((app/'Contents/Info.plist').read_bytes())['CFBundleIdentifier']
for bundle in (app, grid):
    info = plistlib.loads((bundle/'Contents/Info.plist').read_bytes())
    require(info['LSMinimumSystemVersion'] == '27.0' and info['LSUIElement'], 'Check deployment and UI settings')
    require(info['CFBundleIdentifier'] == main_id + ('.grid' if bundle == grid else ''), 'Unexpected bundle identity')
    require(not any(key.endswith('UsageDescription') for key in info), 'Unexpected permission request')
    require(not info.get('CFBundleURLTypes') and not info.get('NSAppleScriptEnabled'), 'Unexpected external control')
    require(not info.get('NSPrincipalClass') or info['NSPrincipalClass'] == 'NSApplication', 'Unexpected principal class')
    identity = output('/usr/bin/codesign','-dvv',str(bundle))
    signer = next(row for row in identity.splitlines() if row.startswith('TeamIdentifier='))
    require('runtime)' in identity and 'not set' not in signer and team in (None, signer), 'Check signature or team')
    team = signer
    exe = bundle / 'Contents/MacOS' / info['CFBundleExecutable']
    require(set(output('xcrun','lipo','-archs',str(exe)).split()) == {'arm64','arm64e'}, 'Check architectures')
    image = exe.read_bytes()
    for marker in (b'CGSSetBackgroundEventMask', b'CPSStealKeyFocusOnConnection', b'CGEventCreateNextEvent',
                   b'CGEventPostToPSN', b'CGEventTapCreate', b'AXIsProcessTrusted', b'CGRequestListenEventAccess'):
        require(marker not in image, 'Unexpected event API '+repr(marker))
    for arch in ('arm64','arm64e'):
        ent = subprocess.check_output(['/usr/bin/codesign','-d','--arch',arch,'--entitlements',':-',str(bundle)],stderr=subprocess.DEVNULL)
        rights = plistlib.loads(ent)
        require(bool(rights.get('com.apple.security.app-sandbox')) == (bundle == grid), 'Check sandbox boundary')
        for key in ('', '.hardened-heap','.dyld-ro','.enhanced-security-version-string','.platform-restrictions-string','.checked-allocations'):
            require(rights.get('com.apple.security.hardened-process'+key) == ('2' if key.endswith('string') else True), 'Missing hardening '+key)
        allowed = {'com.apple.security.hardened-process'+key for key in (
            '', '.hardened-heap', '.dyld-ro', '.enhanced-security-version-string',
            '.platform-restrictions-string', '.checked-allocations', '.checked-allocations.soft-mode')}
        if bundle == grid:
            allowed.add('com.apple.security.app-sandbox')
        require(set(rights) <= allowed, 'Unexpected entitlements '+repr(set(rights)-allowed))
        symbols = output('xcrun','nm','-arch',arch,'-u',str(exe))
        for symbol in ('_CGEventTapCreate','_AXIsProcessTrusted','_CGEventPost','_RegisterEventHotKey','_AuthorizationCreate','_CGWindowListCreateImage',
                       '_AXUIElementCreateApplication', '_CGRequestListenEventAccess', '_CGRequestPostEventAccess',
                       '_CGRequestScreenCaptureAccess', '_popen', '_system', '_OBJC_CLASS_$_NSAppleScript'):
            require(symbol not in symbols, 'Unexpected API '+symbol)
    print('Verified', bundle.name, info['CFBundleShortVersionString'], 'macOS', info['LSMinimumSystemVersion'])
