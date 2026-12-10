import json,os,pathlib,subprocess,tempfile,unittest
ROOT=pathlib.Path(__file__).resolve().parents[1]
# Model rule storage, not packet delivery. Runs the real shell script against deterministic CLI doubles.
MODEL=r'''#!/usr/bin/env python3
import os,sys,json,pathlib
root=pathlib.Path(os.environ['LAB']);p=root/'rules.json';s=json.loads(p.read_text()) if p.exists() else {}
family=pathlib.Path(sys.argv[0]).name;a=sys.argv[1:];table='filter'
if '-w' in a:i=a.index('-w');del a[i:i+2]
if '-t' in a:i=a.index('-t');table=a[i+1];del a[i:i+2]
k=family+':'+table;chains=s.setdefault(k,{'INPUT':[['-j','VENDOR']], 'VENDOR':[], 'PREROUTING':[], 'FORWARD':[['-j','ACCEPT']]})
cmd,chain=a[:2];rule=a[2:];rc=0
if cmd=='-S':rc=0 if chain in chains else 1
elif cmd=='-N':
 if chain in chains:rc=1
 else:chains[chain]=[]
elif cmd=='-C':rc=0 if rule in chains.get(chain,[]) else 1
elif cmd in ('-A','-I'):
 if cmd=='-I' and rule and rule[0].isdigit():rule=rule[1:]
 if chain not in chains:rc=1
 elif cmd=='-A':chains[chain].append(rule)
 else:chains[chain].insert(0,rule)
elif cmd=='-D':
 if rule in chains.get(chain,[]):chains[chain].remove(rule)
 else:rc=1
elif cmd=='-F':
 if chain in chains:chains[chain]=[]
 else:rc=1
elif cmd=='-X':
 if chain in chains and not chains[chain]:del chains[chain]
 else:rc=1
else:raise AssertionError(a)
p.write_text(json.dumps(s));sys.exit(rc)
'''
class Firewall(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.root=pathlib.Path(self.tmp.name)
  for name in ('iptables','ip6tables'):
   p=self.root/name;p.write_text(MODEL);p.chmod(0o755)
  p=self.root/'ip';p.write_text('#!/bin/sh\ncat "$LAB/address"\n');p.chmod(0o755)
  p=self.root/'netstat';p.write_text('#!/bin/sh\nexit 0\n');p.chmod(0o755)
  self.address('192.0.2.2');self.env=os.environ|{'LAB':str(self.root),'PATH':str(self.root)+':'+os.environ['PATH']}
  library=self.root/'common.sh';library.write_text('''load_config() { enabled=1; device=br-lan; management_ip=192.0.2.1; metrics_enabled=1; metrics_port=9100; mcp_enabled=1; mcp_port=8000; }
address() { ip -4 addr show dev "$device" | awk '/inet / {split($2,a,"/");print a[1];exit}'; }
''')
  source=(ROOT/'files/usr/libexec/glinfra/refresh-origin.sh').read_text().replace('/usr/libexec/glinfra/common.sh',str(library)).replace('/var/lock/glinfra-origin.lock',str(self.root/'lock')).replace('/etc/init.d/glinfra restart','echo restart >> "$LAB/restarts"')
  self.script=self.root/'refresh';self.script.write_text(source)
 def tearDown(self):self.tmp.cleanup()
 def address(self,value):(self.root/'address').write_text('    inet '+value+'/24 scope global br-lan\n')
 def run_script(self,*args):subprocess.run(['sh',str(self.script),*args],env=self.env,check=True,timeout=10)
 def rules(self):return json.loads((self.root/'rules.json').read_text())
 def test_idempotent_change_and_cleanup(self):
  self.run_script();first=self.rules();self.run_script();self.assertEqual(first,self.rules())
  self.assertIn(['-j','VENDOR'],first['iptables:filter']['INPUT'])
  self.assertEqual(first['iptables:filter']['FORWARD'],[['-j','ACCEPT']])
  self.assertEqual(first['ip6tables:filter']['GLINFRA_GUARD'][0][-1],'DROP')
  self.assertNotIn('GLINFRA_TRANSITION',first['iptables:filter'])
  self.address('192.0.2.3');self.run_script('reconcile');second=self.rules()
  self.assertEqual(second['iptables:nat']['GLINFRA_DNAT'][0][-1],'192.0.2.3')
  self.assertEqual((self.root/'restarts').read_text(),'restart\n')
  self.run_script('remove');self.run_script('remove')
  for table in self.rules().values():self.assertFalse(any(k.startswith('GLINFRA_') for k in table))
  self.assertEqual(self.rules()['iptables:filter']['INPUT'],[['-j','VENDOR']])
 def test_no_ip_still_guards_and_no_dnat(self):
  (self.root/'address').write_text('');self.run_script('reconcile')
  self.assertEqual(self.rules()['iptables:nat']['GLINFRA_DNAT'],[])
  self.assertTrue(self.rules()['iptables:filter']['GLINFRA_GUARD'])
if __name__=='__main__':unittest.main()
