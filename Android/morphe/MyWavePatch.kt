package app.spicetify.patches.spotify.extensions

import app.morphe.patcher.patch.bytecodePatch
import app.spicetify.patches.spotify.settings.enableSetting
import app.spicetify.patches.spotify.spotifyCompatibility

/** An independently selectable patch. Spicetify extensions pulls in settings and the player bridge. */
@Suppress("unused")
val myWavePatch = bytecodePatch(
    name = "MyWave",
    description = "Adds the Wave tab between Search and Your Library. Installs the required Spicetify extensions automatically. No in-app settings switch.",
    default = false,
) {
    compatibleWith(spotifyCompatibility)
    dependsOn(extensionsPatch)
    execute { enableSetting("myWave") }
}
