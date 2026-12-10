package app.spicetify.extension.spotify.extensions;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

/** Wire-preserving queue adapter. Never clear or reorder non-owned entries. */
final class MyWaveQueue {
    static final int CAP = 1000;
    static final class Entry {
        final byte[] raw; String uri="", uid="", provider="";
        Entry(byte[] raw) throws IOException {
            this.raw=raw; Wire.Reader r=new Wire.Reader(raw);
            while(r.next()) { if(r.field()==1) { Wire.Reader t=r.message(); while(t.next()) { if(t.field()==1)uri=t.string();else if(t.field()==2)uid=t.string();else t.skip(); } } else if(r.field()==4)provider=r.string();else r.skip(); }
        }
        String key(){return uri+"\n"+uid;}
    }
    final List<Entry> next=new ArrayList<>(),prev=new ArrayList<>();
    long revision;boolean hasRevision;
    static byte[] stateRequest(){Wire.Writer cap=new Wire.Writer();cap.varint(1,CAP);Wire.Writer req=new Wire.Writer();req.message(1,cap);req.message(2,cap);return req.toByteArray();}
    static MyWaveQueue parse(byte[] raw) throws IOException {
        MyWaveQueue q=new MyWaveQueue();Wire.Reader r=new Wire.Reader(raw);
        while(r.next()){if(r.field()==20)q.prev.add(new Entry(r.bytes()));else if(r.field()==21)q.next.add(new Entry(r.bytes()));else if(r.field()==25&&r.type()==0){q.hasRevision=true;q.revision=r.varint();}else r.skip();}return q;
    }
    /** Native SkipPrevRequest{1 options{4 only_for_playback_id}, 2 allow_seeking}.
     * Checked against EsSkipPrev$SkipPrevRequest and EsCommandOptions in the target APK. */
    static byte[] previousRequest(byte[] playbackId){
        Wire.Writer request=new Wire.Writer();
        if(playbackId!=null&&playbackId.length>0){Wire.Writer options=new Wire.Writer();options.bytes(4,playbackId);request.message(1,options);}
        request.bool(2,false);return request.toByteArray();
    }
    /** Respect native ContextPlayerState context and playback restrictions. */
    static String previousUnavailable(byte[] raw)throws IOException{
        Wire.Reader state=new Wire.Reader(raw);
        while(state.next()){
            if(state.field()!=4&&state.field()!=18){state.skip();continue;}
            Wire.Reader restrictions=state.message();
            while(restrictions.next()){
                if(restrictions.field()==6||restrictions.field()==40){
                    if(!restrictions.string().isEmpty())return "Spotify: переход к предыдущему треку ограничен текущим режимом воспроизведения";
                }else restrictions.skip();
            }
        }
        return null;
    }
    static byte[] add(String uri){Wire.Writer track=new Wire.Writer();track.string(1,uri);Wire.Writer req=new Wire.Writer();req.message(1,track);return req.toByteArray();}
    byte[] remove(Set<String> keys)throws IOException{
        if(!hasRevision||prev.size()>=CAP||next.size()>=CAP)throw new IOException("Queue snapshot incomplete; removal refused");
        Wire.Writer w=new Wire.Writer();boolean removed=false;for(Entry e:next){if(!e.uid.isEmpty()&&e.provider.equals("queue")&&keys.contains(e.key()))removed=true;else w.bytes(1,e.raw);}if(!removed)return null;
        for(Entry e:prev)w.bytes(2,e.raw);w.varint(3,revision);return w.toByteArray();
    }
}
