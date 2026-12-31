// The smallest app with the kit: it asks its program for a one-time grant (Grants.kt), goes in with it, shows the picture and
// the files, says which no it was, and gets another grant when one is wanted.
package org.example.kitviewer

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.SystemClock
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import best.yai.yremote.engine.Engine
import best.yai.yremote.engine.Yr
import best.yai.yremote.files.FilesPage
import best.yai.yremote.files.RemoteFiles
import best.yai.yremote.screen.RemoteRefusal
import best.yai.yremote.screen.RemoteScreen
import best.yai.yremote.screen.RemoteSession
import best.yai.yremote.screen.RemoteState
import kotlinx.coroutines.launch
import java.io.File

/** What each way asks for: only what it needs. */
enum class Kind(val title: String, val perms: Int, val need: Int) {
    WATCH("Watch", Yr.PERM_VIEW, Yr.PERM_VIEW),
    WORK("Work", Yr.PERM_VIEW or Yr.PERM_CONTROL or Yr.PERM_CLIP or Yr.PERM_AUDIO or Yr.PERM_FILE or Yr.PERM_FS, Yr.PERM_FS),
    FILES("Files only", Yr.PERM_VIEW or Yr.PERM_FILE or Yr.PERM_FS, Yr.PERM_FS),
}

/** One computer gone to: how, and what of the kit's is alive for it. */
class Visit private constructor(val kind: Kind, private val grants: Grants, val session: RemoteSession, val files: RemoteFiles) {
    var error by mutableStateOf("")
    /** The connection was lost, or the grant was no good: another one. */
    suspend fun another() { error = try { session.regrant(grants.get(kind.perms)); "" } catch (e: Exception) { e.message ?: "no grant" } }
    fun close() { session.close(); files.close() }

    companion object {
        suspend fun to(c: Context, k: Kind, g: Grants, used: Boolean, folder: String?): Visit {
            val grant = g.get(k.perms, used)
            val s = RemoteSession(c, grant, Build.MODEL, File(c.noBackupFilesDir, "remote"), k.need, toolsOnly = k == Kind.FILES)
            val downloads = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "Kit Viewer")
            return Visit(k, g, s, RemoteFiles(c, s, words, downloads, c.getSharedPreferences("viewer", 0), folder))
        }
    }
}

class MainActivity : ComponentActivity() {
    private var visit by mutableStateOf<Visit?>(null)
    private var left = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        Engine.start("kitviewer")
        RemoteFiles.uploads(this).deleteRecursively()
        setContent {
            MaterialTheme {
                Surface(Modifier.fillMaxSize().ids()) { visit?.let { v -> VisitPage(v) { v.close(); visit = null } } ?: FirstPage() }
            }
        }
    }
    override fun onStop() { super.onStop(); left = SystemClock.elapsedRealtime(); visit?.session?.away() }
    override fun onStart() { super.onStart(); if (left > 0) visit?.session?.back((SystemClock.elapsedRealtime() - left) / 1000.0); left = 0 }
    override fun onDestroy() { super.onDestroy(); if (isFinishing) { visit?.close(); visit = null } }

    @Composable
    private fun FirstPage() {
        val prefs = getSharedPreferences("viewer", 0)
        var server by remember { mutableStateOf(intent.getStringExtra("server") ?: prefs.getString("server", "")!!) }      // (or started with --es server URL)
        var error by remember { mutableStateOf("") }
        var busy by remember { mutableStateOf(false) }
        val scope = rememberCoroutineScope()
        fun go(k: Kind, used: Boolean = false) {
            prefs.edit().putString("server", server).apply()
            busy = true
            scope.launch {
                try { visit = Visit.to(this@MainActivity, k, Grants(server), used, intent.getStringExtra("folder")); error = "" } catch (e: Exception) { error = e.message ?: "$e" }
                busy = false
            }
        }
        Column(Modifier.safeDrawingPadding().padding(20.dp), Arrangement.spacedBy(10.dp)) {
            Text("The address grant-server.py printed", style = MaterialTheme.typography.titleMedium)
            OutlinedTextField(server, { server = it }, Modifier.fillMaxWidth().testTag("server"), singleLine = true)
            for (k in Kind.entries) Button({ go(k) }, Modifier.testTag(k.title), enabled = !busy) { Text(k.title) }
            TextButton({ go(Kind.WORK, used = true) }, Modifier.testTag("used"), enabled = !busy) { Text("A grant used before") }
            if (error.isNotEmpty()) Text(error, Modifier.testTag("error"), MaterialTheme.colorScheme.error)
        }
    }
}

@OptIn(ExperimentalComposeUiApi::class)
private fun Modifier.ids() = semantics { testTagsAsResourceId = true }

@Composable
private fun VisitPage(v: Visit, close: () -> Unit) {
    val s = v.session
    var inFiles by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val cache = LocalContext.current.cacheDir
    BackHandler(!inFiles) { close() }
    LaunchedEffect(s.state) { if (s.state == RemoteState.LIVE && v.kind == Kind.FILES) inFiles = true }
    LaunchedEffect(s.wantsGrant) { if (s.wantsGrant) v.another() }
    LaunchedEffect(inFiles) { s.cover(inFiles) }                 // (the picture stops while the files are in front)
    if (inFiles) { FilesPage(v.files, s, s.hostName) { inFiles = false }; return }
    Column(Modifier.fillMaxSize().background(Color.Black)) {
        Row(Modifier.fillMaxWidth().statusBarsPadding(), verticalAlignment = Alignment.CenterVertically) {
            TextButton(close, Modifier.testTag("close")) { Text("Close") }
            Text(status(v), Modifier.weight(1f).testTag("status"), Color.White, maxLines = 1, overflow = TextOverflow.Ellipsis, style = MaterialTheme.typography.bodySmall)
            if (s.files) {
                TextButton({ sendNote(v, cache) }, Modifier.testTag("note")) { Text("Note") }
                TextButton({ inFiles = true }, Modifier.testTag("files")) { Text("Files") }
            }
            if (s.acts) TextButton({ s.keyboard = !s.keyboard }, Modifier.testTag("keyboard")) { Text("Keys") }
        }
        Box(Modifier.weight(1f).fillMaxWidth(), Alignment.Center) {
            if (s.picture) RemoteScreen(s, boardWords, Modifier.fillMaxSize())
            if (s.state == RemoteState.REFUSED) Surface(shape = MaterialTheme.shapes.large) {
                Column(Modifier.padding(24.dp), Arrangement.spacedBy(16.dp), Alignment.CenterHorizontally) {
                    Text(why(s), Modifier.testTag("why"), textAlign = TextAlign.Center)
                    if (s.refused.another) Button({ scope.launch { v.another() } }, Modifier.testTag("another")) { Text("Another grant") }
                }
            } else if (s.state != RemoteState.LIVE || s.picture && !s.seen) CircularProgressIndicator()
        }
    }
}

private fun status(v: Visit): String = v.error.ifEmpty {
    val s = v.session
    when (s.state) {
        RemoteState.CONNECTING, RemoteState.ASKING -> "Connecting"
        RemoteState.LIVE -> if (!s.picture) "Connected" else if (!s.seen) "Waiting for the picture" else if (s.canControl) "Live" else "Live, only watched"
        RemoteState.REFUSED -> "Refused"
        RemoteState.CLOSED -> "Closed"
    }
}

private fun why(s: RemoteSession): String = when (s.refused) {
    RemoteRefusal.NONE, RemoteRefusal.OTHER -> "The computer said no: ${s.why}"
    RemoteRefusal.GRANT -> "The computer does not know this grant."
    RemoteRefusal.EXPIRED -> "The grant came too late."
    RemoteRefusal.USED -> "The grant was used before."
    RemoteRefusal.KEY -> "The grant is for another device."
    RemoteRefusal.PERMS -> "The grant does not let what this needs."
    RemoteRefusal.SCREEN -> "The computer's system does not let its screen be recorded."
    RemoteRefusal.FULL -> "Too many are connected to that computer."
}

/** A file of this app's own, into the folder that is open there, else its Downloads. */
private fun sendNote(v: Visit, cache: File) {
    val f = File(cache, "note.txt")
    f.writeText("written on the phone\n")
    v.files.send(listOf(f), v.files.path.lastOrNull() ?: "")
}
