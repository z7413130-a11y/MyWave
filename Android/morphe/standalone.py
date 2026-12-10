"""Reduce the pinned upstream build to a single public patch; retain licensed internal ABI helpers."""
from pathlib import Path
import re, shutil

def replace(path, old, new):
    s=path.read_text(); assert s.count(old)==1, (path,old); path.write_text(s.replace(old,new))

def isolate(up):
    base=up/'patches/src/main/kotlin/app/spicetify/patches/spotify'
    ext=base/'extensions/ExtensionsPatch.kt'
    s=ext.read_text(); start=s.index('@Suppress("unused")\nval extensionsPatch ='); end=s.index('/** Refuses to patch',start)
    # Retain exactly the two verified native context menu anchors; no Home, Search, Library, shuffle, or podcast hooks.
    a=s.index('        val trackMenu =',start); b=s.index('        // A and B:',a)
    checks=s[a:b]
    a=s.index('        trackMenu.addInstructions(1725,',b); b=s.index('        homeFeeds.addInstructions',a)
    hooks=s[a:b]
    s=s[:start]+'''/** MyWave-only context actions, using the existing native menu ABI. */
internal val myWaveMenuPatch = bytecodePatch {
    dependsOn(playerBridgePatch)
    execute {
        checkSnapshot { it == TRACK_MENU || it == ARTIST_MENU }
'''+checks+hooks+'''    }
}

'''+s[end:]
    ext.write_text(s)
    # No optional public upstream patches may be loaded from the standalone artifact.
    for folder in ['ads','home','localfiles','navigation','privacy','theme']:
        shutil.rmtree(base/folder)
    # The settings bridge is private, but directly adds a MyWave preferences row.
    settings=base/'settings/SettingsPatch.kt'
    replace(settings,'const-string v0, "spicetify_settings"','const-string v0, "mywave_settings"')
    replace(settings,'${EXTENSION}PatchSettings;->initialize(Landroid/content/Context;)V','Lapp/spicetify/extension/spotify/extensions/MyWavePort;->initialize(Landroid/content/Context;)V')
    smali=up/'patches/src/main/smali'
    p=smali/'SettingsBridge.smali';s=p.read_text();assert s.count('"spicetify_settings"')==2 and s.count('"Spicetify"')==2
    p.write_text(s.replace('"spicetify_settings"','"mywave_settings"').replace('"spicetify:settings"','"mywave:settings"').replace('"Spicetify"','"MyWave"').replace('"Preferences for installed patches"','"Wave and AI preferences"'))
    replace(smali/'SettingsBridge.smali','sget-object v4, Lp/k6z;->c:Lp/k6z;','sget-object v4, Lp/sbz;->c:Lp/sbz;')
    p=smali/'Navigator.smali';replace(p,'"spicetify:settings"','"mywave:settings"');replace(p,'Lapp/spicetify/extension/spotify/settings/SpicetifySettingsScreen;->open(Landroid/app/Activity;)V','Lapp/spicetify/extension/spotify/extensions/MyWavePort;->openSettings(Landroid/app/Activity;)V')
    pkg=up/'extensions/extension/src/main/java/app/spicetify/extension/spotify/extensions'
    replace(pkg/'PlayerBridge.java','onCosmos(nativeRouter, InstalledPatches.extensions());','onCosmos(nativeRouter, false);')
    # Add narrow, separate handlers. Keep the upstream methods intact for their own unit tests;
    # only the MyWave methods are wired to the native menu in this bundle.
    p=pkg/'ExtensionMenus.java';s=p.read_text(); methods=[]
    for kind, field in [('Track','TRACK_METADATA'),('Artist','ARTIST_METADATA')]:
        ru='Запустить волну по треку' if kind=='Track' else 'Запустить волну по исполнителю';en='Start wave by track' if kind=='Track' else 'Start wave by artist'
        methods.append(f'''    public static List<String[]> myWave{kind}Items(Object collection{kind}) {{
        List<String[]> items = new ArrayList<>();
        try {{
            if (MyWavePort.enabled() && link(collection{kind}, {field}) != null)
                items.add(new String[] {{"mywave_seed", "ru".equals(java.util.Locale.getDefault().getLanguage()) ? "{ru}" : "{en}"}});
        }} catch (Throwable e) {{ Log.w("MyWave", "Could not build seed menu", e); }}
        return items;
    }}
    public static void onMyWave{kind}Item(String id, Object collection{kind}) {{
        try {{ if ("mywave_seed".equals(id) && MyWavePort.enabled()) MyWavePort.openSeed(link(collection{kind}, {field})); }}
        catch (Throwable e) {{ Log.w("MyWave", "Could not open seed", e); }}
    }}
''')
        replace(smali/'MenuBridge.smali',f'ExtensionMenus;->{kind.lower()}Items(',f'ExtensionMenus;->myWave{kind}Items(')
        replace(smali/'MenuAction.smali',f'ExtensionMenus;->on{kind}Item(',f'ExtensionMenus;->onMyWave{kind}Item(')
    pos=s.index('    public static List<String[]> trackItems(')
    p.write_text(s[:pos]+'\n'.join(methods)+s[pos:])
    # Old upstream tests depend on removed public patch declarations; retain the standalone test.
    tests=up/'patches/src/test/kotlin/app/spicetify/patches/spotify'
    for p in tests.rglob('*.kt'):
        if p.name not in ('MyWavePatchTest.kt','NativeSettingsAbiTest.kt'): p.unlink()
    gradle=up/'patches/build.gradle.kts'
    replace(gradle,'name = "Spicetify Android patches"','name = "MyWave Android patches"')
    replace(gradle,'description = "Spotify Android customization patches compatible with Morphe"','description = "Standalone MyWave for Spotify Android, built with Morphe"')
    s=gradle.read_text();assert s.count('https://github.com/spicetify/morphe-patches')==2
    gradle.write_text(s.replace('https://github.com/spicetify/morphe-patches','https://github.com/z7413130-a11y/MyWave').replace('author = "Spicetify"','author = "MyWave (includes licensed Spicetify code)"'))
    replace(up/'gradle.properties','version = 1.4.0','version = 0.7.12')
    # Verify the only named public patch declaration is MyWave.
    named=[]
    for p in base.rglob('*.kt'):
        named.extend(re.findall(r'(?:bytecodePatch|resourcePatch)\s*\(\s*name\s*=\s*"([^"]+)"',p.read_text()))
    assert named==['MyWave'],named
    assert 'homeFeeds.addInstructions' not in ext.read_text() and 'libraryChips.addInstructions' not in ext.read_text()
    print('PASS: only MyWave is publicly selectable; internal settings, player and two seed menu hooks remain')
