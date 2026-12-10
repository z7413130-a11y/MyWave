package app.spicetify.extension.spotify.extensions;

import android.content.Context;
import android.media.AudioTrack;
import android.media.AudioFormat;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import java.nio.ByteBuffer;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.function.BooleanSupplier;
import java.util.function.DoubleConsumer;

/** Optional read-only PCM observation of Spotify's own local AudioDriver, no audio permission. */
public final class MyWaveBass {
    private static volatile long leaseUntil=0, generation=0, sampleAt=0;
    private static volatile double sample=-1;
    private static long lastCopy=0;
    private static final AtomicBoolean busy=new AtomicBoolean();
    private static final class Worker {
        static final ExecutorService EXEC=Executors.newSingleThreadExecutor(r->{Thread t=new Thread(r,"MyWave PCM");t.setDaemon(true);t.setPriority(Thread.MIN_PRIORITY);return t;});
    }
    private final BooleanSupplier visible;
    private final DoubleConsumer output;
    private final Handler main=new Handler(Looper.getMainLooper());
    private boolean scheduled;
    MyWaveBass(Context app, BooleanSupplier visible, DoubleConsumer output){this.visible=visible;this.output=output;}
    void lease(boolean active){
        if(!active||!visible.getAsBoolean()){stop();return;}
        leaseUntil=SystemClock.elapsedRealtime()+1800;
        if(!scheduled){scheduled=true;main.post(tick);}
    }
    void stop(){leaseUntil=0;generation++;sampleAt=0;sample=-1;scheduled=false;main.removeCallbacks(tick);output.accept(-1);}
    private final Runnable tick=new Runnable(){public void run(){
        long now=SystemClock.elapsedRealtime();
        if(now>=leaseUntil||!visible.getAsBoolean()){stop();return;}
        output.accept(sampleAt>0&&now-sampleAt<350?sample:-1);
        main.postDelayed(this,40);
    }};
    /** Exact delegate: call original write once, preserve its result/exception and buffer position.
     * Only after the successful write, optionally sample a bounded copy of accepted PCM.
     * Unsupported formats and remote/offloaded output yield no sample. */
    public static int write(AudioTrack track,ByteBuffer data,int size,int mode){
        long now=SystemClock.elapsedRealtime();
        boolean observe=now<leaseUntil;
        int start=observe&&data!=null?data.position():0;
        int written=track.write(data,size,mode);
        if(observe&&written>0){try{capture(track,data,start,written,now);}catch(RuntimeException ignored){/* playback must not depend on PCM analysis */}}
        return written;
    }
    private static void capture(AudioTrack track,ByteBuffer data,int start,int written,long now){
        if(now>=leaseUntil||now-lastCopy<40||!busy.compareAndSet(false,true))return;
        boolean submitted=false;
        try{
            int format=track.getAudioFormat();boolean floating=format==AudioFormat.ENCODING_PCM_FLOAT;
            if(format!=AudioFormat.ENCODING_PCM_16BIT&&!floating)return;
            int rate=track.getSampleRate(),channels=track.getChannelCount();
            if(rate<8000||rate>192000||channels<1||channels>8)return;
            int frame=channels*(floating?4:2), count=Math.min(written,Math.min(data.limit()-start,Math.min(4096,rate/25)*frame));
            count-=count%frame;if(count<Math.max(32,rate/100)*frame)return;
            final ByteBuffer view=data.duplicate();view.position(start);view.limit(start+count);
            final byte[] copy=new byte[count];view.get(copy);lastCopy=now;final long epoch=generation;
            Worker.EXEC.execute(()->{try{
                double level=MyWaveBassSpectrum.level(copy,rate,channels,floating);
                long end=SystemClock.elapsedRealtime();if(epoch==generation&&end<leaseUntil&&end-now<350){sample=level;sampleAt=now;}
            }catch(RuntimeException ignored){}finally{java.util.Arrays.fill(copy,(byte)0);busy.set(false);}});
            submitted=true;
        }finally{if(!submitted)busy.set(false);}
    }
}
