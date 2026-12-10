"""Verify exact original Spotify 9.2.4.2644 local PCM write ABI, read-only."""
import sys,zipfile
from verify_spotify_navigation import Dex,ops
with zipfile.ZipFile(sys.argv[1]) as z:
    d=Dex(z.read('classes2.dex'))
    target='Lcom/spotify/playbacknative/AudioDriver;->write([BI)I'
    found=[]
    for cls,_,cd in d.classes():
        if cls!='Lcom/spotify/playbacknative/AudioDriver;':continue
        for i,_,off in d.methods(cd):
            if d.method(i)==target:found.append(off)
    assert len(found)==1
    off=found[0];assert d.h(off)==8
    instructions=list(ops(d.code(off)))
    calls=[(j,a) for j,(_,op,a) in enumerate(instructions) if op==0x6e and d.method(a[1])=='Landroid/media/AudioTrack;->write(Ljava/nio/ByteBuffer;II)I']
    assert len(calls)==1
    j,a=calls[0];assert a[0]==0x406e and a[2]==0x1760
    assert instructions[j+1][1]==0x0a and instructions[j+1][2][0]==0x60a
    assert any(op==0x71 and d.method(a[1])=='Ljava/nio/ByteBuffer;->wrap([B)Ljava/nio/ByteBuffer;' for _,op,a in instructions[:j])
    print('PASS: PCM driver method, 8 registers, exact original AudioTrack.write, register arguments v0/v6/v7/v1, move-result v6, wrapped PCM input')
