package app.spicetify.extension.spotify.extensions;

/** Read-only identity of Spotify's active user-directory service. No credential or token access. */
public final class MyWaveAccount {
    private static Object owner;
    private static String username = "";
    private static long revision;
    private MyWaveAccount() {}

    public static synchronized void capture(Object current, String name) {
        if (current == null || name == null || name.trim().isEmpty()) return;
        if (owner == current && username.equals(name)) return;
        owner = current;
        username = name;
        revision++;
    }
    public static synchronized void clear(Object current) {
        if (owner != current) return;
        owner = null;
        username = "";
        revision++;
    }
    static synchronized String username() { return username; }
    static synchronized String identity(String router) {
        return router.isEmpty() || username.isEmpty() ? "" : router + ":" + revision;
    }
}
