#!/usr/bin/env python3
import sys, zipfile, struct, hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from verify_spotify_navigation import Dex, EXPECTED_APK, ops
apk=Path(sys.argv[1])
with apk.open('rb') as f: assert hashlib.file_digest(f,'sha256').hexdigest()==EXPECTED_APK
want={
 'Lp/mlh;-><init>(Lp/mv60;Lp/raq0;Lp/mjm;Lp/y730;)V',
 'Lp/t3i;->a(Lp/gkj0;Lp/zd50;)V','Lp/raq0;->a(Lp/hs7;Ljava/lang/String;)Lp/zd50;',
 'Lp/gkj0;->match(Ljava/lang/Object;)Z','Lp/gkj0;->description()Ljava/lang/String;',
 'Lp/hs7;->h(Landroid/content/Intent;Lp/u0a1;)Lio/reactivex/rxjava3/core/Single;',
 'Lp/naq0;-><init>(Landroid/os/Bundle;Ljava/lang/Class;)V',
 'Lp/o950;-><init>()V','Lp/o950;->y0(Landroid/view/LayoutInflater;Landroid/view/ViewGroup;Landroid/os/Bundle;)Landroid/view/View;',
 'Lp/o950;->A0()V','Lp/ka50;->B(Landroid/content/Context;)Ljava/lang/String;',
 'Lp/jd30;->R()Lp/kd30;','Lp/ebu0;->d()Lp/fbu0;','Lp/ka50;->s()Ljava/lang/String;',
 'Lp/bjo1;->getViewUri()Lp/djo1;','Lp/f3f;->m()Lp/fbu0;',
 'Lp/kd30;-><init>(Ljava/lang/String;)V','Lp/djo1;-><init>(Ljava/lang/String;)V',
 'Lp/vre;->f(Lp/g571;)Ljava/util/List;','Lp/f4i;->a(Lp/g571;)Z',
 'Lp/lxk;->a(Ljava/lang/ClassLoader;Ljava/lang/String;)Lp/o950;','Lp/ha50;->a(Ljava/lang/ClassLoader;Ljava/lang/String;)Lp/o950;',
}
found=set()
with zipfile.ZipFile(apk) as z:
 for filename in z.namelist():
  if not filename.startswith('classes') or not filename.endswith('.dex'):continue
  d=Dex(z.read(filename))
  for cls,_,cd in d.classes():
   if cls not in {x.split('->')[0] for x in want}:continue
   for idx,flags,off in d.methods(cd):
    m=d.method(idx)
    if m not in want:continue
    found.add(m);print(filename,m)
    if m.startswith('Lp/mlh;-><init>'):
     assert struct.unpack_from('<HH',d.data,off)==(5,5)
     code=list(ops(d.code(off))); i,op,a=code[-2]
     assert op==0x5b and a[0]==0x015b and d.field(a[1])=='Lp/mlh;->e:Ljava/lang/Object;'
     assert code[-1][1]==0x0e
     print('  verified insertion immediately after storing native registry v1; factory p2')
assert found==want, want-found
print(f'PASS: {len(found)} exact route and fragment signatures; constructor insertion registers verified.')
print('Static check only, not a DEX assembly, route execution or device test.')
