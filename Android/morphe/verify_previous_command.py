#!/usr/bin/env python3
"""Validate the actual target Spotify DEX request, not the device command outcome."""
import sys,zipfile,hashlib
from verify_spotify_navigation import Dex,EXPECTED_APK
with open(sys.argv[1],'rb') as f:assert hashlib.file_digest(f,'sha256').hexdigest()==EXPECTED_APK
wanted={
 'classes2.dex':{'Lp/ai10;->g(Lcom/spotify/player/model/command/SkipToPrevTrackCommand;)Lio/reactivex/rxjava3/core/Single;':('spotify.player.esperanto.proto.ContextPlayer','SkipPrev','Lp/me10;->r(Z)V','Lp/me10;->t(Lcom/spotify/player/esperanto/proto/EsCommandOptions$CommandOptions;)V'),
 'Lcom/spotify/player/esperanto/proto/EsRestrictions$Restrictions;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('disallowSkippingPrevReasons_','disallowSwipePrevReasons_')},
 'classes10.dex':{'Lcom/spotify/player/esperanto/proto/EsSkipPrev$SkipPrevRequest;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('options_','allowSeeking_','loggingParams_','track_'),
 'Lcom/spotify/player/esperanto/proto/EsCommandOptions$CommandOptions;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('onlyForPlaybackId_',)}
}
with zipfile.ZipFile(sys.argv[1]) as z:
 for filename,checks in wanted.items():
  d=Dex(z.read(filename));found=set()
  for cls,_,cd in d.classes():
   if cls not in {x.split('->')[0] for x in checks}:continue
   for i,_,off in d.methods(cd):
    m=d.method(i)
    if m not in checks:continue
    refs={v for _,v in d.refs(off)};assert set(checks[m])<=refs,(m,set(checks[m])-refs);found.add(m)
  assert found==set(checks),set(checks)-found
print('PASS: native SkipPrev service, command options, allow-seeking and restriction fields in exact target APK')
