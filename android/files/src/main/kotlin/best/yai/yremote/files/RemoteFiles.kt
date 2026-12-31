// The other computer's files and what is being moved (libyremote viewer.h yr_viewer_fs, _put, _get, session/tasks.h) for
// Compose, of a session of the screen module's. The rules (what goes where, what is asked, going on after a broken connection) are the engine's.
package best.yai.yremote.files

import android.content.Context
import android.content.SharedPreferences
import android.icu.text.Collator
import android.icu.text.RuleBasedCollator
import android.media.MediaScannerConnection
import android.net.Uri
import android.provider.OpenableColumns
import android.text.format.Formatter
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import best.yai.yremote.engine.Engine
import best.yai.yremote.engine.Yr
import best.yai.yremote.screen.RemoteSession
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.util.UUID

data class RemoteEntry(val name: String, val folder: Boolean, val link: Boolean, val hidden: Boolean, val usable: Boolean, val size: Long, val date: Long)
data class RemotePlace(val path: String, val name: String, val kind: Int, val size: Long, val room: Long)
data class RemoteFolder(val entries: List<RemoteEntry> = emptyList(), val status: Int = 0, val loading: Boolean = true, val left: Int = 0)

data class Moving(val id: Int, val out: Boolean, val state: Int, val held: Int, val why: Int, val name: String, val dir: String, val sources: Int,
                  val bytes: Long, val all: Long, val failed: Int, val conflicts: Int, val rate: Long) {
    val going get() = state < Yr.TK_DONE
    /** What was downloaded, when it is one file and there. */
    val file: File? get() = if (out || state != Yr.TK_DONE || dir.isEmpty()) null else File(dir, name).takeIf { it.isFile }
}

/** One for each session, made with it: the session's sink and onTasks are its own from then on (the terminals' share is given on
 *  to onTerminal). words: the app's (FilesWord). downloads: where files from the computer are put, in the system's Download
 *  folder (the pages open and share what is there; another folder needs a provider of the app's own, file_paths.xml). prefs:
 *  where the pages keep "hidden-files". folder: one of the computer's to begin in, its whole path. */
class RemoteFiles(context: Context, private val session: RemoteSession, private val words: FilesWords, internal val downloads: File, private val prefs: SharedPreferences, folder: String? = null) {
    internal val app: Context = context.applicationContext
    internal var hidden by mutableStateOf(prefs.getBoolean("hidden-files", false)); private set
    var places by mutableStateOf(listOf<RemotePlace>()); private set
    var placesStatus by mutableIntStateOf(0); private set
    val folders = mutableStateMapOf<String, RemoteFolder>()
    var moving by mutableStateOf(listOf<Moving>()); private set
    val path = mutableStateListOf<String>()               // the folders gone into, whole paths
    var said by mutableStateOf("")
    var copying by mutableIntStateOf(0); private set      // picked files on their way into this app, to be sent then

    private sealed interface Ask {
        data object Places : Ask
        data class Folder(val dir: String) : Ask
        data class Act(val dir: String, val name: String) : Ask
        data class Trash(val dir: String, val round: Round) : Ask
    }
    private class Round(var left: Int) { var failed = 0; var why = 0 }

    private val asks = HashMap<Int, Ask>()
    private val fresh = HashSet<Int>()                    // a listing whose first part has not come
    private val lent = HashMap<Int, File>()               // the copies made for a task, gone once it ends
    private val into = HashMap<Int, String>()             // uploads: the folder looked at again at the end
    private val listed = HashSet<Int>()                   // tasks the engine told of: one just given to it is not among its yet
    private val got = HashSet<Int>()                      // downloads the system's own list of files knows of
    private val scope = MainScope()

    init {
        session.sink = object : Engine.Sink {
            override fun files(json: ByteArray) = answer(json)
            override fun terminal(kind: Int, term: Int, why: Int, status: Int, lost: Boolean, locked: Boolean, data: ByteArray?) {
                onTerminal?.invoke(kind, term, why, status, lost, locked, data)
            }
        }
        session.onTasks = { look() }
        folder?.let { path += it }
    }
    /** (the terminals' share of what comes) */
    var onTerminal: ((Int, Int, Int, Int, Boolean, Boolean, ByteArray?) -> Unit)? = null

    /** After the session's. */
    fun close() {
        scope.cancel()
        for (f in lent.values) f.deleteRecursively()
    }

    internal fun w(x: FilesWord, vararg a: String) = words.word(x, a)
    internal fun bytes(n: Long): String = Formatter.formatFileSize(app, n)
    internal fun showHidden(on: Boolean) { hidden = on; prefs.edit().putBoolean("hidden-files", on).apply() }

    // MARK: looking around

    private fun fs(op: Int, path: String, arg: String? = null) = if (session.h == 0L) 0 else Engine.fs(session.h, op, path.toByteArray(), arg?.toByteArray())

    fun loadPlaces() {
        if (places.isNotEmpty() || session.h == 0L) return
        val r = fs(Yr.FS_PLACES, "")
        if (r != 0) asks[r] = Ask.Places else placesStatus = Yr.FS_BUSY
    }
    fun load(dir: String) {
        if (session.h == 0L) return
        val r = fs(Yr.FS_LIST, dir)
        val f = folders[dir] ?: RemoteFolder()
        folders[dir] = f.copy(loading = r != 0, status = if (r == 0) Yr.FS_BUSY else f.status)
        if (r != 0) { asks[r] = Ask.Folder(dir); fresh += r }
    }
    /** The connection is back: what is there now. */
    fun again() {
        asks.clear()
        fresh.clear()
        if (places.isEmpty()) loadPlaces()
        path.lastOrNull()?.let { load(it) }
        look()
    }

    private fun answer(json: ByteArray) {
        val r = o(json)
        val status = r.getInt("status")
        val req = r.getInt("req")
        val a = asks[req] ?: return
        if (status == Yr.FS_SLOW) return
        val more = r.getBoolean("more")
        if (!more) asks -= req
        val items = r.getJSONArray("items")
        when (a) {
            Ask.Places -> {
                places = List(items.length()) { i -> items.getJSONArray(i).let { RemotePlace(it.getString(0), it.getString(1), it.getInt(2), it.getLong(3), it.getLong(4)) } }
                placesStatus = status
            }
            is Ask.Folder -> {
                val f = folders[a.dir]?.takeIf { !fresh.remove(req) } ?: RemoteFolder()
                val l = f.entries + List(items.length()) { i ->
                    val e = items.getJSONArray(i)
                    val kind = e.getInt(1)
                    val flags = e.getInt(2)
                    RemoteEntry(e.getString(0), kind == Yr.FE_DIR || kind == Yr.FE_LINK && flags and Yr.FE_TODIR != 0, kind == Yr.FE_LINK,
                        flags and Yr.FE_HIDDEN != 0, flags and Yr.FE_BAD == 0, e.getLong(3), e.getLong(4))
                }
                folders[a.dir] = if (more) f.copy(entries = l, status = status)
                    else RemoteFolder(l.sortedWith(compareByDescending<RemoteEntry> { it.folder }.thenBy(order) { it.name }), status, false, f.left + r.getInt("left"))
            }
            is Ask.Act -> {
                if (status != 0) said = "${a.name}: ${why(status)}"
                load(a.dir)
            }
            is Ask.Trash -> trashed(a.round, a.dir, status)
        }
    }
    private fun trashed(t: Round, dir: String, status: Int) {
        t.left--
        if (status != 0) { t.failed++; t.why = status }
        if (t.left > 0) return
        if (t.failed > 0) said = w(FilesWord.TRASH_FAILED, t.failed.toString(), why(t.why))
        load(dir)
    }

    // MARK: working on them

    private fun act(op: Int, path: String, arg: String?, dir: String, name: String) {
        val r = fs(op, path, arg)
        if (r != 0) asks[r] = Ask.Act(dir, name) else said = why(Yr.FS_BUSY)
    }
    fun newFolder(dir: String, name: String) = act(Yr.FS_MKDIR, join(dir, name), null, dir, name)
    fun rename(dir: String, name: String, new: String) = act(Yr.FS_RENAME, join(dir, name), new, dir, name)
    fun trash(dir: String, names: List<String>) {
        if (names.isEmpty()) return
        val t = Round(names.size)
        scope.launch {                          // (the engine takes a few dozen requests at once: the rest wait here)
            for (n in names) {
                while (asks.size >= 32) delay(30)
                val r = fs(Yr.FS_TRASH, join(dir, n))
                if (r != 0) asks[r] = Ask.Trash(dir, t) else trashed(t, dir, Yr.FS_BUSY)
            }
        }
    }

    // MARK: moving them

    private fun move(out: Boolean, paths: List<String>, dir: String) =
        if (session.h == 0L) 0 else Engine.move(session.h, out, Array(paths.size) { paths[it].toByteArray() }, dir.toByteArray())

    fun download(dir: String, names: List<String>) {
        if (names.isEmpty()) return
        downloads.mkdirs()
        if (move(false, names.map { join(dir, it) }, downloads.path) == 0) said = w(FilesWord.FILES_FULL)
        look()
    }

    /** Files of this app's own, where they are. false: no more at once. */
    fun send(files: List<File>, dir: String): Boolean {
        val id = move(true, files.map { it.path }, dir)
        if (id != 0) into[id] = dir else said = w(FilesWord.FILES_FULL)
        look()
        return id != 0
    }
    /** Picked in the system's own pages, where they have no path: copied here first, sent, and the copies gone after. */
    fun upload(uris: List<Uri>, dir: String) {
        if (uris.isEmpty()) return
        scope.launch {
            copying++
            val d = File(uploads(app), UUID.randomUUID().toString())
            val r = runCatching { withContext(Dispatchers.IO) { uris.mapIndexed { i, u -> copy(u, File(d, "$i")) { ensureActive() } } } }
            copying--
            val id = r.getOrNull()?.let { l -> move(true, l.map { it.path }, dir) } ?: 0
            if (id != 0) { lent[id] = d; into[id] = dir } else {
                launch(Dispatchers.IO) { d.deleteRecursively() }
                said = r.exceptionOrNull()?.let { if (app.cacheDir.usableSpace < 1 shl 20) w(FilesWord.FS_FULL) else it.message ?: w(FilesWord.FS_IO) } ?: w(FilesWord.FILES_FULL)
            }
            look()
        }
    }
    private fun copy(u: Uri, d: File, going: () -> Unit): File {
        val name = app.contentResolver.query(u, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null }
        val f = File(d, (name ?: u.lastPathSegment ?: "file").replace('/', '_').take(200))
        d.mkdirs()
        (app.contentResolver.openInputStream(u) ?: throw IOException(w(FilesWord.FS_NOENT))).use { i ->
            f.outputStream().use { o ->
                val b = ByteArray(1 shl 18)
                while (true) { val n = i.read(b); if (n < 0) break; o.write(b, 0, n); going() }
            }
        }
        return f
    }

    fun look() {
        if (session.h == 0L) return
        val l = o(Engine.tasks(session.h)).getJSONArray("list")
        moving = List(l.length()) { i -> l.getJSONObject(i) }.map {
            Moving(it.getInt("id"), it.getBoolean("out"), it.getInt("state"), it.getInt("held"), it.getInt("why"), it.getString("name"), it.getString("dir"),
                it.getInt("sources"), it.getLong("bytes"), it.getLong("all"), it.getInt("failed"), it.getInt("conflicts"), it.getLong("rate"))
        }
        val going = moving.filter { it.going }.map { it.id }.toSet()
        listed += moving.map { it.id }
        for (id in lent.keys.filter { it in listed && it !in going }) lent.remove(id)?.let { d -> scope.launch(Dispatchers.IO) { d.deleteRecursively() } }
        for (id in into.keys.filter { it in listed && it !in going }) into.remove(id)?.let { if (it == path.lastOrNull()) load(it) }
        for (m in moving) if (!m.out && m.state == Yr.TK_DONE && got.add(m.id)) MediaScannerConnection.scanFile(app, arrayOf(File(m.dir, m.name).path), null, null)
    }
    /** Something is being moved: closing the session now would end it. */
    val busy get() = moving.any { it.going } || copying > 0
    private fun task(what: Int, m: Moving?, arg: Int = 0) { if (session.h != 0L) Engine.taskDo(session.h, what, m?.id ?: 0, arg); look() }
    fun pause(m: Moving, on: Boolean) = task(if (on) 0 else 1, m)
    fun stop(m: Moving) = task(2, m)
    fun answer(m: Moving, how: Int) = task(3, m, how)
    fun forgetEnded() = task(4, null)

    companion object {
        /** The copies of what was picked: an app removes the folder when it starts (a run before may have ended in the middle). */
        fun uploads(context: Context) = File(context.cacheDir, "uploads")
        private fun o(b: ByteArray?) = JSONObject(if (b == null) "{}" else String(b))
        private val order: Comparator<String> = Collator.getInstance().let { c -> (c as? RuleBasedCollator)?.numericCollation = true; Comparator { a, b -> c.compare(a, b) } }
        fun join(dir: String, name: String) = String(Engine.join(dir.toByteArray(), name.toByteArray()))
        fun base(path: String) = String(Engine.base(path.toByteArray()))
    }
}

internal fun RemoteFiles.why(s: Int): String = w(when (s) {
    Yr.FS_NOENT -> FilesWord.FS_NOENT
    Yr.FS_DENIED -> FilesWord.FS_DENIED
    Yr.FS_EXISTS -> FilesWord.FS_EXISTS
    Yr.FS_LINK -> FilesWord.FS_LINK
    Yr.FS_KIND -> FilesWord.FS_KIND
    Yr.FS_NAME -> FilesWord.FS_NAME
    Yr.FS_FULL -> FilesWord.FS_FULL
    Yr.FS_NOTRASH -> FilesWord.FS_NOTRASH
    Yr.FS_BUSY -> FilesWord.FS_BUSY
    Yr.FS_LOCKED -> FilesWord.FS_LOCKED
    Yr.FS_REFUSED -> FilesWord.FS_REFUSED
    Yr.FS_SLOW -> FilesWord.FS_SLOW
    Yr.FS_UNAVAILABLE -> FilesWord.FS_UNAVAILABLE
    Yr.FS_LOST -> FilesWord.FS_LOST
    else -> FilesWord.FS_IO
})
internal fun RemoteFiles.taskWhy(s: Int): String = w(when (s) {
    Yr.TW_REFUSED -> FilesWord.FS_REFUSED
    Yr.TW_DENIED -> FilesWord.FS_DENIED
    Yr.TW_LINK -> FilesWord.FS_LINK
    Yr.TW_FULL -> FilesWord.FS_FULL
    Yr.TW_BAD -> FilesWord.TW_BAD
    Yr.TW_NAME -> FilesWord.FS_NAME
    Yr.TW_KIND -> FilesWord.FS_KIND
    Yr.TW_GONE -> FilesWord.FS_NOENT
    Yr.TW_CHANGED -> FilesWord.TW_CHANGED
    Yr.TW_MANY -> FilesWord.TW_MANY
    else -> FilesWord.FS_IO
})
