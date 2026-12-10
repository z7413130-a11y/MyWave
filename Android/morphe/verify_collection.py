#!/usr/bin/env python3
"""Verify native collection service and wire schema in the exact target APK."""
import sys, zipfile, hashlib
from verify_spotify_navigation import Dex, EXPECTED_APK, ops
with open(sys.argv[1],'rb') as f: assert hashlib.file_digest(f,'sha256').hexdigest()==EXPECTED_APK
base='Lspotify/collection/esperanto/proto/'
method_checks={
 'classes.dex':{
  'Lp/evh;->a('+base+'CollectionAddRemoveItemsRequest;)Lio/reactivex/rxjava3/core/Single;':('spotify.collection_esperanto.proto.CollectionService','Add'),
  'Lp/evh;->c('+base+'CollectionAddRemoveItemsRequest;)Lio/reactivex/rxjava3/core/Single;':('spotify.collection_esperanto.proto.CollectionService','Remove'),
  'Lp/ftc;->g(Lp/qwh;)Lio/reactivex/rxjava3/core/Single;':('spotify.collection_esperanto.proto.CollectionService','Contains')},
 'classes13.dex':{base+'CollectionAddRemoveItemsRequest;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('uri_','items_')},
 'classes2.dex':{base+'CollectionContainsRequest;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('updateThrottling_','uri_','contextUri_'),base+'CollectionContainsResponse;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('status_','found_','banFound_')},
 'classes5.dex':{base+'CollectionAddRemoveItemsResponse;->dynamicMethod(Lp/x860;Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;':('status_',)},
 'classes11.dex':{'Lp/jd20;->b(Ljava/lang/String;Lp/gnn;)Ljava/lang/Object;':('Lp/toh;->t(Ljava/lang/String;)V','Lp/evh;->a('+base+'CollectionAddRemoveItemsRequest;)Lio/reactivex/rxjava3/core/Single;','Lspotify/collection_cosmos/proto/StatusOuterClass$Status;->o()I')}}
with zipfile.ZipFile(sys.argv[1]) as z:
 for filename,checks in method_checks.items():
  d=Dex(z.read(filename));found=set()
  for cls,_,cd in d.classes():
   if cls not in {m.split('->')[0] for m in checks}:continue
   for idx,_,off in d.methods(cd):
    method=d.method(idx)
    if method not in checks:continue
    refs={v for _,v in d.refs(off)};assert set(checks[method])<=refs,(method,set(checks[method])-refs)
    if method.startswith('Lp/jd20;'):
     ref=dict(d.refs(off));code=list(ops(d.code(off)));assert any('StatusOuterClass$Status;->o()I' in ref.get(i,'') and any(op2==0x13 and words[1]==200 for _,op2,words in code[k+1:k+5]) for k,(i,op,_) in enumerate(code))
    found.add(method)
  assert found==set(checks),set(checks)-found
print('PASS: target APK collection Add, Remove, Contains, protobuf field order and status 200 check')
