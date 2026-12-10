package app.spicetify.extension.spotify.extensions;

import android.app.Activity;
import android.widget.LinearLayout;
import android.widget.TextView;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;
import static org.junit.Assert.*;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 35, manifest = Config.NONE)
public class MyWaveNavigationTest {
    private Activity activity() { return Robolectric.buildActivity(Activity.class).setup().get(); }
    private LinearLayout row(Activity a,String... names) {
        LinearLayout row=new LinearLayout(a);row.setOrientation(LinearLayout.HORIZONTAL);
        for(String name:names){TextView item=new TextView(a);item.setText(name);row.addView(item,new LinearLayout.LayoutParams(0,48,1));}
        return row;
    }
    @Test public void insertsBeforeLibraryWithoutChangingNativeItems() {
        Activity a=activity();LinearLayout row=row(a,"Главная","Поиск","Медиатека");
        MyWaveNavigation.Slot slot=MyWaveNavigation.findRow(row,0);
        assertNotNull(slot);assertSame(row,slot.row);assertEquals(2,slot.index);assertEquals(48,slot.height);assertEquals(1f,slot.weight,0f);
        assertEquals(3,row.getChildCount());
        TextView library=(TextView)row.getChildAt(2);
        MyWaveNavigation.WaveTab tab=new MyWaveNavigation.WaveTab(a);
        row.addView(tab,slot.index,new LinearLayout.LayoutParams(0,slot.height,slot.weight));
        assertSame(library,row.getChildAt(3));assertFalse(tab.isSelected());tab.active(true);assertTrue(tab.isSelected());
        row.removeView(tab);assertSame(library,row.getChildAt(2));
    }
    @Test public void acceptsEnglishAndAdditionalNativeTab() {
        LinearLayout row=row(activity(),"Home","Search","Your Library","Premium");
        assertEquals(2,MyWaveNavigation.findRow(row,0).index);
    }
    @Test public void rejectsUnknownOrReorderedLayouts() {
        Activity a=activity();assertNull(MyWaveNavigation.findRow(row(a,"Home","Your Library","Search"),0));
        assertNull(MyWaveNavigation.findRow(row(a,"Home","Explore","Your Library"),0));
        assertNull(MyWaveNavigation.findRow(row(a,"Home","Search","Search","Your Library"),0));
    }
    @Test public void rejectsFixedWidthsAndExplicitWeightSum() {
        Activity a=activity();LinearLayout row=row(a,"Home","Search","Your Library");
        row.setWeightSum(3f);assertNull(MyWaveNavigation.findRow(row,0));
        row=row(a,"Home","Search","Your Library");row.getChildAt(1).setLayoutParams(new LinearLayout.LayoutParams(90,48));assertNull(MyWaveNavigation.findRow(row,0));
    }
}
