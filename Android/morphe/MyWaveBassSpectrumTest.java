package app.spicetify.extension.spotify.extensions;

public final class MyWaveBassSpectrumTest {
    private static void check(boolean v,String msg){if(!v)throw new AssertionError(msg);}
    public static void main(String[] args){
        byte[] fft=new byte[1024];
        check(MyWaveBassSpectrum.level(fft,44100000)==0,"silence");
        fft[2*30]=100;fft[2*30+1]=-100;
        check(MyWaveBassSpectrum.level(fft,44100000)==0,"ignore high frequencies");
        fft[2*2]=40;fft[2*2+1]=-30;
        double bass=MyWaveBassSpectrum.level(fft,44100000);
        check(bass>.4&&bass<=1,"bass at 86 Hz");
        fft[4]=100;fft[5]=-100;
        check(MyWaveBassSpectrum.level(fft,44100000)>bass,"stronger bass");
        check(MyWaveBassSpectrum.level(new byte[64],48000000)<0,"insufficient frequency resolution");
        check(MyWaveBassSpectrum.level(null,0)<0,"missing FFT");
        System.out.println("PASS: six FFT cases: silence, high frequency rejection, bass, amplitude, low resolution, unavailable");
    }
}
