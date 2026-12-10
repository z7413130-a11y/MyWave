/* MyWave integration with Morphe v1.4.0, GPL-3.0-compatible distribution.
 * First live-library milestone. No queue clearing, autoplay/refill, or AI. */
package app.spicetify.extension.spotify.extensions;

import android.annotation.SuppressLint;
import android.app.Dialog;
import android.app.Activity;
import android.graphics.Rect;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.content.Context;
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
    static Dialog openFromTab(Activity activity, Runnable onClosed) {
        View nav = MyWaveNavigation.bar(activity, "navigation_bar");
        if (!MyWaveNavigation.visible(nav)) return null;
        return openPage(activity, onClosed);
    }
    @SuppressLint("SetJavaScriptEnabled")
    private static Dialog openPage(Activity host, Runnable onClosed) {
        Context context = host;
        Dialog dialog = new Dialog(context, android.R.style.Theme_Material_NoActionBar) {
            @Override public boolean onTouchEvent(MotionEvent event) {
                if (event.getAction() == MotionEvent.ACTION_OUTSIDE) { dismiss(); return false; }
                return super.onTouchEvent(event);
            }
        };
        WebView view = new WebView(context);
        Bridge bridge = new Bridge(context.getApplicationContext());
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
        dialog.setContentView(view);
        dialog.setOnDismissListener(d -> { bridge.closed = true; view.removeJavascriptInterface("MyWaveAndroid"); view.stopLoading(); view.destroy(); if (onClosed != null) onClosed.run(); });
        dialog.setCanceledOnTouchOutside(false);
        dialog.show();
        Window window = dialog.getWindow();
        if (window != null) {
            // Same resource ids as Morphe's ServerMusicActivity; keep Spotify's actual bars exposed.
            View mini = MyWaveNavigation.bar(host, "now_playing_view_container");
            View nav = MyWaveNavigation.bar(host, "navigation_bar");
            if (!MyWaveNavigation.visible(nav)) { dialog.dismiss(); return null; }
            Rect frame = new Rect(); host.getWindow().getDecorView().getWindowVisibleDisplayFrame(frame);
            int bottom = MyWaveNavigation.top(nav);
            if (MyWaveNavigation.visible(mini)) bottom = Math.min(bottom, MyWaveNavigation.top(mini));
            int height = bottom - frame.top;
            if (height < 100) { dialog.dismiss(); return null; }
            window.clearFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND | WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_FULLSCREEN);
            window.addFlags(WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL | WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH);
            window.setGravity(Gravity.TOP | Gravity.CENTER_HORIZONTAL);
            window.setLayout(WindowManager.LayoutParams.MATCH_PARENT, height);
        }
        view.loadDataWithBaseURL("https://mywave.invalid/", MyWavePage.html(), "text/html", "UTF-8", null);
        return dialog;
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
