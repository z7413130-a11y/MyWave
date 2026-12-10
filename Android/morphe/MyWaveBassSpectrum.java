package app.spicetify.extension.spotify.extensions;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/** Read-only band energy for interleaved little-endian PCM. No audio retained. */
final class MyWaveBassSpectrum {
    private MyWaveBassSpectrum() {}
    static double level(byte[] bytes,int sampleRate,int channels,boolean floating) {
        if(bytes==null||sampleRate<8000||sampleRate>192000||channels<1||channels>8)return -1;
        int width=floating?4:2, frames=bytes.length/(width*channels);
        if(frames<Math.max(32,sampleRate/100))return -1;
        ByteBuffer b=ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
        // Two low-pass and high-pass sections: isolate approximately 30–180 Hz.
        double lo=1-Math.exp(-2*Math.PI*180/sampleRate),hi=1-Math.exp(-2*Math.PI*30/sampleRate);
        double[] a=new double[channels], c=new double[channels], d=new double[channels], e=new double[channels];
        double sum=0;int count=0;
        int warmup=Math.min(frames/4,sampleRate/200);
        for(int i=0;i<frames;i++)for(int ch=0;ch<channels;ch++){
            double x=floating?b.getFloat():b.getShort()/32768.0;
            if(!Double.isFinite(x))x=0;
            x=Math.max(-1,Math.min(1,x));
            // Initialize the DC filters at the first sample, preventing a false DC transient.
            if(i==0){a[ch]=x;c[ch]=0;d[ch]=0;e[ch]=0;}
            a[ch]+=hi*(x-a[ch]);double hp=x-a[ch];c[ch]+=hi*(hp-c[ch]);hp-=c[ch];
            d[ch]+=lo*(hp-d[ch]);e[ch]+=lo*(d[ch]-e[ch]);
            if(i>=warmup){sum+=e[ch]*e[ch];count++;}
        }
        if(count==0)return -1;
        double rms=Math.sqrt(sum/count);
        // Fixed mapping preserves silence and amplitude differences.
        return Math.max(0,Math.min(1,Math.pow(rms/.45,.70)));
    }
}
