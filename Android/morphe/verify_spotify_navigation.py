#!/usr/bin/env python3
"""Read-only ABI verifier for the exact Spotify APK used for MyWave 0.6.0 research.
No APK modifications, no network, no Android SDK, no third-party dependencies.
Usage: python verify_spotify_navigation.py path/to/spotify.apk
"""
import argparse
import hashlib
import struct
import zipfile
import re
from pathlib import Path

EXPECTED_APK = '997b1abe9c5f47df677d3d2d8ec05d5333e968fa89f51cc1cddfc03aad7ec82c'

class Dex:
    def __init__(self, data):
        self.data = data
        if not data.startswith(b'dex\n'):
            raise ValueError('Not a DEX file')
        self.u = lambda p: struct.unpack_from('<I', data, p)[0]
        self.h = lambda p: struct.unpack_from('<H', data, p)[0]
        ns, so, nt, to, self.np, self.po, self.nf, self.fo, self.nm, self.mo, self.nc, self.co = struct.unpack_from('<12I', data, 56)
        self.strings = []
        for i in range(ns):
            _, p = self.leb(self.u(so + i * 4))
            self.strings.append(data[p:data.index(0,p)].decode('utf-8', 'replace'))
        self.types = [self.strings[self.u(to + i * 4)] for i in range(nt)]
    def leb(self,p):
        n=0;k=0
        while True:
            b=self.data[p];p+=1;n|=(b&127)<<k;k+=7
            if b<128:return n,p
    def proto(self,i):
        _,r,a=struct.unpack_from('<III',self.data,self.po+i*12)
        return '('+(''.join(self.types[self.h(a+4+2*j)] for j in range(self.u(a))) if a else '')+')'+self.types[r]
    def method(self,i):
        c,p,n=struct.unpack_from('<HHI',self.data,self.mo+i*8)
        return self.types[c]+'->'+self.strings[n]+self.proto(p)
    def field(self,i):
        c,t,n=struct.unpack_from('<HHI',self.data,self.fo+i*8)
        return self.types[c]+'->'+self.strings[n]+':'+self.types[t]
    def classes(self):
        for i in range(self.nc):
            c,_,sup,_,_,_,cd,_=struct.unpack_from('<8I',self.data,self.co+i*32)
            yield self.types[c], self.types[sup] if sup!=0xffffffff else '', cd
    def methods(self,cd):
        if not cd:return
        p=cd;sizes=[]
        for _ in range(4):
            v,p=self.leb(p);sizes.append(v)
        for _ in range(sum(sizes[:2])):
            _,p=self.leb(p);_,p=self.leb(p)
        for size in sizes[2:]:
            idx=0
            for _ in range(size):
                diff,p=self.leb(p);idx+=diff
                flags,p=self.leb(p);off,p=self.leb(p)
                yield idx,flags,off
    def code(self,off):
        count=self.u(off+12)
        return struct.unpack_from('<%dH'%count,self.data,off+16)
    def refs(self,off):
        for i,op,a in ops(self.code(off)):
            if op in [0x1a,0x1b]:
                yield i,self.strings[a[1] if op==0x1a else a[1]+(a[2]<<16)]
            elif 0x52<=op<=0x6d:
                yield i,self.field(a[1])
            elif 0x6e<=op<=0x72 or 0x74<=op<=0x78:
                yield i,self.method(a[1])

def ops(c):
    i=0
    while i<len(c):
        a=c[i];op=a&255;size=1
        if op==0 and a>>8:
            k=a>>8
            if k==1:size=4+2*c[i+1]
            elif k==2:size=2+4*c[i+1]
            elif k==3:size=4+(c[i+1]*(c[i+2]+(c[i+3]<<16))+1)//2
        elif op in [0x03,0x06,0x09,0x14,0x17,0x1b,0x24,0x25,0x26,0x2a,0x2b,0x2c] or 0x6e<=op<=0x72 or 0x74<=op<=0x78 or op in [0xfc,0xfd]:size=3
        elif op==0x18:size=5
        elif op in [0xfa,0xfb]:size=4
        elif op in [2,5,8,0x13,0x15,0x16,0x19,0x1a,0x1c,0x1f,0x20,0x22,0x23,0x29,0xfe,0xff] or 0x2d<=op<=0x3d or 0x44<=op<=0x6d or 0x90<=op<=0xaf or 0xd0<=op<=0xe2:size=2
        if i+size>len(c):raise ValueError('Truncated DEX instruction')
        yield i,op,c[i:i+size];i+=size

CHECKS = {
    'classes2.dex': {
        'Lp/pgq0;-><clinit>()V': ['HOME','SEARCH','YOUR_LIBRARY','PREMIUM','CREATE'],
        'Lp/rip0;->a(Lp/kip0;)Lp/neq0;': ['Lp/neq0;-><init>(Lp/ldz;ILp/djo1;Lp/meq0;ZLp/ghf1;)V'],
        'Lp/peq0;-><init>(Lp/neq0;Lp/neq0;Lp/neq0;Lp/neq0;Lp/neq0;)V': ['Lp/peq0;->a:Ljava/util/LinkedHashSet;'],
        'Lp/seq0;->a(Lp/vui;Lp/nvk;I)V': ['Lp/beq0;->c:Lp/djo1;','Lp/oeq0;-><init>(Lp/upt0;IILp/ldz;IZZLp/huy;)V','Lp/xkp0;-><init>(Ljava/lang/Object;Ljava/lang/Object;B)V'],
        'Lp/oeq0;->b(Lp/h9i1;Lp/xzo0;Lp/nvk;II)V': ['Lp/oeq0;->e:I','Lp/rji;->Y(Lp/nvk;I)Ljava/lang/String;'],
        'Lp/vdq0;-><init>(Ljava/util/List;Lp/sdq0;)V': ['Lp/vdq0;->a:Ljava/util/List;','Lp/vdq0;->b:Lp/sdq0;'],
    },
    'classes6.dex': {
        'Lp/hyr;-><init>(Lp/duh0;Z)V': ['Lp/pgq0;->a:Lp/pgq0;','Lp/pgq0;->b:Lp/pgq0;','Lp/pgq0;->c:Lp/pgq0;','Lp/hyr;->b:Ljava/lang/Object;','Lp/hyr;->c:Ljava/lang/Object;','Lp/hyr;->d:Ljava/lang/Object;'],
    },
    'classes5.dex': {
        'Lp/l3l0;->invoke()Ljava/lang/Object;': ['Lp/rip0;->a(Lp/kip0;)Lp/neq0;','Lp/peq0;-><init>(Lp/neq0;Lp/neq0;Lp/neq0;Lp/neq0;Lp/neq0;)V'],
    },
    'classes8.dex': {
        'Lp/u59;->invokeSuspend(Ljava/lang/Object;)Ljava/lang/Object;': ['Lp/rip0;-><init>(Lp/kip0;Lp/kip0;Lp/kip0;Lp/kip0;Lp/kip0;I)V'],
        'Lp/xkp0;->invoke()Ljava/lang/Object;': ['Lp/seq0;->d:Lp/en50;','Lp/en50;->invoke(Ljava/lang/Object;)Ljava/lang/Object;'],
    },
    'classes.dex': {
        'Lp/apk0;->invoke(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;': ['Lp/vdq0;->a:Ljava/util/List;','Lp/sdq0;->a:Lp/djo1;','Lp/beq0;-><init>(Lp/ldz;ILp/djo1;Lp/meq0;ZLp/aeq0;)V'],
    },
    'classes3.dex': {
        'Lp/vo0;->emit(Ljava/lang/Object;Lp/dnn;)Ljava/lang/Object;': ['Lp/peq0;->a:Ljava/util/LinkedHashSet;','Lp/neq0;->c:Lp/djo1;'],
    },
    'classes4.dex': {
        'Lp/fts1;->a(ILp/ypt0;Lp/j0a0;Lp/zot;Lp/en50;Lp/xzo0;Lp/nvk;I)V': ['Lp/seq0;-><init>(Lp/j0a0;Lp/upt0;Lp/zot;Lp/en50;)V','Lp/seq0;->a(Lp/vui;Lp/nvk;I)V'],
    },
}

# Additional exact model, icon and click-to-router ABI checks for the new native components.
CHECKS['classes2.dex'].update({
    'Lp/djo1;-><init>(Ljava/lang/String;)V': ['Lp/djo1;->a:Ljava/lang/String;'],
    'Lp/neq0;-><init>(Lp/ldz;ILp/djo1;Lp/meq0;ZLp/ghf1;)V': ['Lp/neq0;->a:Lp/ldz;', 'Lp/neq0;->b:I', 'Lp/neq0;->c:Lp/djo1;', 'Lp/neq0;->f:Lp/ghf1;'],
    'Lp/fjo1;-><clinit>()V': ['spotify:home', 'spotify:find', 'spotify:collection', 'Lp/fjo1;->z0:Lp/djo1;', 'Lp/fjo1;->A1:Lp/djo1;', 'Lp/fjo1;->q2:Lp/djo1;'],
    'Lp/ajp0;->k(Lp/mhq0;Landroid/os/Bundle;)V': ['Lp/nhq0;->a(Lp/mhq0;)Landroid/content/Intent;', 'Lp/eh0;->a(Landroid/content/Intent;)V'],
    'Lp/ggp0;->a(Landroid/content/Intent;)V': ['Lcom/spotify/music/SpotifyMainActivity;->onNewIntent(Landroid/content/Intent;)V'],
})
CHECKS['classes4.dex'].update({'Lp/hms1;->c(Ljava/lang/Object;)Lp/ihf1;': ['Lp/ihf1;-><init>(Ljava/lang/Object;)V']})
CHECKS['classes6.dex'].update({
    'Lp/po0;->invoke(Ljava/lang/Object;)Ljava/lang/Object;': ['Lp/tdq0;-><init>(Lp/beq0;)V', 'Lp/sxp0;->setValue(Ljava/lang/Object;)V'],
    'Lp/tdq0;-><init>(Lp/beq0;)V': ['Lp/tdq0;->a:Lp/beq0;'],
})
CHECKS['classes7.dex'] = {'Lp/sbz;-><clinit>()V': ['Encore.Vector.Soundwave16', 'Encore.Vector.Soundwave24', 'Lp/sbz;->c:Lp/sbz;'], 'Lp/pa50;->o()Lp/mhq0;': ['Lp/mhq0;-><init>(Ljava/lang/String;Ljava/lang/String;ZZIIZLp/l4b0;Landroid/os/Bundle;Lp/lhq0;)V']}
CHECKS['classes10.dex'] = {'Lp/gf00;->invokeSuspend(Ljava/lang/Object;)Ljava/lang/Object;': ['Lp/tdq0;->a:Lp/beq0;', 'Lp/jus1;->f(Ljava/lang/String;)Lp/pa50;', 'Lp/zkq0;->f(Lp/mhq0;)V']}
CHECKS['classes9.dex'] = {'Lp/nhq0;->a(Lp/mhq0;)Landroid/content/Intent;': ['android.intent.action.VIEW', 'fragment_arguments', 'Lp/mhq0;->a:Ljava/lang/String;']}

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('apk',type=Path)
    args=ap.parse_args()
    with args.apk.open('rb') as f:actual=hashlib.file_digest(f,'sha256').hexdigest()
    if actual!=EXPECTED_APK:raise SystemExit(f'APK SHA-256 mismatch; refusing to certify an unknown build: {actual}')
    print('APK SHA-256:',actual)
    checks=0
    with zipfile.ZipFile(args.apk) as z:
        print('DEX count:',sum(bool(re.fullmatch(r'classes\d*\.dex',n)) for n in z.namelist()))
        for name,targets in CHECKS.items():
            d=Dex(z.read(name));owners={x.split('->')[0] for x in targets};found={}
            for cls,_,cd in d.classes():
                if cls not in owners:continue
                for idx,_,off in d.methods(cd):
                    if not off:continue
                    signature=d.method(idx)
                    if signature in targets:
                        refs=list(d.refs(off)); values={v for _,v in refs}
                        missing=set(targets[signature])-values
                        if missing:raise SystemExit(f'{name} {signature}: missing references {missing}')
                        print(f'{name}: {signature}')
                        for value in targets[signature]:
                            offsets=[hex(i) for i,v in refs if v==value]
                            print(f'  {value}: {", ".join(offsets)}')
                        found[signature]=True;checks+=1
            if set(found)!=set(targets):raise SystemExit(f'{name}: missing methods {set(targets)-set(found)}')
    print(f'PASS: {checks} exact DEX methods and their required references verified.')
    print('Static ABI verification only; does not build, apply or test the MyWave patch.')
if __name__=='__main__':main()
