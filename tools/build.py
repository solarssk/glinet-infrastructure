#!/usr/bin/env python3
# Deterministic opkg IPKs. Native binaries are supplied by the pinned Go build.
import argparse,gzip,hashlib,io,json,os,pathlib,shutil,tarfile
ROOT=pathlib.Path(__file__).resolve().parents[1]
BUILD_ROOT=ROOT/'build'
VERSION=(ROOT/'VERSION').read_text().strip()+'-1'
ARCHES={'aarch64_cortex-a53':'arm64','aarch64_cortex-a53_neon-vfpv4':'arm64','x86_64':'amd64'}
DEPS='libc, procd, uci, ubus, lua, libuci-lua, libubus-lua, luci-lib-jsonc, iptables, ip6tables, iptables-mod-nat-extra, iptables-mod-extra, flock, ip-full, coreutils-stat, prometheus-node-exporter-lua, openssl-util, usign, curl, ca-bundle'
def archive(files):
 b=io.BytesIO()
 with tarfile.open(fileobj=b,mode='w',format=tarfile.USTAR_FORMAT) as tar:
  directories=set()
  for name in files:
   for parent in pathlib.PurePosixPath(name).parents:
    if str(parent)!='.': directories.add(str(parent))
  for name in sorted(directories):
   info=tarfile.TarInfo('./'+name+'/');info.type=tarfile.DIRTYPE;info.mode=0o755;info.mtime=0;info.uid=info.gid=0;info.uname=info.gname='root';tar.addfile(info)
  for name,(data,mode) in sorted(files.items()):
   info=tarfile.TarInfo('./'+name);info.size=len(data);info.mode=mode;info.mtime=0;info.uid=info.gid=0;info.uname=info.gname='root';tar.addfile(info,io.BytesIO(data))
 return gzip.compress(b.getvalue(),mtime=0)
def tree(path):
 return {str(p.relative_to(path)):(p.read_bytes(),p.stat().st_mode&0o777) for p in path.rglob('*') if p.is_file()}
def package(name,arch,data,depends,scripts=None,conffiles=()):
 control={'control':(f'Package: {name}\nVersion: {VERSION}\nArchitecture: {arch}\nMaintainer: solarssk\nSection: admin\nPriority: optional\nDepends: {depends}\nDescription: Configurable GL.iNet infrastructure services\nSource: https://github.com/solarssk/glinet-mcp-metrics\n'.encode(),0o644)}
 if conffiles: control['conffiles']=('\n'.join(conffiles).encode()+b'\n',0o644)
 for k,v in (scripts or {}).items():control[k]=(v.encode(),0o755)
 outer={'debian-binary':(b'2.0\n',0o644),'control.tar.gz':(archive(control),0o644),'data.tar.gz':(archive(data),0o644)}
 dest=ROOT/'dist'/f'{name}_{VERSION}_{arch}.ipk';dest.parent.mkdir(exist_ok=True);dest.write_bytes(archive(outer));return dest
BACKEND_PRE=r'''#!/bin/sh
[ -n "$IPKG_INSTROOT" ] && exit 0
set -eu
[ ! -x /sbin/fw4 ] || { echo 'fw4 unsupported' >&2; exit 1; }
[ -z "$(uci changes firewall)" ] || { echo 'Commit or revert pending firewall UCI changes first' >&2; exit 1; }
'''
POST=r'''#!/bin/sh
[ -n "$IPKG_INSTROOT" ] && exit 0
set -eu
mkdir -p /etc/glinfra
chmod 700 /etc/glinfra
/usr/libexec/glinfra/config migrate-mcp-host
/etc/init.d/glinfra enable
# Our include runs after fw3 reload; it does not edit the vendor rules.
uci -q get firewall.glinfra >/dev/null && exit 0
uci set firewall.glinfra=include
uci set firewall.glinfra.path=/usr/libexec/glinfra/refresh-origin.sh
uci set firewall.glinfra.reload=1
uci commit firewall
exit 0
'''
PRE=r'''#!/bin/sh
[ -n "$IPKG_INSTROOT" ] && exit 0
set -eu
[ -z "$(uci changes firewall)" ] || { echo 'Commit or revert pending firewall edits before removal' >&2; exit 1; }
# opkg passes upgrade when replacing a package: retain key, UCI and secrets.
/etc/init.d/glinfra stop || exit 1
if [ "${1:-}" != upgrade ]; then
 /etc/init.d/glinfra disable
 /usr/libexec/glinfra/remove-key
 uci -q delete firewall.glinfra || :
 uci commit firewall
fi
'''
NATIVE_PRE=r'''#!/bin/sh
[ -n "$IPKG_INSTROOT" ] && exit 0
set -eu
[ -d /usr/share/oui/menu.d ] && [ -d /www/views ] || exit 1
ubus -v list gl-session 2>/dev/null | grep -q session || exit 1
'''
def main():
 p=argparse.ArgumentParser();p.add_argument('--arch',choices=ARCHES,required=True);a=p.parse_args()
 fleet=(BUILD_ROOT/f'mcp-ssh-fleet-{ARCHES[a.arch]}').resolve(strict=True)
 if fleet.parent != BUILD_ROOT.resolve():
  p.error('Fleet binary must be built in the repository build directory')
 backend=tree(ROOT/'files');backend['usr/share/glinfra/version']=(VERSION.encode()+b'\n',0o644)
 backend['etc/glinfra/release.pub']=((ROOT/'keys/release.pub').read_bytes(),0o644)
 package('glinet-infrastructure','all',backend,DEPS,{'preinst':BACKEND_PRE,'postinst':POST,'prerm':PRE},['/etc/config/glinfra','/etc/glinfra/release.pub'])
 notices=(ROOT/'licenses/mcp-ssh-fleet.txt').read_text()+'\n'
 for f in sorted((ROOT/'build/mcp-ssh-fleet/vendor').rglob('*')):
  if f.is_file() and (f.name.upper().startswith(('LICENSE','LICENCE','COPYING','NOTICE'))):
   notices+='\n--- '+str(f.relative_to(ROOT/'build/mcp-ssh-fleet'))+' ---\n'+f.read_text(errors='replace')+'\n'
 package('glinet-infrastructure-mcp',a.arch,{'usr/bin/mcp-ssh-fleet':(fleet.read_bytes(),0o755),'usr/share/glinfra/mcp-LICENSES.txt':(notices.encode(),0o644)},'libc, glinet-infrastructure')
 native=tree(ROOT/'native')
 css,mode=native.pop('www/views/glinfra.css')
 css_name=f"glinfra.{hashlib.sha256(css).hexdigest()[:12]}.css"
 native[f'www/views/{css_name}']=(css,mode)
 view=(ROOT/'ui/native.js').read_bytes().replace(b'/views/glinfra.css',f'/views/{css_name}'.encode())
 native['www/views/gl-sdk4-ui-glinfra.common.js.gz']=(gzip.compress(b'(function () { const module = {exports: {}};\n'+view+b'\nreturn module.exports; }())\n',mtime=0),0o644)
 package('gl-sdk4-ui-glinfra','all',native,'glinet-infrastructure, gl-sdk4-ui-core, gl-oui-rpc',{'preinst':NATIVE_PRE})
 package('luci-app-glinfra','all',tree(ROOT/'luci'),'glinet-infrastructure, luci-compat')
 files=sorted((ROOT/'dist').glob('*.ipk'))
 (ROOT/'dist/SHA256SUMS').write_text(''.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.name+'\n' for f in files))
 print('\n'.join(str(f) for f in files))
if __name__=='__main__':main()
