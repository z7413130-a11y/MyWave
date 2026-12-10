#!/usr/bin/env python3
"""Read-only validation of the stock Wave label and native rendering call in the target APK."""
import hashlib, struct, sys, zipfile
from pathlib import Path
from verify_spotify_navigation import Dex, EXPECTED_APK, ops
apk=Path(sys.argv[1])
with apk.open('rb') as f: assert hashlib.file_digest(f,'sha256').hexdigest()==EXPECTED_APK, 'Wrong Spotify build'
with zipfile.ZipFile(apk) as z:
    b=z.read('resources.arsc')
    dex=Dex(z.read('classes2.dex'))
    resolver=Dex(z.read('classes.dex'))
u=lambda p:struct.unpack_from('<I',b,p)[0]
h=lambda p:struct.unpack_from('<H',b,p)[0]
def chunks(start,end):
    while start+8<=end:
        typ,hs,sz=struct.unpack_from('<HHI',b,start)
        assert sz>=hs>=8 and start+sz<=end
        yield start,typ,hs,sz
        start+=sz

def pool(o):
    flags=u(o+16);start=u(o+20)+o
    def l8(p):
        x=b[p];return (((x&127)<<8)|b[p+1],p+2) if x&128 else (x,p+1)
    def l16(p):
        x=h(p);return (((x&32767)<<16)|h(p+2),p+4) if x&32768 else (x,p+2)
    def get(i):
        p=start+u(o+h(o+2)+i*4)
        if flags&256:
            _,p=l8(p);n,p=l8(p);return b[p:p+n].decode('utf8','replace')
        n,p=l16(p);return b[p:p+n*2].decode('utf-16le','replace')
    return get
strings=pool(12);actual={}
for o,typ,hs,sz in chunks(h(2),u(4)):
    if typ!=0x200 or u(o+8)!=0x7f:continue
    types=pool(o+u(o+268));keys=pool(o+u(o+276))
    for x,xt,xh,xs in chunks(o+hs,o+sz):
        if xt!=0x201 or b[x+8]!=0x12:continue
        assert types(0x11)=='string'
        cfg=b[x+20:x+xh];lang=cfg[8:10].decode('ascii','replace').strip('\0');country=cfg[10:12].decode('ascii','replace').strip('\0')
        if (lang,country) not in [('',''),('ru','')]:continue
        flags=b[x+9];cnt=u(x+12);start=u(x+16);idx=0x1cfb
        if flags&1:
            offsets=[h(x+xh+i*4+2)*4 for i in range(cnt) if h(x+xh+i*4)==idx]
            if not offsets:continue
            off=offsets[0]
        elif idx>=cnt:continue
        elif flags&2:
            off=h(x+xh+idx*2)*4
            if off==0xffff*4:continue
        else:
            off=u(x+xh+idx*4)
            if off==0xffffffff:continue
        e=x+start+off;esize=h(e);ef=h(e+2);key=u(e+4)
        assert not ef&9 and keys(key)=='mixing_transition_wave'
        v=e+esize
        assert b[v+3]==3
        actual[(lang,country)]=strings(u(v+4))
assert actual=={('',''):'Wave',('ru',''):'Вейв'},actual
print('PASS: existing resource 0x7f121cfb mixing_transition_wave: default Wave, Russian Вейв')
def method(d,owner,sig):
    for c,_,cd in d.classes():
        if c==owner:
            for i,fl,off in d.methods(cd):
                if d.method(i)==sig:return fl,off
    raise AssertionError(sig)
_,off=method(dex,'Lp/oeq0;','Lp/oeq0;->b(Lp/h9i1;Lp/xzo0;Lp/nvk;II)V')
assert dex.h(off)==27
ins=list(ops(dex.code(off)))
hits=[j for j,(_,op,a) in enumerate(ins) if op==0x71 and dex.method(a[1])=='Lp/rji;->Y(Lp/nvk;I)Ljava/lang/String;']
assert len(hits)==1
j=hits[0];assert ins[j][2][0]>>12==2 and ins[j][2][2]==0x0060
assert ins[j-1][1]==0x52 and dex.field(ins[j-1][2][1])=='Lp/oeq0;->e:I'
assert ins[j+1][1]==0x0c
fl,_=method(resolver,'Lp/rji;','Lp/rji;->Y(Lp/nvk;I)Ljava/lang/String;')
assert fl&9==9
print('PASS: native bottom tab label resolver has exact registers v0/v6; stock method public static')
print('Read-only checks; not an APK patching or device test.')
