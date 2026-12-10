#!/usr/bin/env python3
"""Read-only check of the actual native widgets used by 0.7.5 against the target APK."""
from pathlib import Path
import hashlib,sys,zipfile,struct
from verify_spotify_navigation import Dex, EXPECTED_APK
apk=Path(sys.argv[1])
with apk.open('rb') as f: assert hashlib.file_digest(f,'sha256').hexdigest()==EXPECTED_APK, 'Wrong Spotify build'
classes={
 'Lcom/spotify/encoremobile/component/listrow/EncoreListRow;':['<init>(Landroid/content/Context;)V','c(Lp/l6d1;)Landroid/view/View;','addView(Landroid/view/View;ILandroid/view/ViewGroup$LayoutParams;)V'],
 'Lcom/spotify/encoremobile/component/slottextview/EncoreTitleView;':['<init>(Landroid/content/Context;)V'],
 'Lcom/spotify/encoremobile/component/slottextview/EncoreSubtitleView;':['<init>(Landroid/content/Context;)V'],
 'Lcom/spotify/encoremobile/component/textview/EncoreTextView;':['<init>(Landroid/content/Context;)V'],
 'Lcom/spotify/encoremobile/component/buttons/EncoreButton;':['<init>(Landroid/content/Context;)V'],
 'Landroidx/appcompat/widget/SwitchCompat;':['<init>(Landroid/content/Context;)V','setShowText(Z)V','setTrackTintList(Landroid/content/res/ColorStateList;)V','setThumbTintList(Landroid/content/res/ColorStateList;)V'],
 'Lcom/google/android/material/textfield/TextInputEditText;':['<init>(Landroid/content/Context;)V'],
 'Lp/tus1;':['t(Landroid/view/View;Landroid/view/View;)V'],
 'Lp/l6d1;':['<clinit>()V'],
 'Lp/sbz;':['<clinit>()V'],
 'Lp/g9i0;':['<init>(ILp/djo1;Ljava/util/List;Lp/ldz;Ljava/lang/String;Ljava/lang/String;)V'],
}
found=set(); checks=0
with zipfile.ZipFile(apk) as z:
 for name in z.namelist():
  if not name.endswith('.dex'):continue
  d=Dex(z.read(name))
  for cls,sup,cd in d.classes():
   if cls not in classes:continue
   found.add(cls);methods={d.method(i).split('->')[1]:(flags,off) for i,flags,off in d.methods(cd)}
   for sig in classes[cls]:
    assert sig in methods,(cls,sig);checks+=1
    if not sig.startswith('<clinit>'):assert methods[sig][0]&1,(cls,sig,'not public')
   if cls=='Lp/sbz;':
    assert sup=='Lp/ldz;';refs=[r for _,r in d.refs(methods['<clinit>()V'][1])];assert 'Encore.Vector.Soundwave24' in refs and 'Lp/sbz;->c:Lp/sbz;' in refs;checks+=1
   if cls=='Lp/l6d1;':
    refs=[r for _,r in d.refs(methods['<clinit>()V'][1])];assert {'Title','Subtitle','Trailing'}<=set(refs);checks+=1
   if 'listrow/EncoreListRow;' in cls:
    refs=[r for _,r in d.refs(methods['addView(Landroid/view/View;ILandroid/view/ViewGroup$LayoutParams;)V'][1])];assert 'Lp/tus1;->t(Landroid/view/View;Landroid/view/View;)V' in refs;checks+=1
   if cls=='Lp/tus1;':
    refs=[r for _,r in d.refs(methods[classes[cls][0]][1])];assert 'Landroid/view/ViewGroup;->removeViewInLayout(Landroid/view/View;)V' in refs and 'Landroid/view/ViewGroup;->addView(Landroid/view/View;ILandroid/view/ViewGroup$LayoutParams;)V' in refs;checks+=1
assert found==set(classes),(set(classes)-found)
print(f'PASS: {checks} exact APK widget, Soundwave and slot ABI checks; actual device layout not tested')
