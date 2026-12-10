"""Verify native identity observer against the exact APK, not a runtime test."""
from pathlib import Path
import sys, zipfile, hashlib
from verify_spotify_navigation import Dex, ops, EXPECTED_APK
p=Path(sys.argv[1])
with p.open('rb') as f: assert hashlib.file_digest(f,'sha256').hexdigest()==EXPECTED_APK
with zipfile.ZipFile(p) as z: d=Dex(z.read('classes.dex'))
cls=next(cd for name,_,cd in d.classes() if name=='Lp/w5m1;')
methods={d.method(i):(flags,off) for i,flags,off in d.methods(cls)}
ctor='Lp/w5m1;-><init>(Lp/p0a1;Lcom/spotify/appstorage/userdirectory/UserDirectoryCachePaths;)V'
_,off=methods[ctor]
assert d.h(off)==5 and d.h(off+2)==3
code=list(ops(d.code(off))); refs=dict(d.refs(off))
i=next(i for i,(pc,op,a) in enumerate(code) if op==0x6e and refs.get(pc)=='Lcom/spotify/connectivity/auth/NativeSession;->getCanonicalUsername()Ljava/lang/String;')
assert code[i+1][1]==0x0c and code[i+1][2][0]>>8==3
assert code[i-2][1]==0x6e and refs[code[i-2][0]]=='Lp/p0a1;->a()Lcom/spotify/connectivity/auth/NativeSession;'
assert code[0][1]==0x70 and refs[code[0][0]]=='Ljava/lang/Object;-><init>()V'
_,off=methods['Lp/w5m1;->shutdown()V']
assert d.h(off)==1 and d.h(off+2)==1
assert any('NativeUserDirectoryManagerImpl;->destroy()V' in r for _,r in d.refs(off))
print('PASS: real native username read, source session, exact result register, constructor and matching shutdown in original APK')
