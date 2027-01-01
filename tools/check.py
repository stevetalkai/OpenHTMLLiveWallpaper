#!/usr/bin/env python3
"""Fast offline checks for changes that must stay consistent across the three builds."""
from pathlib import Path
import base64
import hashlib
import json
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
res = root / 'android/app/src/main/res'
mac = root / 'macOS/Resources'
shared = root / 'shared'

def swift_strings(path):
    rows = re.findall(r'^"([^"]+)"\s*=\s*"([^"]*)";$', path.read_text(), re.M)
    assert len(rows) == len(set(k for k, _ in rows)) and rows, path
    return dict(rows)

def mobile(path):
    return {n.attrib['name']:n.text for n in ET.parse(path).findall('string')}

def check(a,b):
    assert a.keys() == b.keys(), a.keys() ^ b.keys()
    for key in a:
        args = r'%(?:\d+\$)?(?:@|[hl]*[sduif])|\{\d+\}'
        assert sorted(re.findall(args,a[key])) == sorted(re.findall(args,b[key])), key

for file in ('Localizable.strings','InfoPlist.strings'):
    check(*(swift_strings(mac / locale / file) for locale in ('en.lproj','zh-Hans.lproj')))
check(*(mobile(res / folder / 'strings.xml') for folder in ('values','values-zh')))
check(*(json.loads((root / 'windows' / filename).read_text()) for filename in ('en.json','zh.json')))
assert 'android.permission.INTERNET' not in (res.parent / 'AndroidManifest.xml').read_text()
assert hashlib.sha256((root / 'android/gradle/wrapper/gradle-wrapper.jar').read_bytes()).hexdigest() == (
    '76805e32c009c0cf0dd5d206bddc9fb22ea42e84db904b764f3047de095493f3')
page = (shared / 'player.html').read_text()
demo = (shared / 'wallpaper.html').read_bytes()
assert page.count('__WALLPAPER_BASE64__') == 1
assert 'sandbox="allow-scripts"' in page and "connect-src 'none'" in page
assert 0 < len(demo) <= 16*1024*1024
assert not re.search(r'<(?:img|script|link)\s+[^>]*(?:src|href)=',demo.decode(),re.I)
document = page.replace('__WALLPAPER_BASE64__',base64.b64encode(demo).decode())

# Exercise the same local photo workflow described in the creator guide.
with tempfile.TemporaryDirectory() as directory:
    target = Path(directory) / 'wallpaper.html'
    photo = root / 'docs/lunar-tide.png'
    args = [sys.executable, root / 'tools/embed-image.py',
            root / 'examples/fireflies.template.html', photo]
    subprocess.run(args, cwd=directory, check=True)
    artwork = target.read_text(encoding='utf-8')
    image = re.search(r'src="data:image/png;base64,([^"]+)"', artwork)
    assert image and base64.b64decode(image.group(1), validate=True) == photo.read_bytes()
    assert '__WALLPAPER_IMAGE__' not in artwork and target.stat().st_size <= 16 * 1024 * 1024
    assert subprocess.run(args, cwd=directory, capture_output=True).returncode != 0
    assert target.read_text(encoding='utf-8') == artwork
    for invalid in ('<img src="external.png">', '<img src="__WALLPAPER_IMAGE__">' * 2):
        template = Path(directory) / 'invalid.html'
        template.write_text(invalid, encoding='utf-8')
        attempt = args[:2] + [template, photo, '-o', 'invalid-output.html']
        assert subprocess.run(attempt, cwd=directory, capture_output=True).returncode != 0
        assert not (Path(directory) / 'invalid-output.html').exists()

# The downloadable walkthrough wallpaper must remain usable without its source folder.
winter = root / 'examples/winter-lake'
standalone = (winter / 'wallpaper.html').read_bytes()
assert 0 < len(standalone) <= 16 * 1024 * 1024
embedded = re.search(rb'src="data:image/jpeg;base64,([^"]+)"', standalone)
assert embedded and base64.b64decode(embedded.group(1), validate=True) == (winter / 'winter-lake.jpg').read_bytes()
assert not re.search(rb'(?:src|href)="(?!data:)', standalone, re.I)

for html in (document,demo.decode(),artwork,standalone.decode('utf-8')):
    scripts = re.findall(r'<script>(.*?)</script>',html,re.S)
    assert scripts
    for js in scripts:
        subprocess.run(['node','--check'],input=js,text=True,check=True)
for lang in ('zh','en'):
    assert 'wallpaper.html' in (shared / ('prompt-'+lang+'.txt')).read_text()
print('Localization keys, format arguments, Gradle wrapper, photo embedding, HTML and JS checks passed.')
