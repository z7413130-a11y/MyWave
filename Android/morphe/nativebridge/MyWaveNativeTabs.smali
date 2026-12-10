.class public final Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;
.super Ljava/lang/Object;

# Existing stock string/mixing_transition_wave in Spotify 9.2.4.2644.
.method public static label()I
    .locals 1
    const v0, 0x7f121cfb
    return v0
.end method

# Used only by the bottom-navigation label renderer; stock tabs use the exact same resolver.
# The original mixing screen keeps its original translation (Вейв).
.method public static resolveLabel(Lp/nvk;I)Ljava/lang/String;
    .locals 2
    invoke-static {p0, p1}, Lp/rji;->Y(Lp/nvk;I)Ljava/lang/String;
    move-result-object v0
    invoke-static {}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->label()I
    move-result v1
    if-ne p1, v1, :stock
    const-string v1, "Вейв"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v1
    if-eqz v1, :stock
    const-string v0, "Волна"
    :stock
    return-object v0
.end method

.method public static isWave(Ljava/lang/String;)Z
    .locals 1
    const-string v0, "spotify:internal:mywave"
    invoke-virtual {v0, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v0
    return v0
.end method

.method private static uri(Ljava/lang/Object;)Ljava/lang/String;
    .locals 1
    instance-of v0, p0, Lp/kip0;
    if-eqz v0, :render
    check-cast p0, Lp/kip0;
    iget-object v0, p0, Lp/kip0;->c:Lp/djo1;
    goto :finish
    :render
    check-cast p0, Lp/neq0;
    iget-object v0, p0, Lp/neq0;->c:Lp/djo1;
    :finish
    iget-object v0, v0, Lp/djo1;->a:Ljava/lang/String;
    return-object v0
.end method

# Build the native source model used by Spotify's feature->tab and enum->tab maps.
.method private static create()Lp/kip0;
    .locals 10
    new-instance v0, Lp/kip0;
    sget-object v1, Lp/sbz;->c:Lp/sbz;
    invoke-static {}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->label()I
    move-result v2
    new-instance v3, Lp/djo1;
    const-string v4, "spotify:internal:mywave"
    invoke-direct {v3, v4}, Lp/djo1;-><init>(Ljava/lang/String;)V
    new-instance v4, Lp/meq0;
    sget-object v5, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;->INSTANCE:Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveAnalytics;
    invoke-direct {v4, v5, v5, v5}, Lp/meq0;-><init>(Lp/en50;Lp/en50;Lp/sn50;)V
    invoke-static {}, Lp/pgq0;->values()[Lp/pgq0;
    move-result-object v5
    const/4 v6, 0x6
    aget-object v5, v5, v6
    const/4 v6, 0x1
    new-instance v7, Lp/kd30;
    const-string v8, "mywave"
    invoke-direct {v7, v8}, Lp/kd30;-><init>(Ljava/lang/String;)V
    invoke-static {v7}, Ljava/util/Collections;->singleton(Ljava/lang/Object;)Ljava/util/Set;
    move-result-object v7
    const/4 v8, 0x0
    const/16 v9, 0x180
    invoke-direct/range {v0 .. v9}, Lp/kip0;-><init>(Lp/ldz;ILp/djo1;Lp/meq0;Lp/pgq0;ZLjava/util/Set;Lp/op31;I)V
    return-object v0
.end method

# Update the native linked set before either the map construction or Compose rendering.
# Only the normal Search -> Library bar receives Wave; do not corrupt other native layouts.
.method private static insert(Ljava/util/LinkedHashSet;Ljava/lang/Object;)V
    .locals 7
    new-instance v0, Ljava/util/LinkedHashSet;
    invoke-direct {v0}, Ljava/util/LinkedHashSet;-><init>()V
    const/4 v1, 0x0
    const/4 v2, 0x0
    invoke-virtual {p0}, Ljava/util/LinkedHashSet;->iterator()Ljava/util/Iterator;
    move-result-object v3
    :loop
    invoke-interface {v3}, Ljava/util/Iterator;->hasNext()Z
    move-result v4
    if-eqz v4, :done
    invoke-interface {v3}, Ljava/util/Iterator;->next()Ljava/lang/Object;
    move-result-object v4
    invoke-static {v4}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->uri(Ljava/lang/Object;)Ljava/lang/String;
    move-result-object v5
    invoke-static {v5}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->isWave(Ljava/lang/String;)Z
    move-result v6
    if-nez v6, :loop
    invoke-virtual {v0, v4}, Ljava/util/LinkedHashSet;->add(Ljava/lang/Object;)Z
    const-string v6, "spotify:find"
    invoke-virtual {v6, v5}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v6
    if-eqz v6, :library
    invoke-virtual {v0, p1}, Ljava/util/LinkedHashSet;->add(Ljava/lang/Object;)Z
    const/4 v1, 0x1
    goto :loop
    :library
    const-string v6, "spotify:collection"
    invoke-virtual {v6, v5}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v6
    if-eqz v6, :loop
    if-eqz v1, :loop
    const/4 v2, 0x1
    goto :loop
    :done
    if-eqz v1, :skip
    if-eqz v2, :skip
    invoke-virtual {p0}, Ljava/util/LinkedHashSet;->clear()V
    invoke-virtual {p0, v0}, Ljava/util/LinkedHashSet;->addAll(Ljava/util/Collection;)Z
    return-void
    :skip
    return-void
.end method

.method public static insertRaw(Ljava/util/LinkedHashSet;)V
    .locals 1
    invoke-static {}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->create()Lp/kip0;
    move-result-object v0
    invoke-static {p0, v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->insert(Ljava/util/LinkedHashSet;Ljava/lang/Object;)V
    return-void
.end method

# The stock lazy factory converts only five named fields; explicitly convert the new raw item
# using Spotify's own rip0.a factory so its state flow is shared with the source model.
.method public static insertRendered(Lp/peq0;Lp/rip0;)V
    .locals 3
    iget-object v0, p1, Lp/rip0;->a:Ljava/util/LinkedHashSet;
    invoke-virtual {v0}, Ljava/util/LinkedHashSet;->iterator()Ljava/util/Iterator;
    move-result-object v0
    :loop
    invoke-interface {v0}, Ljava/util/Iterator;->hasNext()Z
    move-result v1
    if-eqz v1, :done
    invoke-interface {v0}, Ljava/util/Iterator;->next()Ljava/lang/Object;
    move-result-object v1
    check-cast v1, Lp/kip0;
    invoke-static {v1}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->uri(Ljava/lang/Object;)Ljava/lang/String;
    move-result-object v2
    invoke-static {v2}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->isWave(Ljava/lang/String;)Z
    move-result v2
    if-eqz v2, :loop
    invoke-static {v1}, Lp/rip0;->a(Lp/kip0;)Lp/neq0;
    move-result-object v1
    iget-object v2, p0, Lp/peq0;->a:Ljava/util/LinkedHashSet;
    invoke-static {v2, v1}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->insert(Ljava/util/LinkedHashSet;Ljava/lang/Object;)V
    const-string v0, "MyWave"
    const-string v1, "Native Wave model inserted"
    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :done
    return-void
.end method

.method public static isWaveClick(Lp/tdq0;)Z
    .locals 1
    if-eqz p0, :no
    iget-object v0, p0, Lp/tdq0;->a:Lp/beq0;
    if-eqz v0, :no
    iget-object v0, v0, Lp/beq0;->c:Lp/djo1;
    if-eqz v0, :no
    iget-object v0, v0, Lp/djo1;->a:Ljava/lang/String;
    invoke-static {v0}, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveNativeTabs;->isWave(Ljava/lang/String;)Z
    move-result v0
    return v0
    :no
    const/4 v0, 0x0
    return v0
.end method

.method public static isWaveTab(Lp/pgq0;)Z
    .locals 2
    if-eqz p0, :no
    invoke-virtual {p0}, Ljava/lang/Enum;->name()Ljava/lang/String;
    move-result-object v0
    const-string v1, "MYWAVE"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v0
    return v0
    :no
    const/4 v0, 0x0
    return v0
.end method

.method public static root()Lp/sjp0;
    .locals 2
    new-instance v0, Lp/sjp0;
    const-string v1, "spotify:internal:mywave"
    invoke-direct {v0, v1}, Lp/sjp0;-><init>(Ljava/lang/String;)V
    return-object v0
.end method
