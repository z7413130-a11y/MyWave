.class public final Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveScreenFactory;
.super Ljava/lang/Object;
.implements Lp/hs7;

.method public constructor <init>()V
    .locals 0
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method

.method public h(Landroid/content/Intent;Lp/u0a1;)Lio/reactivex/rxjava3/core/Single;
    .locals 3
    new-instance v0, Landroid/os/Bundle;
    invoke-direct {v0}, Landroid/os/Bundle;-><init>()V
    const-string v1, "FeatureIdentifier.InternalReferrer.Self"
    const/4 v2, 0x1
    invoke-virtual {v0, v1, v2}, Landroid/os/Bundle;->putBoolean(Ljava/lang/String;Z)V
    const-class v1, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;
    new-instance v2, Lp/naq0;
    invoke-direct {v2, v0, v1}, Lp/naq0;-><init>(Landroid/os/Bundle;Ljava/lang/Class;)V
    invoke-static {v2}, Lio/reactivex/rxjava3/core/Single;->just(Ljava/lang/Object;)Lio/reactivex/rxjava3/core/Single;
    move-result-object v0
    return-object v0
.end method
