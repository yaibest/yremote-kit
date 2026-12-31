// The example against a host that only grants let in (grant-server.py): the arguments say where it is (server) and which folder
// of the computer's to use (folder, a temporary one with hello.txt in it). What the host was told and what is in the folder
// afterwards is the script's to look at.
package org.example.kitviewer.uitest

import android.content.Intent
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.By
import androidx.test.uiautomator.BySelector
import androidx.test.uiautomator.StaleObjectException
import androidx.test.uiautomator.UiDevice
import androidx.test.uiautomator.UiObject2
import androidx.test.uiautomator.Until
import org.junit.Assert.assertFalse
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.util.regex.Pattern

private const val APP = "org.example.kitviewer"

@RunWith(AndroidJUnit4::class)
class ViewerTest {
    private val ins = InstrumentationRegistry.getInstrumentation()
    private val dev = UiDevice.getInstance(ins)
    private val env = InstrumentationRegistry.getArguments()
    private val shots = ins.context.externalMediaDirs[0]

    private fun wait(s: BySelector, seconds: Int = 25): UiObject2 = dev.wait(Until.findObject(s), seconds * 1000L) ?: run { shot("failed"); throw AssertionError("not there: $s") }
    private fun tap(s: BySelector) {
        repeat(4) { try { wait(s).click(); return } catch (_: StaleObjectException) { Thread.sleep(200) } }
        throw AssertionError("never still: $s")
    }
    private fun tap(id: String) = tap(By.res(id))
    private fun tapText(text: String) = tap(By.text(text))
    /** (a View inside Compose has no tag a test sees) */
    private fun tapPicture() { dev.click(dev.displayWidth / 2, dev.displayHeight / 2) }
    private fun says(id: String, text: String) { wait(By.res(id).text(text)) }
    private fun shot(name: String) { Thread.sleep(400); dev.takeScreenshot(File(shots, "$name.png")) }

    @Before fun begin() {
        val i = Intent().setClassName(APP, "$APP.MainActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
            .putExtra("server", env.getString("server")).putExtra("folder", env.getString("folder"))
        ins.context.startActivity(i)
    }

    /** The picture, a click, a file from there, one sent; then the same grant again is told apart, and another one helps. */
    @Test fun work() {
        tap("Work")
        says("status", "Live")
        tapPicture()
        Thread.sleep(1000)
        shot("work")
        tap("files")
        tap("entry-hello.txt")
        tapText("Download")
        tap("transfers")
        wait(By.text(Pattern.compile("Done · .*")))
        shot("transfers")
        tap("transfers-done")
        tap("close-tool")
        tap("note")
        tap("files")
        wait(By.res("entry-note.txt"))
        shot("files")
        tap("close-tool")
        tap("close")

        tap("used")
        says("why", "The grant was used before.")
        shot("used")
        tap("another")
        says("status", "Live")
        tap("close")
    }
    /** Only watched: the picture, no click goes there, no files. */
    @Test fun watch() {
        tap("Watch")
        says("status", "Live, only watched")
        tapPicture()
        Thread.sleep(1000)
        assertFalse(dev.hasObject(By.res("files")))
        assertFalse(dev.hasObject(By.res("keyboard")))
        shot("watch")
        tap("close")
    }
    /** The files without a picture. */
    @Test fun files() {
        tap("Files only")
        wait(By.res("entry-hello.txt"))
        shot("files-only")
        tap("close-tool")
        says("status", "Connected")
        tap("close")
    }
}
