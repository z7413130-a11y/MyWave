/* MyWave integration with Morphe v1.4.0, GPL-3.0-compatible distribution.
 * First live-library milestone. No queue clearing, autoplay/refill, or AI. */
package app.spicetify.extension.spotify.extensions;

import android.annotation.SuppressLint;
import android.content.Context;
import android.os.Looper;
import android.webkit.JavascriptInterface;
import android.webkit.WebResourceRequest;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import org.json.JSONArray;
import org.json.JSONObject;

public final class MyWavePort {
    private static final String TRACK = "spotify:track:[A-Za-z0-9]{22}";
    private static final int LIMIT = 200;
    private MyWavePort() {}
    /** Owns the live page and bridge. The native destination must mount view() and call close()
     * when its view lifecycle ends. No Activity discovery, overlay, dialog or navigation fallback. */
    public static final class MountedPage implements AutoCloseable {
        private final WebView view;
        private final Bridge bridge;
        private boolean destroyed;

        private MountedPage(WebView view, Bridge bridge) {
            this.view = view;
            this.bridge = bridge;
        }
        public WebView view() {
            if (destroyed) throw new IllegalStateException("MyWave view has been destroyed");
            return view;
        }
        @Override public void close() {
            requireMainThread();
            if (destroyed) return;
            destroyed = true;
            bridge.closed = true;
            view.removeJavascriptInterface("MyWaveAndroid");
            view.stopLoading();
            view.destroy();
        }
    }

    private static void requireMainThread() {
        if (Looper.myLooper() != Looper.getMainLooper())
            throw new IllegalStateException("MyWave page must be managed on the main thread");
    }

    @SuppressLint("SetJavaScriptEnabled")
    public static MountedPage createPage(Context context) {
        requireMainThread();
        WebView view = new WebView(context);
        Bridge bridge = new Bridge(context.getApplicationContext());
        MountedPage mounted = new MountedPage(view, bridge);
        try {
            view.setBackgroundColor(0xff121212);
            view.getSettings().setJavaScriptEnabled(true);
            view.getSettings().setAllowFileAccess(false);
            view.getSettings().setAllowContentAccess(false);
            view.getSettings().setBlockNetworkLoads(true);
            view.getSettings().setDomStorageEnabled(false);
            view.setWebViewClient(new WebViewClient() {
                @Override public boolean shouldOverrideUrlLoading(WebView w, WebResourceRequest r) { return true; }
                @Override public boolean shouldOverrideUrlLoading(WebView w, String url) { return true; }
            });
            view.addJavascriptInterface(bridge, "MyWaveAndroid");
            view.loadDataWithBaseURL("https://mywave.invalid/", MyWavePage.html(), "text/html", "UTF-8", null);
            return mounted;
        } catch (RuntimeException | Error failure) {
            mounted.close();
            throw failure;
        }
    }
    // Session-local ID is NOT a Spotify account ID. No data persisted between sheets/accounts.
    public static final class Bridge {
        final Context app;
        final String session = UUID.randomUUID().toString();
        final Map<String,String> storage = new ConcurrentHashMap<>();
        final AtomicBoolean playing = new AtomicBoolean();
        volatile boolean closed;
        volatile Set<String> offered = new HashSet<>();
        Bridge(Context app) { this.app = app; }
        void check(String id) { if (closed || !session.equals(id) || !PlayerBridge.connected()) throw new IllegalStateException("Spotify или MyWave недоступен"); }
        @JavascriptInterface public String accountId() { return session; }
        @JavascriptInterface public String getItem(String id,String key) { check(id); return storage.get(key); }
        @JavascriptInterface public void setItem(String id,String key,String value) { check(id); if (key == null || value == null || key.length() > 100 || value.length() > 100000 || storage.size() > 20) throw new IllegalArgumentException(); storage.put(key,value); }
        byte[] ask(String service, String method, byte[] body) throws Exception {
            check(session);
            CompletableFuture<byte[]> result = new CompletableFuture<>();
            PlayerBridge.post(() -> {
                try { if (result.isDone()) return; check(session); PlayerBridge.call(service, method, body, new PlayerBridge.Result() {
                    @Override public void done(byte[] bytes) { result.complete(bytes); }
                    @Override public void failed(String reason) { result.completeExceptionally(new IllegalStateException(reason)); }
                }); } catch (Exception e) { result.completeExceptionally(e); }
            });
            byte[] answer;
            try { answer = result.get(15, TimeUnit.SECONDS); }
            catch (Exception e) { result.cancel(false); throw e; }
            check(session); return answer;
        }
        Set<String> library() throws Exception {
            Esperanto.PlaylistPage page = Esperanto.parsePlaylistGet(ask(Esperanto.PLAYLIST, "Get", Esperanto.playlistGet(Esperanto.LIKED_SONGS, 0, LIMIT)));
            if (page.loading) throw new IllegalStateException("Медиатека ещё загружается");
            Set<String> result = new LinkedHashSet<>();
            for (String uri : page.uris) if (uri != null && uri.matches(TRACK) && result.size() < LIMIT) result.add(uri);
            return result;
        }
        @JavascriptInterface public String getCandidates(String id,String requestJson) throws Exception {
            check(id); offered = new HashSet<>();
            if (requestJson == null || requestJson.length() > 16384) throw new IllegalArgumentException();
            JSONObject request = new JSONObject(requestJson);
            JSONObject prefs = request.optJSONObject("prefs");
            if (!"personal".equals(request.optString("kind")) || prefs == null || !"known".equals(prefs.optString("mode"))) throw new IllegalArgumentException("Пока доступна только подборка из любимых треков");
            List<String> uris = new ArrayList<>(library());
            Set<String> verified = new HashSet<>(); JSONArray out = new JSONArray();
            for (int i=0; i<uris.size(); i+=100) {
                List<String> batch = uris.subList(i, Math.min(i+100,uris.size()));
                for (Catalog.Song song : Catalog.songs(ask(Esperanto.METADATA,"MultigetEntity",Catalog.multiget(batch)))) {
                    if (song.uri == null || !batch.contains(song.uri) || song.name.isEmpty() || song.artists.isEmpty() || !verified.add(song.uri)) continue;
                    JSONArray artists = new JSONArray(); for (String name : song.artists) artists.put(new JSONObject().put("name",name));
                    JSONObject track = new JSONObject().put("uri",song.uri).put("name",song.name).put("artists",artists).put("album",song.album);
                    out.put(new JSONObject().put("track",track).put("known",true).put("saved",true).put("source","saved"));
                }
            }
            check(id); offered=verified; return out.toString();
        }
        @JavascriptInterface public String playSelection(String id,String json) {
            if (!playing.compareAndSet(false,true)) return "Запуск уже выполняется";
            try {
                check(id); if (json == null || json.length() > 1024) throw new IllegalArgumentException(); JSONArray input = new JSONArray(json); List<String> tracks = new ArrayList<>();
                if (input.length() < 1 || input.length() > 12) throw new IllegalArgumentException("Пустая или слишком большая подборка");
                for (int i=0;i<input.length();i++) { String uri=input.getString(i); if (!uri.matches(TRACK) || !offered.contains(uri) || tracks.contains(uri)) throw new IllegalArgumentException("Подборка изменилась"); tracks.add(uri); }
                if (!library().containsAll(tracks)) throw new IllegalStateException("Медиатека изменилась. Подбери музыку заново");
                // Only a separate, explicit user tap sends this command. No forced retries.
                LibraryRead.checkPlayed(Esperanto.parseResult(ask(Esperanto.CONTEXT_PLAYER,"Play",Esperanto.playOrder(Esperanto.LIKED_SONGS,tracks))));
                return "OK";
            } catch (Exception e) { return "Spotify не подтвердил запуск. Проверь плеер перед повторной попыткой."; }
            finally { playing.set(false); }
        }
    }
}
