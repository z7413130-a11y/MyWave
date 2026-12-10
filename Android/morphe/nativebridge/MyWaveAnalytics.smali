.class public final Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;
.super Ljava/lang/Object;
.implements Lp/en50;
.implements Lp/sn50;

.field public static final INSTANCE:Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;

.method static constructor <clinit>()V
    .locals 1
    new-instance v0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;
    invoke-direct {v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;-><init>()V
    sput-object v0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;->INSTANCE:Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;
    return-void
.end method
.method private constructor <init>()V
    .locals 0
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method
# Custom pages must not impersonate official Spotify tab telemetry. mqt.l excludes this URI.
.method public invoke(Ljava/lang/Object;)Ljava/lang/Object;
    .locals 1
    const/4 v0, 0x0
    return-object v0
.end method
.method public invoke(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;
    .locals 1
    const/4 v0, 0x0
    return-object v0
.end method
