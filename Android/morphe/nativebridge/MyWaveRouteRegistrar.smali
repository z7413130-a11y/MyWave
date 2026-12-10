.class public final Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteRegistrar;
.super Ljava/lang/Object;

# Called only from the MyWave-patched route-registry constructor, after it creates its t3i.
.method public static register(Lp/t3i;Lp/raq0;)V
    .locals 3
    invoke-static {}, Lapp/spicetify/extension/spotify/extensions/MyWavePort;->enable()V
    new-instance v0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteMatcher;
    invoke-direct {v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteMatcher;-><init>()V
    new-instance v1, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveScreenFactory;
    invoke-direct {v1}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveScreenFactory;-><init>()V
    const-string v2, "MyWave"
    invoke-interface {p1, v1, v2}, Lp/raq0;->a(Lp/hs7;Ljava/lang/String;)Lp/zd50;
    move-result-object v1
    invoke-virtual {p0, v0, v1}, Lp/t3i;->a(Lp/gkj0;Lp/zd50;)V
    return-void
.end method

.method public static isWaveIntent(Landroid/content/Intent;)Z
    .locals 2
    if-eqz p0, :no
    invoke-virtual {p0}, Landroid/content/Intent;->getAction()Ljava/lang/String;
    move-result-object v0
    const-string v1, "com.spotify.navigation2.NAVIGATE"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v1
    if-eqz v1, :view
    const-string v0, "com.spotify.navigation2.URI"
    invoke-virtual {p0, v0}, Landroid/content/Intent;->getStringExtra(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v0
    goto :check
    :view
    const-string v1, "android.intent.action.VIEW"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v1
    if-eqz v1, :no
    invoke-virtual {p0}, Landroid/content/Intent;->getDataString()Ljava/lang/String;
    move-result-object v0
    :check
    invoke-static {v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->isWave(Ljava/lang/String;)Z
    move-result v0
    return v0
    :no
    const/4 v0, 0x0
    return v0
.end method

# The stock resolver throws on two matches. For our exact URI only select our registered factory.
# Null means not a MyWave request, and the original resolver runs unchanged.
.method public static onlyMine(Ljava/util/List;Lp/g571;)Ljava/util/List;
    .locals 3
    iget-object v0, p1, Lp/g571;->a:Landroid/content/Intent;
    invoke-static {v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteRegistrar;->isWaveIntent(Landroid/content/Intent;)Z
    move-result v0
    if-eqz v0, :other
    invoke-interface {p0}, Ljava/util/List;->iterator()Ljava/util/Iterator;
    move-result-object v0
    :loop
    invoke-interface {v0}, Ljava/util/Iterator;->hasNext()Z
    move-result v1
    if-eqz v1, :missing
    invoke-interface {v0}, Ljava/util/Iterator;->next()Ljava/lang/Object;
    move-result-object v1
    check-cast v1, Lp/j99;
    iget-object v2, v1, Lp/j99;->a:Lp/gkj0;
    instance-of v2, v2, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveRouteMatcher;
    if-eqz v2, :loop
    invoke-static {v1}, Ljava/util/Collections;->singletonList(Ljava/lang/Object;)Ljava/util/List;
    move-result-object v0
    return-object v0
    :missing
    new-instance v0, Ljava/lang/IllegalStateException;
    const-string v1, "MyWave route factory was not registered"
    invoke-direct {v0, v1}, Ljava/lang/IllegalStateException;-><init>(Ljava/lang/String;)V
    throw v0
    :other
    # Stock requests always continue through the original Spotify resolver.
    const/4 v0, 0x0
    return-object v0
.end method
