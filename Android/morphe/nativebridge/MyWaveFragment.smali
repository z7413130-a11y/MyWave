.class public final Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;
.super Lp/o950;
.implements Lp/ka50;
.implements Lp/bjo1;

.field private mounted:Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;
.field private final feature:Lp/kd30;
.field private final uri:Lp/djo1;

.method public constructor <init>()V
    .locals 2
    invoke-direct {p0}, Lp/o950;-><init>()V
    new-instance v0, Lp/kd30;
    const-string v1, "mywave"
    invoke-direct {v0, v1}, Lp/kd30;-><init>(Ljava/lang/String;)V
    iput-object v0, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->feature:Lp/kd30;
    new-instance v0, Lp/djo1;
    const-string v1, "spotify:internal:mywave"
    invoke-direct {v0, v1}, Lp/djo1;-><init>(Ljava/lang/String;)V
    iput-object v0, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->uri:Lp/djo1;
    return-void
.end method

.method public B(Landroid/content/Context;)Ljava/lang/String;
    .locals 2
    invoke-static {}, Ljava/util/Locale;->getDefault()Ljava/util/Locale;
    move-result-object v0
    invoke-virtual {v0}, Ljava/util/Locale;->getLanguage()Ljava/lang/String;
    move-result-object v0
    const-string v1, "ru"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v0
    if-eqz v0, :english
    const-string v0, "Моя волна"
    return-object v0
    :english
    const-string v0, "My Wave"
    return-object v0
.end method

.method public R()Lp/kd30;
    .locals 1
    iget-object v0, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->feature:Lp/kd30;
    return-object v0
.end method

.method public d()Lp/fbu0;
    .locals 1
    invoke-static {}, Lp/f3f;->m()Lp/fbu0;
    move-result-object v0
    return-object v0
.end method

.method public s()Ljava/lang/String;
    .locals 1
    const-string v0, "mywave"
    return-object v0
.end method

.method public getViewUri()Lp/djo1;
    .locals 1
    iget-object v0, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->uri:Lp/djo1;
    return-object v0
.end method

.method public y0(Landroid/view/LayoutInflater;Landroid/view/ViewGroup;Landroid/os/Bundle;)Landroid/view/View;
    .locals 1
    invoke-virtual {p1}, Landroid/view/LayoutInflater;->getContext()Landroid/content/Context;
    move-result-object v0
    invoke-static {v0}, Lapp/spicetify/extension/spotify/extensions/MyWavePort;->createPage(Landroid/content/Context;)Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;
    move-result-object v0
    iput-object v0, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->mounted:Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;
    invoke-virtual {v0}, Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;->view()Landroid/webkit/WebView;
    move-result-object v0
    return-object v0
.end method

.method public A0()V
    .locals 2
    invoke-super {p0}, Lp/o950;->A0()V
    iget-object v0, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->mounted:Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;
    if-eqz v0, :done
    const/4 v1, 0x0
    iput-object v1, p0, Lapp/spicetify/extension/spotify/extensions/nativebridge/MyWaveFragment;->mounted:Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;
    invoke-virtual {v0}, Lapp/spicetify/extension/spotify/extensions/MyWavePort$MountedPage;->close()V
    :done
    return-void
.end method
