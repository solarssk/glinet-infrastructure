#!/usr/bin/env python3
"""Read-only contract check of one pinned official firmware; no vendor redistribution."""
import gzip,hashlib,json,pathlib,subprocess,tarfile,urllib.request
root=pathlib.Path('build/sdk4-contract');root.mkdir(parents=True,exist_ok=True)
firmware=root/'firmware.tar'
url='https://fw.gl-inet.com/firmware/mt3000/release/mt3000-4.8.1-0819-1755615825.tar'
if not firmware.exists():urllib.request.urlretrieve(url,firmware)
assert hashlib.sha256(firmware.read_bytes()).hexdigest()=='ee038ee0f399c1454cc660dd47811b44697f5304e0f61af145c7dca6817d0e5c'
with tarfile.open(firmware) as archive:
 (root/'rootfs').write_bytes(archive.extractfile('sysupgrade-glinet_gl-mt3000/root').read())
def cat(path):return subprocess.check_output(['unsquashfs','-cat',str(root/'rootfs'),path])
menu=json.loads(cat('usr/share/oui/menu.d/adguardhome.json'))
assert menu['parent']=='applications' and menu['level']==2
app=gzip.decompress(cat('www/js/app.73f13df2.js.gz'))
assert hashlib.sha256(app).hexdigest()=='0409574b320a74de904a690df723134fc07471cddf5d622691ebbaa403116705'
for contract in (b'/views/gl-sdk4-ui-',b'.common.js',b'eval(res.data)',b'$rpcRequest'):assert contract in app,contract
print('Official MT3000 4.8.1 menu and evaluated-view loader contracts verified')
