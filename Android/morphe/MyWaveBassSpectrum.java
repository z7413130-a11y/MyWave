package app.spicetify.extension.spotify.extensions;

/** Pure frequency calculation for Android Visualizer's signed complex FFT. */
final class MyWaveBassSpectrum {
    private MyWaveBassSpectrum() {}
    static double level(byte[] fft, int rateMilliHz) {
        if (fft == null || fft.length < 8 || rateMilliHz <= 0) return -1;
        double hz = rateMilliHz / 1000.0 / fft.length;
        int first = Math.max(1, (int)Math.ceil(30 / hz));
        int last = Math.min(fft.length / 2 - 1, (int)Math.floor(180 / hz));
        if (first > last) return -1;
        double sum = 0, peak = 0;
        for (int k = first; k <= last; k++) {
            double power = (double)fft[2*k]*fft[2*k] + (double)fft[2*k+1]*fft[2*k+1];
            sum += power; peak = Math.max(peak, power);
        }
        double amplitude = .65*Math.sqrt(sum/(last-first+1)) + .35*Math.sqrt(peak);
        return Math.max(0, Math.min(1, (amplitude - 2.0) / 45.0));
    }
}
