package app.spicetify.extension.spotify.extensions;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

public final class MyWaveBassSpectrumTest {
    private static void check(boolean v,String msg){if(!v)throw new AssertionError(msg);}
    private static byte[] tone(int rate,int channels,boolean fl,double freq,double amp,boolean opposed){
        int frames=rate/20;ByteBuffer b=ByteBuffer.allocate(frames*channels*(fl?4:2)).order(ByteOrder.LITTLE_ENDIAN);
        for(int i=0;i<frames;i++)for(int ch=0;ch<channels;ch++){
            double x=amp*Math.sin(2*Math.PI*freq*i/rate)*(opposed&&ch%2==1?-1:1);
            if(fl)b.putFloat((float)x);else b.putShort((short)Math.round(32767*x));
        }return b.array();
    }
    public static void main(String[] args){
        double silence=MyWaveBassSpectrum.level(tone(44100,2,false,80,0,false),44100,2,false);
        double bass=MyWaveBassSpectrum.level(tone(44100,2,false,80,.5,false),44100,2,false);
        double high=MyWaveBassSpectrum.level(tone(44100,2,false,1500,.5,false),44100,2,false);
        check(silence==0,"silence");check(bass>.25,"80 Hz bass");check(high<bass*.15,"high frequency rejection");
        check(MyWaveBassSpectrum.level(tone(44100,2,false,80,.15,false),44100,2,false)<bass,"amplitude");
        check(Math.abs(bass-MyWaveBassSpectrum.level(tone(44100,2,false,80,.5,true),44100,2,false))<.001,"opposite stereo phases");
        check(Math.abs(bass-MyWaveBassSpectrum.level(tone(48000,2,true,80,.5,false),48000,2,true))<.05,"float PCM and 48kHz");
        check(MyWaveBassSpectrum.level(new byte[64],48000,2,false)<0,"insufficient sample");
        check(MyWaveBassSpectrum.level(null,0,0,false)<0,"missing PCM");
        System.out.println("PASS: eight PCM band tests: silence, 80 Hz, high-frequency rejection, amplitude, stereo phase, float/48kHz, short and missing data");
    }
}
