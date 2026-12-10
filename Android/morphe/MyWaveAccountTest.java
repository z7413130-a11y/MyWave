package app.spicetify.extension.spotify.extensions;

public final class MyWaveAccountTest {
    static void expect(boolean v) { if(!v) throw new AssertionError(); }
    public static void main(String[] args) {
        Object a=new Object(), b=new Object();
        expect(MyWaveAccount.identity("r").isEmpty());
        MyWaveAccount.capture(a, "alice");
        String first=MyWaveAccount.identity("r");
        expect(!first.isEmpty() && MyWaveAccount.username().equals("alice"));
        expect(MyWaveAccount.identity("").isEmpty());
        MyWaveAccount.capture(a, "alice");
        expect(first.equals(MyWaveAccount.identity("r")));
        expect(!first.equals(MyWaveAccount.identity("new-router")));
        MyWaveAccount.capture(b,"bob");
        String second=MyWaveAccount.identity("r");
        expect(!first.equals(second));
        MyWaveAccount.clear(a);
        expect(second.equals(MyWaveAccount.identity("r")) && MyWaveAccount.username().equals("bob"));
        MyWaveAccount.clear(b);
        expect(MyWaveAccount.identity("r").isEmpty() && MyWaveAccount.username().isEmpty());
        MyWaveAccount.capture(b,"");
        expect(MyWaveAccount.identity("r").isEmpty());
        System.out.println("PASS: native account lifecycle, disconnected router, switching and old owner shutdown");
    }
}
