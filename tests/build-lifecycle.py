#!/usr/bin/env python3
"""Build throwaway newer versions to exercise opkg upgrade and downgrade."""
import importlib.util,pathlib,shutil,sys
root=pathlib.Path(__file__).resolve().parents[1]
arch,fleet=sys.argv[1],str(pathlib.Path(sys.argv[2]).resolve())
spec=importlib.util.spec_from_file_location('packager',root/'tools/build.py');module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
base=(root/'VERSION').read_text().strip();major,minor,patch=map(int,base.split('.'))
for offset in (1,2,3):
 version=f'{major}.{minor}.{patch+offset}'
 fixture=root/'build/fixtures'/str(offset)
 fixture.mkdir(parents=True,exist_ok=True)
 for directory in ('files','native','luci','ui','licenses','keys'):
  shutil.copytree(root/directory,fixture/directory,dirs_exist_ok=True)
 if offset==3:
  runner=fixture/'files/usr/libexec/glinfra/run';runner.write_text('#!/bin/sh\nexit 1\n');runner.chmod(0o755)
 module.ROOT=fixture;module.VERSION=version+'-1'
 sys.argv=['build.py','--arch',arch,'--fleet',fleet];module.main()
