/* MyWave Android 0.5.2. GPL-3.0 integration with Morphe's ActivityTracker.
 * Only inserts into a positively identified horizontal, equally weighted native tab row.
 * Unknown layouts are left alone; the tab is the only entry point. */
package app.spicetify.extension.spotify.extensions;

import android.app.Activity;
import android.app.Dialog;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.RippleDrawable;
import android.content.res.ColorStateList;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import android.widget.LinearLayout;
import android.widget.TextView;
import java.lang.ref.WeakReference;
import java.util.Locale;
import android.util.Log;

final class MyWaveNavigation {
    private static final Handler MAIN = new Handler(Looper.getMainLooper());
    private static WeakReference<Activity> host = new WeakReference<>(null);
    private static View observed;
    private static WaveTab tab;
    private static Dialog page;
    private static boolean scheduled;
    private static String lastStatus;
    private static void status(String message) {
        if (!message.equals(lastStatus)) { lastStatus = message; Log.i("MyWave", message); }
    }
    private static final Runnable UPDATE = () -> { scheduled = false; refresh(); };
    private static final ViewTreeObserver.OnGlobalLayoutListener LAYOUT = MyWaveNavigation::schedule;
    private MyWaveNavigation() {}

    static void resumed(Activity activity) {
        try {
            if (host.get() != activity) { detach(); lastStatus = null; }
            status("MyWave patch active; observing navigation");
            host = new WeakReference<>(activity);
            View decor = activity.getWindow().getDecorView();
            if (observed != decor) {
                observed = decor;
                decor.getViewTreeObserver().addOnGlobalLayoutListener(LAYOUT);
            }
            schedule();
        } catch (Throwable e) { Log.w("MyWave", "Navigation resume", e); }
    }
    static void paused(Activity activity) { if (host.get() == activity) detach(); }
    private static void schedule() { if (!scheduled) { scheduled = true; MAIN.postDelayed(UPDATE, 100); } }
    private static void detach() {
        MAIN.removeCallbacks(UPDATE); scheduled = false;
        if (observed != null && observed.getViewTreeObserver().isAlive()) observed.getViewTreeObserver().removeOnGlobalLayoutListener(LAYOUT);
        observed = null; host.clear(); remove();
    }
    private static void remove() {
        Dialog old = page; page = null; if (old != null && old.isShowing()) old.dismiss();
        WaveTab oldTab = tab; tab = null;
        if (oldTab != null && oldTab.getParent() instanceof ViewGroup) ((ViewGroup) oldTab.getParent()).removeView(oldTab);
    }
    static View bar(Activity activity, String name) {
        int id = activity.getResources().getIdentifier(name, "id", activity.getPackageName());
        return id == 0 ? null : activity.getWindow().getDecorView().findViewById(id);
    }
    static boolean visible(View v) { return v != null && v.isShown() && v.getWidth() > 0 && v.getHeight() > 0; }
    static int top(View v) { int[] p = new int[2]; v.getLocationOnScreen(p); return p[1]; }
    private static void refresh() {
        try {
            Activity activity = host.get();
            if (activity == null || activity.isFinishing() || activity.isDestroyed()) { remove(); return; }
            View bar = bar(activity, "navigation_bar");
            if (!visible(bar)) { remove(); status("Waiting for visible navigation_bar"); return; }
            if (tab != null && tab.getParent() instanceof LinearLayout && tab.isAttachedToWindow() && descendantOf(tab, bar)) return;
            remove();
            Slot slot = findRow(bar, 0);
            if (slot == null) { status("navigation_bar found; unsupported tab row: " + bar.getClass().getName()); return; }
            WaveTab button = new WaveTab(activity);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, slot.height, slot.weight);
            slot.row.addView(button, slot.index, lp);
            tab = button;
            status("Wave tab inserted");
            button.setOnClickListener(v -> open(activity, button));
        } catch (Throwable e) { remove(); Log.w("MyWave", "Navigation unsupported", e); }
    }
    private static boolean descendantOf(View child, View ancestor) {
        for (View v = child; v != null; v = v.getParent() instanceof View ? (View) v.getParent() : null) if (v == ancestor) return true;
        return false;
    }
    private static void open(Activity activity, WaveTab button) {
        if (tab != button) return;
        if (page != null && page.isShowing()) { page.dismiss(); return; }
        try {
            page = MyWavePort.openFromTab(activity, () -> { page = null; if (tab == button) button.active(false); });
            if (page != null && page.isShowing()) button.active(true);
        } catch (Throwable e) { page = null; button.active(false); Log.w("MyWave", "Open navigation page", e); }
    }

    static final class Slot {
        final LinearLayout row; final int index, height; final float weight;
        Slot(LinearLayout row, int index, int height, float weight) { this.row = row; this.index = index; this.height = height; this.weight = weight; }
    }
    // Search only inside the named navigation bar, never arbitrary lists or arbitrary Compose nodes.
    static Slot findRow(View view, int depth) {
        if (depth > 5 || !(view instanceof ViewGroup)) return null;
        ViewGroup group = (ViewGroup) view;
        if (group instanceof LinearLayout && ((LinearLayout)group).getOrientation() == LinearLayout.HORIZONTAL) {
            Slot slot = match((LinearLayout)group); if (slot != null) return slot;
        }
        for (int i=0;i<group.getChildCount();i++) { Slot slot = findRow(group.getChildAt(i), depth+1); if (slot != null) return slot; }
        return null;
    }
    private static Slot match(LinearLayout row) {
        int count = row.getChildCount();
        if (count < 3 || count > 5 || row.getWeightSum() > 0 || row.getLayoutDirection() == View.LAYOUT_DIRECTION_RTL) return null;
        int home=-1, search=-1, library=-1, height=0; float weight=0;
        for (int i=0;i<count;i++) {
            View child = row.getChildAt(i);
            if (child.getVisibility() != View.VISIBLE || !(child.getLayoutParams() instanceof LinearLayout.LayoutParams)) return null;
            LinearLayout.LayoutParams p = (LinearLayout.LayoutParams)child.getLayoutParams();
            if (p.width != 0 || p.weight <= 0 || p.leftMargin != 0 || p.rightMargin != 0) return null;
            if (i==0) { height=p.height; weight=p.weight; }
            else if (p.height!=height || Math.abs(p.weight-weight)>0.001f) return null;
            int k = kind(child, 0);
            if (k==1) { if(home!=-1)return null; home=i; }
            if (k==2) { if(search!=-1)return null; search=i; }
            if (k==3) { if(library!=-1)return null; library=i; }
        }
        return home>=0 && home<search && library==search+1 ? new Slot(row,library,height,weight) : null;
    }
    private static int label(CharSequence text) {
        if (text == null) return 0;
        String s=text.toString().trim().toLowerCase(Locale.ROOT);
        if (s.equals("home") || s.equals("главная")) return 1;
        if (s.equals("search") || s.equals("поиск")) return 2;
        if (s.equals("your library") || s.equals("library") || s.equals("медиатека") || s.equals("моя медиатека")) return 3;
        return 0;
    }
    private static int kind(View view, int depth) {
        int k=label(view.getContentDescription()); if (k!=0) return k;
        if (view instanceof TextView) { k=label(((TextView)view).getText()); if(k!=0)return k; }
        if (depth<4 && view instanceof ViewGroup) { ViewGroup g=(ViewGroup)view; for(int i=0;i<g.getChildCount();i++){k=kind(g.getChildAt(i),depth+1);if(k!=0)return k;} }
        return 0;
    }
    static final class WaveTab extends LinearLayout {
        private final View icon; private final TextView label;
        WaveTab(Activity activity) {
            super(activity); setOrientation(VERTICAL); setGravity(Gravity.CENTER); setClickable(true); setFocusable(true);
            setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_YES);
            boolean ru="ru".equals(Locale.getDefault().getLanguage());
            String title=ru?"Волна":"Wave"; setContentDescription(title);
            setBackground(new RippleDrawable(ColorStateList.valueOf(0x24ffffff), null, new ColorDrawable(Color.WHITE)));
            icon=new View(activity) {
                final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
                @Override protected void onDraw(Canvas canvas) {
                    super.onDraw(canvas); p.setColor(WaveTab.this.isSelected()?0xff1ed760:0xffb3b3b3);
                    float s=Math.min(getWidth(),getHeight())/32f; canvas.save(); canvas.translate((getWidth()-32*s)/2,(getHeight()-32*s)/2);canvas.scale(s,s);
                    int[] heights={7,15,25,11,19,6}; for(int i=0;i<heights.length;i++){float y=(32-heights[i])/2f; canvas.drawRoundRect(new RectF(2+i*5,y,5+i*5,y+heights[i]),1.5f,1.5f,p);}canvas.restore();
                }
            };
            icon.setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_NO);
            addView(icon,new LayoutParams(dp(24),dp(24)));
            label=new TextView(activity);label.setText(title);label.setTextSize(11);label.setGravity(Gravity.CENTER);label.setTypeface(Typeface.DEFAULT);label.setSingleLine(true);label.setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_NO);
            LayoutParams params=new LayoutParams(LayoutParams.MATCH_PARENT,LayoutParams.WRAP_CONTENT);params.topMargin=dp(3);addView(label,params);active(false);
        }
        int dp(float v) { return Math.round(v*getResources().getDisplayMetrics().density); }
        void active(boolean yes) { setSelected(yes); label.setTextColor(yes?0xff1ed760:0xffb3b3b3); icon.invalidate(); }
    }
}
