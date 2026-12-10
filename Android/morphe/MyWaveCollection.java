package app.spicetify.extension.spotify.extensions;

import java.io.IOException;

/** Wire format verified against Spotify 9.2.4.2644's collection protobuf classes. */
final class MyWaveCollection {
    static final String SERVICE="spotify.collection_esperanto.proto.CollectionService";
    static byte[] mutation(String uri){Wire.Writer w=new Wire.Writer();w.string(1,uri);return w.toByteArray();}
    static byte[] containsRequest(String uri){Wire.Writer w=new Wire.Writer();w.string(2,uri);return w.toByteArray();}
    private static int status(Wire.Reader r)throws IOException{
        int code=-1;while(r.next()){if(r.field()==1&&r.type()==0)code=(int)r.varint();else r.skip();}return code;
    }
    private static void requireOK(int code)throws IOException{if(code<200||code>=300)throw new IOException("Spotify library request failed (status "+code+")");}
    static void checkStatus(byte[] raw)throws IOException{
        Wire.Reader r=new Wire.Reader(raw);int code=-1;while(r.next()){if(r.field()==1&&r.type()==2)code=status(r.message());else r.skip();}requireOK(code);
    }
    static boolean contains(byte[] raw)throws IOException{
        Wire.Reader r=new Wire.Reader(raw);int code=-1,count=0;boolean liked=false;
        while(r.next()){
            if(r.field()==1&&r.type()==2)code=status(r.message());
            else if(r.field()==2&&r.type()==0){long v=r.varint();if(v!=0&&v!=1)throw new IOException("Spotify invalid library membership");liked=v==1;count++;}
            else if(r.field()==2&&r.type()==2){byte[] packed=r.bytes();for(byte v:packed){if(v!=0&&v!=1)throw new IOException("Spotify invalid library membership");liked=v==1;count++;}}
            else r.skip();
        }
        requireOK(code);if(count!=1)throw new IOException("Spotify library membership missing or ambiguous");return liked;
    }
}
