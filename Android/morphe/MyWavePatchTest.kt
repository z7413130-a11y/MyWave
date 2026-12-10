package app.spicetify.patches.spotify.extensions
import app.spicetify.patches.spotify.settings.settingsPatch
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.Test
class MyWavePatchTest {
    @Test fun `MyWave depends only on private bridges`() {
        assertEquals("MyWave", myWavePatch.name)
        assertFalse(myWavePatch.default)
        assertEquals(setOf(myWaveMenuPatch), myWavePatch.dependencies)
        assertNull(myWaveMenuPatch.name)
        assertEquals(setOf(playerBridgePatch), myWaveMenuPatch.dependencies)
        assertNull(playerBridgePatch.name)
        assertEquals(setOf(settingsPatch), playerBridgePatch.dependencies)
        assertNull(settingsPatch.name)
    }
}
