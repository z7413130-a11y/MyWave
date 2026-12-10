package app.spicetify.extension.spotify.extensions;
import java.io.IOException;
public final class MyWaveCollectionTest {
    static void ok(boolean v){if(!v)throw new AssertionError();}
    static Wire.Writer result(int code){Wire.Writer status=new Wire.Writer(),body=new Wire.Writer();status.varint(1,code);body.message(1,status);return body;}
    public static void main(String[] args)throws Exception{
        String uri="spotify:track:0123456789012345678901";
        Wire.Reader add=new Wire.Reader(MyWaveCollection.mutation(uri));ok(add.next()&&add.field()==1&&add.string().equals(uri)&&!add.next());
        Wire.Reader query=new Wire.Reader(MyWaveCollection.containsRequest(uri));ok(query.next()&&query.field()==2&&query.string().equals(uri)&&!query.next());
        MyWaveCollection.checkStatus(result(200).toByteArray());MyWaveCollection.checkStatus(result(204).toByteArray());
        Wire.Writer yes=result(200);yes.bytes(2,new byte[]{1});ok(MyWaveCollection.contains(yes.toByteArray()));
        Wire.Writer no=result(200);no.varint(2,0);ok(!MyWaveCollection.contains(no.toByteArray()));
        for(int code:new int[]{0,403,404,500})try{MyWaveCollection.checkStatus(result(code).toByteArray());throw new AssertionError();}catch(IOException expected){}
        for(byte[] values:new byte[][]{{},{1,0},{2}}){Wire.Writer bad=result(200);bad.bytes(2,values);try{MyWaveCollection.contains(bad.toByteArray());throw new AssertionError();}catch(IOException expected){}}
        try{MyWaveCollection.contains(result(200).toByteArray());throw new AssertionError();}catch(IOException expected){}
        System.out.println("PASS: native collection wire fields, packed and unpacked membership, explicit success, errors and missing membership rejected");
    }
}
