package app.spicetify.extension.spotify.extensions;

import android.annotation.SuppressLint;
import android.content.Context;
import android.graphics.Rect;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowInsets;
import android.webkit.JavascriptInterface;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import android.widget.Toast;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import org.json.JSONArray;
import org.json.JSONObject;

/** Presentation and transport only. Ranking, history and queue ownership are desktop JS. */
public final class MyWavePort {
    private static final String TRACK="spotify:track:[A-Za-z0-9]{22}";
    private static final String ORIGIN="https://mywave.invalid/";
    private static Session session;
    private static volatile boolean enabled;
    private static String pendingSeed, seedRouter;
    private static long seedAt;
    public static void enable(){enabled=true;}
    public static void initialize(Context context){
        enable();
        try { Extensions.setAppContext(context.getApplicationContext()); ActivityTracker.install(context); }
        catch (RuntimeException e) { android.util.Log.w("MyWave", "Activity tracking initialization failed", e); }
    }
    static boolean enabled(){return enabled;}
    public static boolean isInstalled(){return enabled;}
    static void openSeed(String uri){
        if(!enabled||uri==null||!uri.matches("spotify:(track|artist):[A-Za-z0-9]{22}"))return;
        android.app.Activity activity=ActivityTracker.resumed();if(activity==null)return;
        String r=PlayerBridge.myWaveIdentity();if(r.isEmpty())return;
        synchronized(MyWavePort.class){pendingSeed=uri;seedRouter=r;seedAt=System.currentTimeMillis();}
        try{android.content.Intent intent=new android.content.Intent("com.spotify.navigation2.NAVIGATE");intent.setClassName(activity,"com.spotify.music.SpotifyMainActivity");intent.putExtra("com.spotify.navigation2.URI","spotify:internal:mywave");intent.addFlags(android.content.Intent.FLAG_ACTIVITY_SINGLE_TOP);activity.startActivity(intent);}catch(RuntimeException e){synchronized(MyWavePort.class){pendingSeed=null;}}
    }
    private static synchronized String takeSeed(String router){if(pendingSeed==null)return "";String u=pendingSeed;pendingSeed=null;return router.equals(seedRouter)&&System.currentTimeMillis()-seedAt<60000?u:"";}

    private static final ExecutorService IO=Executors.newFixedThreadPool(4);
    private static final ExecutorService PLAYER=Executors.newSingleThreadExecutor();
    private static final ExecutorService STATE=Executors.newSingleThreadExecutor();
    private MyWavePort(){}
    static void main(){if(Looper.myLooper()!=Looper.getMainLooper())throw new IllegalStateException("MyWave requires main thread");}
    public static final class MountedPage implements AutoCloseable {
        final FrameLayout frame; final Session owner; boolean closed;
        MountedPage(FrameLayout frame,Session owner){this.frame=frame;this.owner=owner;}
        public View view(){return frame;}
        @Override public void close(){main();if(closed)return;closed=true;if(owner.view.getParent()==frame){frame.removeView(owner.view);}if(owner.waveFrame==frame){owner.waveFrame=null;owner.sendVisualVisibility();}}
    }
    @SuppressLint("SetJavaScriptEnabled")
    public static MountedPage createPage(Context context){
        main();if(session==null)session=new Session(context.getApplicationContext());
        if(session.settingsDialog!=null)session.settingsDialog.dismiss();
        WebView view=session.view;if(view.getParent() instanceof ViewGroup)((ViewGroup)view.getParent()).removeView(view);
        FrameLayout frame=new FrameLayout(context);frame.setBackgroundColor(0xff080809);frame.addView(view,new FrameLayout.LayoutParams(-1,-1));session.waveFrame=frame;session.showSettings(false);session.sendVisualVisibility();
        final Session pageSession=session;
        final String[] barNames={"navigation_bar","now_playing_bar","miniplayer"};
        final int[] barIds=new int[barNames.length];for(int i=0;i<barNames.length;i++)barIds[i]=context.getResources().getIdentifier(barNames[i],"id",context.getPackageName());
        Runnable insets=()->{
            WindowInsets w=frame.getRootWindowInsets();int[] xy=new int[2];frame.getLocationOnScreen(xy);
            Rect visible=new Rect();frame.getWindowVisibleDisplayFrame(visible);
            int boundary=Math.max(0,visible.top);
            if(w!=null){if(android.os.Build.VERSION.SDK_INT>=30)boundary=Math.max(boundary,w.getInsetsIgnoringVisibility(WindowInsets.Type.statusBars()|WindowInsets.Type.displayCutout()).top);else boundary=Math.max(boundary,w.getStableInsetTop());}
            if(boundary==0){int res=context.getResources().getIdentifier("status_bar_height","dimen","android");if(res!=0)boundary=context.getResources().getDimensionPixelSize(res);}
            float density=context.getResources().getDisplayMetrics().density;
            int top=Math.max(0,boundary-xy[1])+Math.round(4*density);
            // Measure actual native overlays in screen coordinates, not fixed desktop padding.
            int frameBottom=xy[1]+frame.getHeight(), cutoff=frameBottom;
            boolean mini=false;
            if(frame.getHeight()>0){
                View root=frame.getRootView();
                for(int i=0;i<barIds.length;i++){
                    int id=barIds[i];
                    View bar=id==0?null:root.findViewById(id);
                    if(bar==null||bar==frame||!bar.isShown()||bar.getHeight()<16*density||bar.getHeight()>230*density)continue;
                    int[] pos=new int[2];bar.getLocationOnScreen(pos);
                    if(pos[1]<xy[1]+frame.getHeight()/2)continue;
                    cutoff=Math.min(cutoff,pos[1]);
                    if(i!=0)mini=true;
                }
                if(w!=null&&android.os.Build.VERSION.SDK_INT>=30){
                    Rect screen=new Rect();root.getWindowVisibleDisplayFrame(screen);
                    if(screen.bottom>xy[1]+frame.getHeight()/2)cutoff=Math.min(cutoff,screen.bottom);
                }
            }
            int bottom=Math.max(0,frameBottom-cutoff);
            if(frame.getPaddingTop()!=top||frame.getPaddingBottom()!=bottom)frame.setPadding(0,top,0,bottom);
            pageSession.setClearance(mini?24:176);
        };
        final boolean[] scheduled={false};
        final Runnable updateInsets=()->{scheduled[0]=false;if(frame.isAttachedToWindow())insets.run();};
        final Runnable scheduleInsets=()->{if(!scheduled[0]&&frame.isAttachedToWindow()){scheduled[0]=true;frame.postOnAnimation(updateInsets);}};
        frame.setOnApplyWindowInsetsListener((v,w)->{scheduleInsets.run();return w;});frame.addOnLayoutChangeListener((v,a,b,c,d,e,f,g,h)->scheduleInsets.run());
        android.view.ViewTreeObserver.OnGlobalLayoutListener observer=()->scheduleInsets.run();
        frame.addOnAttachStateChangeListener(new View.OnAttachStateChangeListener(){
            public void onViewAttachedToWindow(View v){v.getViewTreeObserver().addOnGlobalLayoutListener(observer);scheduleInsets.run();pageSession.sendVisualVisibility();}
            public void onViewDetachedFromWindow(View v){if(v.getViewTreeObserver().isAlive())v.getViewTreeObserver().removeOnGlobalLayoutListener(observer);v.removeCallbacks(updateInsets);scheduled[0]=false;if(pageSession.waveFrame==frame)pageSession.setVisualVisibility(false);}
        });
        scheduleInsets.run();frame.requestApplyInsets();
        return new MountedPage(frame,session);
    }
    /** Preferences only. The wave's playback page is never opened from settings. */
    public static void openSettings(android.app.Activity activity){
        main();if(!enabled||activity.isFinishing()||activity.isDestroyed())return;
        if(session==null)session=new Session(activity.getApplicationContext());
        final Session current=session;
        if(current.settingsDialog!=null)return;
        android.app.Dialog dialog=new android.app.Dialog(activity,android.R.style.Theme_Material_NoActionBar);
        current.settingsDialog=dialog;
        current.view.evaluateJavascript("window.__mwNativeScroll=document.getElementById('mywave-root')?.scrollTop||0",null);
        if(current.view.getParent() instanceof ViewGroup)((ViewGroup)current.view.getParent()).removeView(current.view);
        final app.spicetify.extension.spotify.settings.MyWaveNativeSettings prefs=new app.spicetify.extension.spotify.settings.MyWaveNativeSettings(activity,dialog,current.view);
        dialog.setOnDismissListener(d->{
            if(current.settingsDialog!=dialog)return;
            prefs.dispose();current.settingsDialog=null;
            if(current.view.getParent() instanceof ViewGroup)((ViewGroup)current.view.getParent()).removeView(current.view);
            current.view.setAlpha(1f);current.view.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_AUTO);current.showSettings(false);
            FrameLayout previous=current.waveFrame;
            if(previous!=null&&previous.isAttachedToWindow()&&current.view.getParent()==null)
                previous.addView(current.view,new FrameLayout.LayoutParams(-1,-1));
            current.sendVisualVisibility();
            current.view.evaluateJavascript("requestAnimationFrame(()=>requestAnimationFrame(()=>{const e=document.getElementById('mywave-root');if(e)e.scrollTop=window.__mwNativeScroll||0;}))",null);
        });
        try{dialog.setContentView(prefs.create());current.showSettings(true);dialog.show();prefs.start();}
        catch(RuntimeException e){android.util.Log.w("MyWave","Native preferences could not open",e);current.settingsDialog=null;prefs.dispose();if(current.view.getParent() instanceof ViewGroup)((ViewGroup)current.view.getParent()).removeView(current.view);current.view.setAlpha(1f);current.view.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_AUTO);current.showSettings(false);FrameLayout previous=current.waveFrame;if(previous!=null&&previous.isAttachedToWindow())previous.addView(current.view,new FrameLayout.LayoutParams(-1,-1));current.sendVisualVisibility();Toast.makeText(activity,"MyWave settings could not open",Toast.LENGTH_SHORT).show();}
    }
    private static class Session {
        final WebView view; final Bridge bridge; int clearance=176; FrameLayout waveFrame; android.app.Dialog settingsDialog; boolean preferences;
        @SuppressLint("SetJavaScriptEnabled") Session(Context app){
            view=new WebView(app);view.setVerticalScrollBarEnabled(false);
            // Spotify's ancestor gesture handlers must not steal a WebView scroll.
            view.setOnTouchListener((v,event)->{android.view.ViewParent parent=v.getParent();if(parent!=null){int action=event.getActionMasked();if(action==android.view.MotionEvent.ACTION_DOWN||action==android.view.MotionEvent.ACTION_MOVE)parent.requestDisallowInterceptTouchEvent(true);else if(action==android.view.MotionEvent.ACTION_UP||action==android.view.MotionEvent.ACTION_CANCEL)parent.requestDisallowInterceptTouchEvent(false);}return false;});
            bridge=new Bridge(this,app);view.setBackgroundColor(0xff080809);view.getSettings().setJavaScriptEnabled(true);view.getSettings().setDomStorageEnabled(true);view.getSettings().setAllowFileAccess(false);view.getSettings().setAllowContentAccess(false);view.getSettings().setMixedContentMode(android.webkit.WebSettings.MIXED_CONTENT_NEVER_ALLOW);android.webkit.CookieManager.getInstance().setAcceptThirdPartyCookies(view,false);
            view.setWebViewClient(new WebViewClient(){
                @Override public void onPageFinished(WebView w,String url){showSettings(preferences);sendClearance();sendVisualVisibility();}
                @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){return true;}
                @Override public boolean shouldOverrideUrlLoading(WebView w,String u){return true;}
                @Override public WebResourceResponse shouldInterceptRequest(WebView w,WebResourceRequest r){String host=r.getUrl().getHost();if("https".equals(r.getUrl().getScheme())&&"GET".equals(r.getMethod())&&host!=null&&(host.equals("i.scdn.co")||host.equals("mosaic.scdn.co")||host.equals("image-cdn-ak.spotifycdn.com")||host.equals("image-cdn-fa.spotifycdn.com")||host.equals("seed-mix-image.spotifycdn.com")))return null;return new WebResourceResponse("text/plain","UTF-8",new ByteArrayInputStream(new byte[0]));}
            });view.addJavascriptInterface(bridge,"MyWaveAndroid");load();
        }
        void showSettings(boolean open){preferences=open;sendVisualVisibility();}
        void sendVisualVisibility(){boolean visible=!preferences&&waveFrame!=null&&waveFrame.isAttachedToWindow()&&view.getParent()==waveFrame;setVisualVisibility(visible);}
        void setVisualVisibility(boolean visible){view.evaluateJavascript("window.__mwVisualVisible="+visible+";window.dispatchEvent(new Event('mywave-visual-visibility078'))",null);}
        void sendClearance(){view.evaluateJavascript("document.documentElement.style.setProperty('--mw-bottom-clearance','"+clearance+"px')",null);}
        void setClearance(int px){if(clearance!=px){clearance=px;sendClearance();}}
        void load(){view.loadDataWithBaseURL(ORIGIN,MyWavePage.html(),"text/html","UTF-8",null);}
    }
    public static final class Bridge {
        final Session session; final Context app; volatile String verifiedRouter=""; volatile long epoch;
        Bridge(Session session,Context app){this.session=session;this.app=app;}
        @JavascriptInterface public void closeSettings(){session.view.post(()->{if(session.settingsDialog!=null)session.settingsDialog.dismiss();});}
        @JavascriptInterface public String identity(){return PlayerBridge.myWaveIdentity();}
        @JavascriptInterface public void reload(){session.view.post(()->{epoch++;verifiedRouter="";session.load();});}
        @JavascriptInterface public void notify(String msg){session.view.post(()->Toast.makeText(app,msg,Toast.LENGTH_SHORT).show());}
        @JavascriptInterface public void request(String id,String op,String json){
            if(id==null||!id.matches("[0-9]{1,16}")||json==null||json.length()>300000)return;long generation=epoch;
            (op.equals("state")?STATE:op.equals("play")||op.equals("pause")||op.equals("resume")||op.equals("next")||op.equals("back")||op.equals("add")||op.equals("remove")?PLAYER:IO).execute(()->{
                JSONObject result=new JSONObject();try{JSONObject args=new JSONObject(json);String router=identity();if(router.isEmpty()||generation!=epoch)throw new IllegalStateException("Spotify disconnected");
                    boolean profile=op.equals("profile");if(!profile&&!router.equals(verifiedRouter))throw new IllegalStateException("Spotify account not verified");
                    Object value=run(op,args,router);if(!router.equals(identity())||generation!=epoch)throw new IllegalStateException("Spotify session changed");if(profile&&value instanceof JSONObject&&!((JSONObject)value).optString("id").isEmpty())verifiedRouter=router;
                    result.put("ok",true).put("value",value==null?JSONObject.NULL:value);
                }catch(Exception e){android.util.Log.w("MyWave", "Bridge operation "+op+": "+safe(e));try{result.put("ok",false).put("error",safe(e));}catch(Exception ignored){}}
                String script="window.__mwReply("+JSONObject.quote(id)+","+JSONObject.quote(result.toString())+")";new android.os.Handler(Looper.getMainLooper()).post(()->{if(generation==epoch)session.view.evaluateJavascript(script,null);});
            });
        }
        private String diagnostic(String reason){if(reason==null)return "";java.util.regex.Matcher m=java.util.regex.Pattern.compile("(?i)(?:HTTP|status)\\s*[:=]?\\s*([1-5][0-9]{2})").matcher(reason);return m.find()?" (status "+m.group(1)+")":"";}
        private String safe(Exception e){Throwable cause=e;while(cause instanceof java.util.concurrent.ExecutionException&&cause.getCause()!=null)cause=cause.getCause();String m=cause.getMessage();if(m!=null&&(m.startsWith("Spotify ")||m.startsWith("Spotify:")||m.startsWith("Queue ")||m.startsWith("HTTP ")||m.startsWith("Unsupported ")))return m.substring(0,Math.min(m.length(),180));return "Spotify bridge: "+cause.getClass().getSimpleName();}
        private void check(String r)throws Exception{if(r.isEmpty()||!r.equals(identity()))throw new IllegalStateException("Spotify session changed");}
        private byte[] ask(String r,String service,String method,byte[] body,boolean first)throws Exception{
            check(r);CompletableFuture<byte[]> f=new CompletableFuture<>();PlayerBridge.post(()->{try{check(r);PlayerBridge.Result cb=new PlayerBridge.Result(){public void done(byte[] b){f.complete(b);}public void failed(String reason){f.completeExceptionally(new IllegalStateException("Spotify request failed: "+service.substring(service.lastIndexOf('.')+1)+"/"+method+diagnostic(reason)));}};if(first)PlayerBridge.first(service,method,body,cb);else PlayerBridge.call(service,method,body,cb);}catch(Exception e){f.completeExceptionally(e);}});byte[] b=f.get(20,TimeUnit.SECONDS);check(r);return b;
        }
        private JSONObject rest(String r,String url)throws Exception{
            check(r);CompletableFuture<JSONObject> f=new CompletableFuture<>();WebApi.getJson(url,new WebApi.Json(){public void done(JSONObject v){f.complete(v);}public void failed(String reason){f.completeExceptionally(new IllegalStateException("Spotify API: "+reason));}});JSONObject v=f.get(27,TimeUnit.SECONDS);check(r);return v;
        }
        private Object cosmos(String r,String url)throws Exception{
            if(url.startsWith("https://api.spotify.com/v1/"))return rest(r,url);
            if(!url.startsWith("https://spclient.wg.spotify.com/color-lyrics/v2/track/")&&!url.startsWith("https://spclient.wg.spotify.com/inspiredby-mix/v2/seed_to_playlist/"))throw new IllegalArgumentException("Unsupported Spotify endpoint");
            CompletableFuture<byte[]> f=new CompletableFuture<>();PlayerBridge.post(()->{try{check(r);PlayerBridge.get(url,new PlayerBridge.Result(){public void done(byte[] v){f.complete(v);}public void failed(String why){f.completeExceptionally(new IllegalStateException("Spotify internal request failed"));}});}catch(Exception e){f.completeExceptionally(e);}});byte[] b=f.get(20,TimeUnit.SECONDS);check(r);return new JSONObject(new String(b,StandardCharsets.UTF_8));
        }
        private JSONObject library(String r,JSONObject args)throws Exception{
            String source=args.optString("uri",Esperanto.LIKED_SONGS);if(!source.equals(Esperanto.LIKED_SONGS)&&!source.matches("spotify:playlist:[A-Za-z0-9]{22}"))throw new IllegalArgumentException("Unsupported playlist URI");
            int limit=Math.max(1,Math.min(100,args.optInt("limit",100))),offset=Math.max(0,args.optInt("offset",0));Esperanto.PlaylistPage p=Esperanto.parsePlaylistGet(ask(r,Esperanto.PLAYLIST,"Get",Esperanto.playlistGet(source,offset,limit),false));if(p.loading)throw new IllegalStateException("Spotify library loading");JSONArray items=new JSONArray();List<String> uris=new ArrayList<>();for(String u:p.uris)if(u!=null&&u.matches(TRACK))uris.add(u);if(!uris.isEmpty())for(Catalog.Song t:Catalog.songs(ask(r,Esperanto.METADATA,"MultigetEntity",Catalog.multiget(uris),false))){if(t.uri==null||!uris.contains(t.uri))continue;JSONArray artists=new JSONArray();for(int i=0;i<t.artists.size();i++){String u=i<t.artistUris.size()?t.artistUris.get(i):"";artists.put(new JSONObject().put("name",t.artists.get(i)).put("uri",u).put("id",id(u)));}items.put(new JSONObject().put("track",new JSONObject().put("uri",t.uri).put("id",id(t.uri)).put("name",t.name).put("artists",artists).put("duration_ms",t.millis).put("album",new JSONObject().put("name",t.album))));}return new JSONObject().put("items",items).put("total",p.length).put("offset",offset).put("next",offset+limit<p.length?"more":JSONObject.NULL);
        }
        private JSONObject rootlist(String r)throws Exception{
            Esperanto.Library lib=Esperanto.parseYourLibrary(ask(r,Esperanto.YOUR_LIBRARY,"All",Esperanto.yourLibraryAll(),false));
            if(lib.loading)throw new IllegalStateException("Spotify library loading");
            JSONArray items=new JSONArray();for(Esperanto.LibrarySource source:lib.sources){if(source.album||source.uri==null||source.uri.equals(Esperanto.LIKED_SONGS)||!source.uri.matches("spotify:playlist:[A-Za-z0-9]{22}"))continue;items.put(new JSONObject().put("uri",source.uri).put("name",source.name));}
            return new JSONObject().put("items",items);
        }
        private String id(String u){return u==null?"":u.substring(u.lastIndexOf(':')+1);}
        private byte[] snapshot(String r)throws Exception{return ask(r,Esperanto.CONTEXT_PLAYER,"GetState",MyWaveQueue.stateRequest(),true);}
        private JSONArray entries(List<MyWaveQueue.Entry> values)throws Exception{JSONArray a=new JSONArray();for(MyWaveQueue.Entry e:values)a.put(new JSONObject().put("uri",e.uri).put("uid",e.uid).put("provider",e.provider));return a;}
        private JSONObject metadata(byte[] raw,boolean context)throws Exception{
            JSONObject out=new JSONObject();Wire.Reader w=new Wire.Reader(raw);
            while(w.next()){if(context&&w.field()==22){readMeta(w.message(),out);}else if(!context&&w.field()==7){Wire.Reader p=w.message();while(p.next()){if(p.field()==1){Wire.Reader t=p.message();while(t.next()){if(t.field()==3)readMeta(t.message(),out);else t.skip();}}else p.skip();}}else w.skip();}return out;
        }
        private void readMeta(Wire.Reader e,JSONObject out)throws Exception{String k="",v="";while(e.next()){if(e.field()==1)k=e.string();else if(e.field()==2)v=e.string();else e.skip();}if(!k.isEmpty())out.put(k,v);}
        private JSONObject state(String r)throws Exception{
            byte[] raw=snapshot(r);Esperanto.PlayerState p=Esperanto.parseState(raw);MyWaveQueue q=MyWaveQueue.parse(raw);JSONArray artists=new JSONArray();for(int i=0;i<p.artistUris.size();i++){String u=p.artistUris.get(i);artists.put(new JSONObject().put("uri",u).put("id",id(u)).put("name",i==0&&p.artistName!=null?p.artistName:""));}if(artists.length()==0&&p.artistName!=null)artists.put(new JSONObject().put("name",p.artistName));JSONObject item=new JSONObject().put("uri",p.trackUri).put("uid",p.trackUid).put("name",p.title).put("artists",artists).put("album",new JSONObject().put("name",p.albumName).put("uri",p.albumUri)).put("metadata",metadata(raw,false));JSONObject data=new JSONObject().put("item",item).put("context_uri",p.contextUri).put("context_metadata",metadata(raw,true)).put("playback_id",p.playbackId==null?"":android.util.Base64.encodeToString(p.playbackId,android.util.Base64.NO_WRAP));return new JSONObject().put("data",data).put("duration",p.duration).put("position",Math.max(0,p.positionAt(System.currentTimeMillis()))).put("playing",p.playing&&!p.paused).put("liked",p.liked).put("queueVisible",p.noQueueView.isEmpty()&&q.next.size()<MyWaveQueue.CAP&&q.prev.size()<MyWaveQueue.CAP).put("next",entries(q.next)).put("prev",entries(q.prev));
        }
        private void command(String r,String method,byte[] body)throws Exception{LibraryRead.checkPlayed(Esperanto.parseResult(ask(r,Esperanto.CONTEXT_PLAYER,method,body,false)));}
        // A previous-track gesture uses Spotify's actual ContextPlayer SkipPrev command.
        // Unlike the empty request, bind it to the current playback ID and explicitly
        // request a track skip rather than seeking to the beginning of the current track.
        // Never reconstruct history or override a native restriction.
        private void skipPrevious(String r)throws Exception{
            byte[] raw=snapshot(r);
            String unavailable=MyWaveQueue.previousUnavailable(raw);
            if(unavailable!=null)throw new IllegalStateException(unavailable);
            Esperanto.PlayerState current=Esperanto.parseState(raw);
            if(current.trackUri==null||current.trackUri.isEmpty())throw new IllegalStateException("Spotify: нет активного трека");
            int result=Esperanto.parseResult(ask(r,Esperanto.CONTEXT_PLAYER,"SkipPrev",MyWaveQueue.previousRequest(current.playbackId),false));
            if(result!=Esperanto.OK){
                if(MyWaveQueue.parse(raw).prev.isEmpty())throw new IllegalStateException("Spotify: предыдущий трек недоступен в текущей истории");
                throw new IllegalStateException("Spotify: не удалось вернуться к предыдущему треку (код "+result+")");
            }
        }
        // A user-initiated library change using the existing authenticated Web API session.
        // Never send the token to the WebView, redirect it, or bypass a server denial.
        private void saveTrack(String r,String uri,boolean liked)throws Exception{
            check(r);String u=track(uri);CompletableFuture<byte[]> token=new CompletableFuture<>();
            PlayerBridge.post(()->{try{check(r);WebApi.token(new PlayerBridge.Result(){public void done(byte[] b){token.complete(b);}public void failed(String reason){token.completeExceptionally(new IllegalStateException("Spotify library authorization unavailable"));}});}catch(Exception e){token.completeExceptionally(e);}});
            String bearer=new String(token.get(10,TimeUnit.SECONDS),StandardCharsets.UTF_8);check(r);
            URL address=new URL("https://api.spotify.com/v1/me/library?uris="+java.net.URLEncoder.encode(u,"UTF-8"));
            HttpURLConnection c=(HttpURLConnection)address.openConnection();try{
                c.setInstanceFollowRedirects(false);c.setConnectTimeout(12000);c.setReadTimeout(18000);c.setRequestMethod(liked?"PUT":"DELETE");if(liked){c.setDoOutput(true);c.setFixedLengthStreamingMode(0);}c.setRequestProperty("Authorization","Bearer "+bearer);c.setRequestProperty("Accept","application/json");check(r);if(liked){try(java.io.OutputStream out=c.getOutputStream()){}}
                int status=c.getResponseCode();if(status<200||status>=300)throw new IllegalStateException("Spotify library request failed (HTTP "+status+")");check(r);
            }finally{c.disconnect();}
        }
        private String track(String u){if(u==null||!u.matches(TRACK))throw new IllegalArgumentException("Unsupported track URI");return u;}
        private Object run(String op,JSONObject a,String r)throws Exception{
            switch(op){case "profile": {String user=MyWaveAccount.username();check(r);if(user.isEmpty())throw new IllegalStateException("Spotify account not ready");return new JSONObject().put("id",user);}case "seed":return takeSeed(r);case "get":return cosmos(r,a.getString("url"));case "library":return library(r,a);case "rootlist":return rootlist(r);case "state":return state(r);case "http":return http(a);case "play":command(r,"Play",Esperanto.playContext(track(a.getString("uri")),null));break;case "pause":command(r,"Pause",Esperanto.resumeHere());break;case "resume":command(r,"Resume",Esperanto.resumeHere());break;case "next":command(r,"SkipNext",Esperanto.skipNext());break;case "back":skipPrevious(r);break;case "like":saveTrack(r,a.getString("uri"),a.getBoolean("liked"));break;
                case "add": {JSONArray items=a.getJSONArray("items");if(items.length()>30)throw new IllegalArgumentException();Esperanto.PlayerState s=Esperanto.parseState(snapshot(r));if(!s.noPlayNext.isEmpty()||!s.noQueueView.isEmpty())throw new IllegalStateException("Spotify queue restricted");for(int i=0;i<items.length();i++)command(r,"AddToQueue",MyWaveQueue.add(track(items.getJSONObject(i).getString("uri"))));break;}
                case "remove":{JSONArray items=a.getJSONArray("items");Set<String> keys=new HashSet<>();for(int i=0;i<items.length();i++){JSONObject x=items.getJSONObject(i);String uid=x.getString("uid");if(uid.isEmpty())throw new IllegalArgumentException();keys.add(track(x.getString("uri"))+"\n"+uid);}byte[] raw=snapshot(r);if(!Esperanto.parseState(raw).noQueueView.isEmpty())throw new IllegalStateException("Spotify queue restricted");byte[] request=MyWaveQueue.parse(raw).remove(keys);if(request!=null)command(r,"SetQueue",request);break;}
                default:throw new IllegalArgumentException("Unsupported bridge operation");}return true;
        }
        private JSONObject http(JSONObject a)throws Exception{
            URL u=new URL(a.getString("url"));String host=u.getHost(),method=a.optString("method","GET"),path=u.getPath();boolean loop=host.equals("localhost")||host.equals("127.0.0.1")||host.equals("[::1]");boolean post=method.equals("POST")&&path.endsWith("/chat/completions");boolean mb=method.equals("GET")&&host.equals("musicbrainz.org")&&path.startsWith("/ws/2/");if(u.getUserInfo()!=null||!(u.getProtocol().equals("https")||u.getProtocol().equals("http")&&loop)||!post&&!mb)throw new IllegalArgumentException("Unsupported HTTP endpoint");HttpURLConnection c=(HttpURLConnection)u.openConnection();try{c.setInstanceFollowRedirects(false);c.setConnectTimeout(12000);c.setReadTimeout(18000);c.setRequestMethod(method);c.setRequestProperty("Accept","application/json");if(mb)c.setRequestProperty("User-Agent","MyWave/0.7.2 (Android)");if(post){c.setDoOutput(true);c.setRequestProperty("Content-Type","application/json");JSONObject h=a.optJSONObject("headers");String auth=h==null?"":h.optString("authorization");if(auth.startsWith("Bearer "))c.setRequestProperty("Authorization",auth);byte[] b=a.getString("body").getBytes(StandardCharsets.UTF_8);try(java.io.OutputStream out=c.getOutputStream()){out.write(b);}}int status=c.getResponseCode();InputStream input=status>=400?c.getErrorStream():c.getInputStream();ByteArrayOutputStream out=new ByteArrayOutputStream();if(input!=null)try(InputStream in=input){byte[] buf=new byte[8192];int n;while((n=in.read(buf))!=-1){if(out.size()+n>4000000)throw new IllegalStateException("HTTP response too large");out.write(buf,0,n);}}return new JSONObject().put("status",status).put("body",new String(out.toByteArray(),StandardCharsets.UTF_8));}finally{c.disconnect();}
        }
    }
}
