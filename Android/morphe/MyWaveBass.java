package app.spicetify.extension.spotify.extensions;

import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.media.audiofx.Visualizer;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import java.util.function.BooleanSupplier;
import java.util.function.DoubleConsumer;

/** Local output-mix FFT. No microphone capture, storage, upload or playback changes. */
final class MyWaveBass {
    private final Context app;
    private final BooleanSupplier visible;
    private final DoubleConsumer output;
    private final Handler main = new Handler(Looper.getMainLooper());
    private Visualizer visualizer;
    private byte[] fft;
    private long until, retry;
    private boolean scheduled;
    private double smooth;
    MyWaveBass(Context app, BooleanSupplier visible, DoubleConsumer output) {
        this.app=app; this.visible=visible; this.output=output;
    }
    void lease(boolean active) {
        if (!active) { stop(); return; }
        until=SystemClock.elapsedRealtime()+1800;
        if (!scheduled) { scheduled=true; main.post(tick); }
    }
    void stop() {
        until=0; scheduled=false; main.removeCallbacks(tick); release(); retry=0;
    }
    private void release() {
        if (visualizer!=null) {
            try { visualizer.setEnabled(false); } catch (RuntimeException ignored) {}
            try { visualizer.release(); } catch (RuntimeException ignored) {}
            visualizer=null;
        }
        fft=null; smooth=0;
        output.accept(-1);
    }
    private boolean permitted() {
        return app.checkSelfPermission(Manifest.permission.RECORD_AUDIO)==PackageManager.PERMISSION_GRANTED
            && app.checkSelfPermission(Manifest.permission.MODIFY_AUDIO_SETTINGS)==PackageManager.PERMISSION_GRANTED;
    }
    private void open() {
        // Output mix (session 0); explicit UI consent is required before lease.
        try {
            visualizer=new Visualizer(0);
            int[] range=Visualizer.getCaptureSizeRange();
            int size=range[1];
            if (visualizer.setCaptureSize(size)!=Visualizer.SUCCESS) throw new IllegalStateException("FFT size");
            if (visualizer.setScalingMode(Visualizer.SCALING_MODE_AS_PLAYED)!=Visualizer.SUCCESS) throw new IllegalStateException("FFT scaling");
            if (visualizer.setEnabled(true)!=Visualizer.SUCCESS) throw new IllegalStateException("FFT enable");
            fft=new byte[size];
        } catch (RuntimeException e) { release(); retry=SystemClock.elapsedRealtime()+5000; }
    }
    private final Runnable tick=new Runnable() {
        @Override public void run() {
            long now=SystemClock.elapsedRealtime();
            if (now>=until || !visible.getAsBoolean() || !permitted()) { stop(); return; }
            if (visualizer==null && now>=retry) open();
            if (visualizer!=null) {
                try {
                    if (visualizer.getFft(fft)!=Visualizer.SUCCESS) throw new IllegalStateException("FFT capture");
                    double v=MyWaveBassSpectrum.level(fft,visualizer.getSamplingRate());
                    if(v<0) throw new IllegalStateException("FFT resolution");
                    smooth+=(v-smooth)*(v>smooth?.65:.28);
                    output.accept(smooth);
                } catch (RuntimeException e) { release(); retry=now+5000; }
            }
            main.postDelayed(this, 40);
        }
    };
}
