package app.spicetify.extension.spotify.extensions;
import java.util.Set;
import java.util.Arrays;
public final class MyWaveQueueTest {
    static void ok(boolean v){if(!v)throw new AssertionError();}
    static byte[] track(String uri,String uid,String provider){Wire.Writer t=new Wire.Writer();t.string(1,uri);t.string(2,uid);t.string(33,"unknown retained");Wire.Writer p=new Wire.Writer();p.message(1,t);p.string(4,provider);return p.toByteArray();}
    public static void main(String[] args)throws Exception{
        String uri="spotify:track:0123456789012345678901";byte[] owned=track(uri,"mine","queue"),manual=track(uri,"manual","queue"),prev=track(uri,"previous","context");Wire.Writer state=new Wire.Writer();state.bytes(20,prev);state.bytes(21,manual);state.bytes(21,owned);state.varint(25,77);MyWaveQueue q=MyWaveQueue.parse(state.toByteArray());ok(q.hasRevision&&q.revision==77&&q.next.size()==2);ok(q.next.get(1).uid.equals("mine"));byte[] res=q.remove(Set.of(uri+"\nmine"));Wire.Reader r=new Wire.Reader(res);ok(r.next()&&r.field()==1&&Arrays.equals(r.bytes(),manual));ok(r.next()&&r.field()==2&&Arrays.equals(r.bytes(),prev));ok(r.next()&&r.field()==3&&r.varint()==77);ok(!r.next());ok(q.remove(Set.of(uri+"\nabsent"))==null);try{MyWaveQueue.parse(new byte[0]).remove(Set.of(uri+"\nmine"));throw new AssertionError();}catch(java.io.IOException expected){}
        Wire.Reader back=new Wire.Reader(MyWaveQueue.previousRequest(new byte[]{1,2,3}));
        ok(back.next()&&back.field()==1);Wire.Reader opts=back.message();ok(opts.next()&&opts.field()==4&&Arrays.equals(opts.bytes(),new byte[]{1,2,3}));ok(!opts.next());
        ok(back.next()&&back.field()==2&&back.varint()==0&&!back.next());
        ok(MyWaveQueue.previousUnavailable(state.toByteArray())==null);
        for(int field:new int[]{4,18})for(int reason:new int[]{6,40}){
            Wire.Writer restrictions=new Wire.Writer();restrictions.string(reason,"restricted");Wire.Writer restricted=new Wire.Writer();restricted.message(field,restrictions);
            ok(MyWaveQueue.previousUnavailable(restricted.toByteArray())!=null);
        }
        System.out.println("PASS: native previous-track request binds playback ID, seek disabled, respects context and playback restrictions");
        Wire.Reader a=new Wire.Reader(MyWaveQueue.add(uri));ok(a.next()&&a.field()==1);Wire.Reader t=a.message();ok(t.next()&&t.field()==1&&t.string().equals(uri));System.out.println("PASS: revision-preserving queue removal and AddToQueue serialization; unrelated tracks kept byte-for-byte");
    }
}
