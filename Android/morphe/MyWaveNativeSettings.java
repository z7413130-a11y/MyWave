package app.spicetify.extension.spotify.settings;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.Dialog;
import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.os.Handler;
import android.os.Looper;
import android.text.InputFilter;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.webkit.WebView;
import android.widget.CompoundButton;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.SeekBar;
import android.widget.TextView;
import android.widget.Toast;
import android.widget.Switch;
import android.widget.ImageView;
import android.graphics.drawable.Drawable;
import android.text.TextWatcher;
import android.text.Editable;
import android.view.ViewGroup;
import org.json.JSONObject;

/** Android-native preferences in the style of the original Spotify settings reference.
 * Uses SpotifyStyle's stock font/icon resources and reference-sized switch drawables.
 * The existing WebView is a hidden engine/transport only. It never renders this page. */
public final class MyWaveNativeSettings {
    private static final String API="window.__mwNativePreferences";
    private final Activity activity;
    private final Dialog dialog;
    private final WebView engine;
    private final Handler handler=new Handler(Looper.getMainLooper());
    private final LinearLayout content;
    private final String[] providerIds={"openai","deepseek","gemini","groq","openrouter","local","custom"};
    private JSONObject ui=new JSONObject(), draft=new JSONObject();
    private String account="", pendingKey="", testing="", message="";
    private boolean hasKey, pending, disposed;
    private TextView status;
    private EditText searchField;
    private boolean searchOpen, hasGroup;

    public MyWaveNativeSettings(Activity activity, Dialog dialog, WebView engine){
        this.activity=activity;this.dialog=dialog;this.engine=engine;
        content=SpotifyStyle.column(activity);
        content.setPadding(0,dp(8),0,dp(24));
        renderLoading();
    }
    public View create(){
        View footer=new View(activity);footer.setVisibility(View.GONE);
        View screen=SpotifyStyle.screen(dialog,"MyWave",content,footer,true);
        installSearch(screen);
        FrameLayout host=new FrameLayout(activity);
        // Keep the existing account-scoped engine alive when Wave is not mounted. No HTML controls.
        engine.setAlpha(0f);engine.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
        host.addView(engine,new FrameLayout.LayoutParams(1,1,Gravity.TOP|Gravity.START));
        host.addView(screen,new FrameLayout.LayoutParams(-1,-1));
        return host;
    }
    /** Same header geometry as stock settings. The search actually filters this page. */
    private void installSearch(View screen){
        if(!(screen instanceof LinearLayout))return;
        LinearLayout shell=(LinearLayout)screen;
        View header=shell.getChildAt(0);
        if(!(header instanceof FrameLayout))return;
        FrameLayout bar=(FrameLayout)((FrameLayout)header).getChildAt(0);
        Drawable icon=SpotifyStyle.icon(activity,"encore_icon_search_24");
        View search;
        if(icon!=null){ImageView image=new ImageView(activity);image.setImageDrawable(icon);image.setScaleType(ImageView.ScaleType.CENTER);search=image;}
        else{search=new View(activity){@Override protected void onDraw(android.graphics.Canvas canvas){super.onDraw(canvas);float cx=getWidth()/2f,cy=getHeight()/2f;android.graphics.Paint paint=new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);paint.setColor(Color.WHITE);paint.setStyle(android.graphics.Paint.Style.STROKE);paint.setStrokeWidth(dp(2));paint.setStrokeCap(android.graphics.Paint.Cap.ROUND);canvas.drawCircle(cx-dp(2),cy-dp(2),dp(8),paint);canvas.drawLine(cx+dp(4),cy+dp(4),cx+dp(11),cy+dp(11),paint);}};}
        search.setContentDescription(tr("Поиск в настройках MyWave","Search MyWave settings"));search.setFocusable(true);search.setBackground(SpotifyStyle.selectable(activity,true));
        FrameLayout.LayoutParams end=new FrameLayout.LayoutParams(dp(48),dp(48),Gravity.END|Gravity.CENTER_VERTICAL);end.setMarginEnd(dp(4));bar.addView(search,end);
        searchField=new EditText(activity);SpotifyStyle.style(searchField);searchField.setSingleLine(true);searchField.setHint(tr("Поиск в настройках","Search settings"));searchField.setVisibility(View.GONE);
        LinearLayout.LayoutParams field=new LinearLayout.LayoutParams(-1,dp(48));field.setMargins(dp(16),dp(8),dp(16),dp(8));shell.addView(searchField,1,field);
        searchField.addTextChangedListener(new TextWatcher(){public void beforeTextChanged(CharSequence v,int a,int c,int f){}public void onTextChanged(CharSequence v,int a,int b,int c){filter();}public void afterTextChanged(Editable v){}});
        search.setOnClickListener(v->{searchOpen=!searchOpen;searchField.setVisibility(searchOpen?View.VISIBLE:View.GONE);android.view.inputmethod.InputMethodManager ime=(android.view.inputmethod.InputMethodManager)activity.getSystemService(Context.INPUT_METHOD_SERVICE);if(searchOpen){searchField.requestFocus();if(ime!=null)ime.showSoftInput(searchField,android.view.inputmethod.InputMethodManager.SHOW_IMPLICIT);}else{searchField.setText("");if(ime!=null)ime.hideSoftInputFromWindow(searchField.getWindowToken(),0);}});
    }
    private String searchable(View v){StringBuilder b=new StringBuilder();if(v instanceof TextView)b.append(((TextView)v).getText()).append(' ');if(v.getContentDescription()!=null)b.append(v.getContentDescription()).append(' ');if(v instanceof ViewGroup){ViewGroup g=(ViewGroup)v;for(int i=0;i<g.getChildCount();i++)b.append(searchable(g.getChildAt(i)));}return b.toString().toLowerCase(java.util.Locale.ROOT);}
    private void filter(){String q=searchField==null?"":searchField.getText().toString().trim().toLowerCase(java.util.Locale.ROOT);for(int i=0;i<content.getChildCount();i++){View v=content.getChildAt(i);v.setVisibility(q.isEmpty()||searchable(v).contains(q)?View.VISIBLE:View.GONE);}}
    public void start(){handler.post(poll);}
    public void dispose(){
        disposed=true;handler.removeCallbacksAndMessages(null);pendingKey="";
        engine.evaluateJavascript("if("+API+")"+API+".cancel()",null);
    }
    private boolean active(){return !disposed&&dialog.isShowing()&&!activity.isFinishing()&&!activity.isDestroyed();}
    private int dp(int value){return SpotifyStyle.dp(activity,value);}
    private boolean en(){return "en".equals(ui.optString("locale",java.util.Locale.getDefault().getLanguage().equals("ru")?"ru":"en"));}
    private String tr(String ru,String english){return en()?english:ru;}
    private void toast(String text){Toast.makeText(activity,text,Toast.LENGTH_SHORT).show();}
    private static String q(String s){return JSONObject.quote(s);}
    private static JSONObject copy(JSONObject s){try{return new JSONObject(s.toString());}catch(Exception e){throw new IllegalStateException(e);}}
    private void put(JSONObject obj,String key,Object value){try{obj.put(key,value);}catch(Exception e){throw new IllegalStateException(e);}}
    private interface Result {void accept(JSONObject value);}
    private void eval(String expr,Result result){
        engine.evaluateJavascript("(function(){try{return "+API+"?"+API+"."+expr+":{ready:false};}catch(e){return {ok:false,ready:false};}})()",raw->{
            if(!active())return;
            JSONObject value;
            try{value=new JSONObject(raw==null?"{}":raw);}catch(Exception e){value=new JSONObject();}
            try{result.accept(value);}catch(RuntimeException|LinkageError failure){showError(failure);}
        });
    }
    private final Runnable poll=new Runnable(){public void run(){
        if(!active())return;
        if(!pending)eval("snapshot()",MyWaveNativeSettings.this::refresh);
        handler.postDelayed(this,1500);
    }};
    private boolean ready(JSONObject value){return value.optBoolean("ready")&&!value.optString("account").isEmpty()&&value.optJSONObject("ui")!=null&&value.optJSONObject("config")!=null;}
    private void refresh(JSONObject value){
        if(!ready(value)){
            if(!account.isEmpty()){account="";pendingKey="";draft=new JSONObject();renderLoading();}
            return;
        }
        if(!account.equals(value.optString("account"))){
            account=value.optString("account");ui=copy(value.optJSONObject("ui"));draft=copy(value.optJSONObject("config"));
            pendingKey="";hasKey=value.optBoolean("hasKey");testing=value.optString("testing");message=value.optString("message");render();return;
        }
        testing=value.optString("testing");if(!testing.isEmpty())message=value.optString("message");refreshStatus();
    }
    private void renderLoading(){
        content.removeAllViews();
        TextView loading=SpotifyStyle.body(activity,tr("Подключение к аккаунту Spotify… Настройки доступны после входа.","Connecting to Spotify account… Sign in to edit preferences."));loading.setPadding(dp(16),dp(8),dp(16),dp(8));content.addView(loading);
    }
    private <T extends View> T widget(String name,Class<T> base){
        try{return base.cast(Class.forName(name,true,activity.getClassLoader()).getConstructor(Context.class).newInstance(activity));}
        catch(ReflectiveOperationException|LinkageError e){throw new IllegalStateException("Spotify native settings widget unavailable: "+name,e);}
    }
    private TextView text(String value,int size,boolean bold,int color){
        return SpotifyStyle.text(activity,value,size,color,bold?SpotifyStyle.Font.BOLD:SpotifyStyle.Font.REGULAR);
    }
    private void group(String title){
        if(hasGroup)SpotifyStyle.divider(content);hasGroup=true;
        TextView t=SpotifyStyle.text(activity,title,20,Color.WHITE,SpotifyStyle.Font.TITLE);
        t.setPadding(dp(16),dp(24),dp(16),dp(14));SpotifyStyle.heading(t);
        content.addView(t,new LinearLayout.LayoutParams(-1,-2));
    }
    private void note(String description){
        TextView t=SpotifyStyle.body(activity,description);t.setPadding(dp(16),dp(8),dp(16),dp(8));content.addView(t,new LinearLayout.LayoutParams(-1,-2));
    }
    /** Match the regular Spotify settings row: label/description on left, native control on right. */
    private View row(String title,String summary,View trailing,Runnable action){
        LinearLayout row=SpotifyStyle.row(activity);row.setMinimumHeight(dp(64));
        row.setPadding(dp(16),dp(12),dp(16),dp(12));
        LinearLayout labels=SpotifyStyle.column(activity);
        TextView label=SpotifyStyle.text(activity,title,16,Color.WHITE,SpotifyStyle.Font.REGULAR);labels.addView(label,new LinearLayout.LayoutParams(-1,-2));
        if(summary!=null&&!summary.isEmpty()){TextView detail=SpotifyStyle.text(activity,summary,14,SpotifyStyle.SUBDUED,SpotifyStyle.Font.REGULAR);detail.setPadding(0,dp(5),0,0);labels.addView(detail,new LinearLayout.LayoutParams(-1,-2));}
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-2,1);lp.setMarginEnd(dp(16));row.addView(labels,lp);
        if(trailing!=null)row.addView(trailing,new LinearLayout.LayoutParams(-2,-2));
        if(action!=null){row.setOnClickListener(v->action.run());row.setFocusable(true);}else row.setBackground(null);
        content.addView(row,new LinearLayout.LayoutParams(-1,-2));return row;
    }
    private CompoundButton switchWidget(String title,boolean checked,CompoundButton.OnCheckedChangeListener listener){
        Switch control=new Switch(activity);SpotifyStyle.style(control);control.setChecked(checked);control.setContentDescription(title);control.setOnCheckedChangeListener(listener);return control;
    }
    private void toggle(String key,String title,boolean fallback){toggle(key,title,null,fallback);}
    private void toggle(String key,String title,String description,boolean fallback){
        boolean initial=ui.optBoolean(key,fallback);
        CompoundButton control=switchWidget(title,initial,(button,checked)->{
            if(pending){button.setOnCheckedChangeListener(null);button.setChecked(ui.optBoolean(key,fallback));render();return;}
            pending=true;button.setEnabled(false);final String owner=account;
            eval("set("+q(owner)+","+q(key)+","+checked+")",r->{pending=false;if(!owner.equals(account))return;
                if(!r.optBoolean("ok")||!ready(r)){toast(r.optString("error",tr("Не удалось сохранить","Could not save")));refresh(r);render();return;}
                ui=copy(r.optJSONObject("ui"));button.setEnabled(true);
            });
        });
        row(title,description,control,()->{if(control.isEnabled())control.toggle();});
    }
    private void slider(String key,String title,int fallback){
        int initial=ui.optInt(key,fallback);TextView value=text(initial+"%",14,false,SpotifyStyle.SUBDUED);
        row(title,null,value,null);
        SeekBar slider=new SeekBar(activity);slider.setMax(100);slider.setProgress(initial);
        slider.setProgressTintList(ColorStateList.valueOf(SpotifyStyle.accent()));slider.setThumbTintList(ColorStateList.valueOf(Color.WHITE));slider.setContentDescription(title);
        slider.setPadding(dp(16),0,dp(16),0);
        content.addView(slider,new LinearLayout.LayoutParams(-1,dp(44)));
        slider.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onStartTrackingTouch(SeekBar s){}
            public void onProgressChanged(SeekBar s,int progress,boolean user){value.setText(progress+"%");}
            public void onStopTrackingTouch(SeekBar s){if(pending){s.setProgress(ui.optInt(key,fallback));return;}write(key,s.getProgress(),false);}
        });
    }
    private void write(String key,Object value,boolean rebuild){
        if(pending)return;pending=true;String owner=account;
        String encoded=value instanceof String?q((String)value):String.valueOf(value);
        eval("set("+q(owner)+","+q(key)+","+encoded+")",r->{pending=false;if(!owner.equals(account))return;
            if(!r.optBoolean("ok")||!ready(r)){toast(r.optString("error",tr("Не удалось сохранить","Could not save")));refresh(r);render();return;}
            ui=copy(r.optJSONObject("ui"));if(rebuild)render();
        });
    }
    private void choose(String title,String[] names,int selected,java.util.function.IntConsumer action){
        if(pending||"running".equals(testing))return;final String owner=account;
        new AlertDialog.Builder(activity).setTitle(title).setSingleChoiceItems(names,selected,(d,which)->{d.dismiss();if(active()&&owner.equals(account))action.accept(which);}).setNegativeButton(android.R.string.cancel,null).show();
    }
    private void edit(String title,String previous,boolean secret,int maximum,java.util.function.Consumer<String> action){
        if(pending||"running".equals(testing))return;String owner=account;
        EditText field=widget("com.google.android.material.textfield.TextInputEditText",EditText.class);field.setSingleLine(true);
        field.setInputType(InputType.TYPE_CLASS_TEXT|(secret?InputType.TYPE_TEXT_VARIATION_PASSWORD:InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS));
        field.setFilters(new InputFilter[]{new InputFilter.LengthFilter(maximum)});if(!secret)field.setText(previous);
        field.setHint(secret?tr("Введите API-ключ","Enter API key"):title);
        field.setSelectAllOnFocus(!secret);field.setTextColor(Color.WHITE);
        LinearLayout wrapper=SpotifyStyle.column(activity);wrapper.setPadding(dp(24),dp(8),dp(24),0);wrapper.addView(field,new LinearLayout.LayoutParams(-1,-2));
        AlertDialog child=new AlertDialog.Builder(activity).setTitle(title).setView(wrapper).setPositiveButton(android.R.string.ok,(d,w)->{if(active()&&owner.equals(account))action.accept(field.getText().toString().trim());field.setText("");}).setNegativeButton(android.R.string.cancel,(d,w)->field.setText("")).create();
        child.show();field.requestFocus();if(child.getWindow()!=null)child.getWindow().setSoftInputMode(android.view.WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE);
    }
    private void draft(String key,Object value){put(draft,key,value);render();save("save");}
    private void save(String mode){
        if(pending||account.isEmpty()||"running".equals(testing))return;pending=true;refreshStatus();
        String owner=account;String args=q(owner)+","+draft.toString()+","+q(pendingKey);
        String expr=mode.equals("test")?"test("+args+")":"save("+args+","+mode.equals("clear")+")";
        eval(expr,r->{pending=false;if(!owner.equals(account))return;
            if(!r.optBoolean("ok")||!ready(r)){message=r.optString("error",tr("Не удалось сохранить настройки","Could not save settings"));if(!ready(r))refresh(r);refreshStatus();return;}
            ui=copy(r.optJSONObject("ui"));draft=copy(r.optJSONObject("config"));hasKey=r.optBoolean("hasKey");pendingKey="";testing=r.optString("testing");
            message=mode.equals("test")?r.optString("message"):tr("Сохранено. Применится при следующем запуске волны.","Saved. Applies on next wave launch.");render();
        });
    }
    private void refreshStatus(){
        boolean running="running".equals(testing);
        if(status!=null)status.setText(running?tr("Проверяем подключение…","Testing connection…"):message);
    }
    private void showError(Throwable failure){
        android.util.Log.w("MyWave","Native settings renderer failed",failure);content.removeAllViews();handler.removeCallbacksAndMessages(null);pendingKey="";account="";disposed=true;content.addView(SpotifyStyle.body(activity,tr("Не удалось открыть нативные настройки MyWave. Вернись назад и сообщи об ошибке.","Could not open native MyWave preferences. Go back and report this error.")));
    }
    private void render(){try{renderPage();filter();}catch(RuntimeException|LinkageError e){showError(e);}}
    private void renderPage(){
        if(account.isEmpty()){renderLoading();return;}
        content.removeAllViews();hasGroup=false;status=null;
        group(tr("Алгоритм рекомендаций","Recommendation engine"));
        boolean ai=draft.optBoolean("enabled");
        row(tr("Режим волны","Wave mode"),ai?"MyWave AI Beta":tr("Обычный режим","Standard mode"),null,()->choose(tr("Режим волны","Wave mode"),new String[]{tr("Обычный режим","Standard mode"),"MyWave AI Beta"},ai?1:0,i->draft("enabled",i==1)));
        if(ai){
            String[] providers={"OpenAI","DeepSeek","Google Gemini","Groq","OpenRouter",tr("Локальная модель","Local model"),tr("Свой API","Custom API")};
            int selected=java.util.Arrays.asList(providerIds).indexOf(draft.optString("provider","deepseek"));if(selected<0)selected=1;
            final int choice=selected;
            row(tr("Поставщик ИИ","AI provider"),providers[choice],null,()->choose(tr("Поставщик ИИ","AI provider"),providers,choice,i->{if(i!=choice){put(draft,"provider",providerIds[i]);put(draft,"model","");put(draft,"endpoint",i==5?"http://127.0.0.1:11434/v1":"");pendingKey="";hasKey=false;render();if(i!=6)save("save");}}));
            row(tr("Модель","Model"),draft.optString("model","").isEmpty()?tr("Указать модель","Enter model"):draft.optString("model"),null,()->edit(tr("Модель","Model"),draft.optString("model"),false,160,v->draft("model",v)));
            if(choice>=5)row(tr("Адрес API","API base URL"),draft.optString("endpoint","").isEmpty()?tr("Указать адрес","Enter address"):draft.optString("endpoint"),null,()->edit(tr("Адрес API","API base URL"),draft.optString("endpoint"),false,500,v->{if(!v.equals(draft.optString("endpoint"))){pendingKey="";hasKey=false;}draft("endpoint",v);}));
            row(tr("API-ключ","API key"),!pendingKey.isEmpty()?tr("Новый ключ введён","New key entered"):hasKey?tr("Ключ сохранён","Key saved"):tr("Введите ключ","Enter key"),null,()->edit(tr("API-ключ","API key"),"",true,500,v->{pendingKey=v;render();if(!v.isEmpty())save("save");}));
            String fallback=tr("Обычный режим при недоступности ИИ","Standard mode if AI unavailable");
            CompoundButton switcher=switchWidget(fallback,draft.optBoolean("fallback",true),(b,c)->{put(draft,"fallback",c);save("save");});row(fallback,null,switcher,switcher::toggle);
            note(tr("Введённый музыкальный запрос и данные исходной песни передаются выбранному поставщику ИИ. Токены и история Spotify не отправляются. Ключ хранится локально отдельно для аккаунта и адреса API; он не зашифрован. Возможна платная тарификация.","The music request and reference song data are sent to the chosen AI provider. Spotify tokens and history are not sent. The key is stored locally per account and endpoint; it is not encrypted. Charges may apply."));
        }
        if(ai){row(tr("Сохранить настройки ИИ","Save AI settings"),null,null,()->save("save"));row(tr("Проверить подключение","Test connection"),null,null,()->save("test"));row(tr("Удалить ключ","Clear key"),null,null,()->save("clear"));}
        status=text("",13,false,SpotifyStyle.SUBDUED);status.setPadding(dp(16),dp(8),dp(16),0);status.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);content.addView(status,new LinearLayout.LayoutParams(-1,-2));refreshStatus();
        group(tr("Оформление и анимация","Appearance and animation"));
        toggle("coverColors",tr("Цвета из обложки","Album cover colors"),tr("Использовать цвета текущей обложки в анимации волны.","Use the current cover colors in the wave animation."),true);toggle("bass",tr("Реакция на ритм","Rhythm reaction"),tr("Использовать данные ритма Spotify, если доступны.","Use Spotify rhythm data when available."),true);
        toggle("transitions",tr("Плавные переходы цветов","Smooth color transitions"),tr("Плавно менять цвета при переключении треков.","Blend colors when changing tracks."),true);
        toggle("cardMotion",tr("Анимации карточек","Card animations"),tr("Использовать анимации в подборках MyWave.","Animate MyWave recommendation cards."),true);
        toggle("performance",tr("Режим производительности","Performance mode"),tr("Отключить движение облаков и реакцию на ритм.","Disable cloud motion and rhythm reaction."),false);
        slider("intensity",tr("Интенсивность анимации","Animation intensity"),70);slider("blur",tr("Сила размытия","Blur strength"),60);
        group(tr("Главная страница MyWave","MyWave home"));
        toggle("showGenres",tr("Показывать жанры","Show genres"),tr("Отображать подборки по жанрам.","Show genre recommendations."),true);
        toggle("showArtists",tr("Показывать исполнителей","Show artists"),tr("Отображать волны в стиле любимых исполнителей.","Show waves inspired by favorite artists."),true);
        toggle("showStats",tr("Показывать музыкальную статистику","Show listening statistics"),tr("Отображать статистику прослушиваний в MyWave.","Show listening statistics in MyWave."),true);
        group(tr("Язык и профиль","Language and profile"));
        row(tr("Язык интерфейса","Interface language"),en()?"English":"Русский",null,()->choose(tr("Язык интерфейса","Interface language"),new String[]{"Русский","English"},en()?1:0,i->write("locale",i==0?"ru":"en",true)));
        note(tr("Настройки и статистика разделены по аккаунтам Spotify.","Settings and statistics are separated by Spotify account."));
        group(tr("Версия MyWave","MyWave version"));row("Android","0.7.7 / 0.9.3 AI Beta",null,null);
    }
}
