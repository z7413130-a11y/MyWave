package app.spicetify.patches.spotify.extensions

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class MyWavePatchTest {
    @Test fun `MyWave is independently selectable and requires Spicetify extensions`() {
        assertEquals("MyWave", myWavePatch.name)
        assertFalse(myWavePatch.default)
        assertEquals("Spicetify extensions", extensionsPatch.name)
        assertTrue(myWavePatch.dependencies.contains(extensionsPatch))
        assertFalse(extensionsPatch.dependencies.contains(myWavePatch))
    }
}
