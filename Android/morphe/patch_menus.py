from pathlib import Path

def patch(path: Path):
    s=path.read_text(); assert 'MyWavePort' not in s
    for kind,meta,flag in [('Track','TRACK_METADATA','TRASH_SONG'),('Artist','ARTIST_METADATA','TRASH_ARTIST')]:
        a=s.index(f'public static List<String[]> {kind.lower()}Items(');b=s.index('        } catch (Throwable e)',a)
        part=s[a:b];old='if (context == null || Extensions.enabled(context).isEmpty()) return items;';assert old in part
        part=part.replace(old,'if (context == null || (Extensions.enabled(context).isEmpty() && !MyWavePort.enabled())) return items;')
        anchor=f'            if (Extensions.isOn(context, Extensions.TRASH_BIN)) {{';assert anchor in part
        ru='Запустить волну по треку' if kind=='Track' else 'Запустить волну по исполнителю'; en='Start wave by track' if kind=='Track' else 'Start wave by artist'
        part=part.replace(anchor,f'            if (MyWavePort.enabled()) items.add(new String[] {{"mywave_seed", "ru".equals(java.util.Locale.getDefault().getLanguage()) ? "{ru}" : "{en}"}});\n'+anchor)
        s=s[:a]+part+s[b:]
        a=s.index(f'public static void on{kind}Item(');b=s.index('        } catch (Throwable e)',a);part=s[a:b]
        anchor=f'            if (context == null || !({flag}.equals(id) || MORE.equals(id))) return;';assert anchor in part
        part=part.replace(anchor,f'            if (context != null && "mywave_seed".equals(id)) {{ MyWavePort.openSeed(link(collection{kind}, {meta})); return; }}\n'+anchor)
        s=s[:a]+part+s[b:]
    path.write_text(s)
