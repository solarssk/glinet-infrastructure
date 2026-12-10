import hashlib,io,pathlib,tarfile,unittest
ROOT=pathlib.Path(__file__).resolve().parents[1]
class Packages(unittest.TestCase):
 def test_layout_and_defaults(self):
  packages=list((ROOT/'dist').glob('*.ipk'));self.assertGreaterEqual(len(packages),4)
  for p in packages:
   with tarfile.open(p) as outer:
    names=[n.removeprefix('./') for n in outer.getnames()];self.assertEqual(set(names),{'debian-binary','control.tar.gz','data.tar.gz'})
    with tarfile.open(fileobj=io.BytesIO(outer.extractfile('./control.tar.gz').read())) as ctl:
     control=ctl.extractfile('./control').read().decode();self.assertIn('Version: '+(ROOT/'VERSION').read_text().strip()+'-1',control)
    with tarfile.open(fileobj=io.BytesIO(outer.extractfile('./data.tar.gz').read())) as data:
     for m in data:
      self.assertEqual(m.uid,0);self.assertEqual(m.gid,0);self.assertNotIn('..',m.name.split('/'));self.assertFalse(m.issym())
     if p.name.startswith('glinet-infrastructure_'):
      config=data.extractfile('./etc/config/glinfra').read().decode();self.assertIn("option mcp_enabled '0'",config);self.assertIn("option management_ip ''",config)
      self.assertFalse(any(n.endswith(('token','id_ecdsa.pem','inventory.yaml')) for n in data.getnames()))
 def test_manifest(self):
  for line in (ROOT/'dist/SHA256SUMS').read_text().splitlines():
   digest,name=line.split('  ');self.assertEqual(digest,hashlib.sha256((ROOT/'dist'/name).read_bytes()).hexdigest())
if __name__=='__main__':unittest.main()
