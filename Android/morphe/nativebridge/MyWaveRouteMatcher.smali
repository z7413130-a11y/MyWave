.class public final Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteMatcher;
.super Ljava/lang/Object;
.implements Lp/gkj0;

.method public constructor <init>()V
    .locals 0
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method

.method public description()Ljava/lang/String;
    .locals 1
    const-string v0, "MyWave internal destination"
    return-object v0
.end method

.method public match(Ljava/lang/Object;)Z
    .locals 2
    instance-of v0, p1, Lp/g571;
    if-eqz v0, :no
    check-cast p1, Lp/g571;
    iget-object v0, p1, Lp/g571;->a:Landroid/content/Intent;
    if-eqz v0, :no
    invoke-static {v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteRegistrar;->isWaveIntent(Landroid/content/Intent;)Z
    move-result v0
    return v0
    :no
    const/4 v0, 0x0
    return v0
.end method
