// The look of these pages: Material's, in the app's own theme (MaterialTheme around them).
package best.yai.yremote.files

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun Page(title: String, files: RemoteFiles, back: (() -> Unit)?, actions: @Composable RowScope.() -> Unit = {}, bottom: @Composable () -> Unit = {}, content: @Composable (PaddingValues) -> Unit) {
    Scaffold(topBar = {
        TopAppBar({ Text(title, maxLines = 1, overflow = TextOverflow.Ellipsis) }, navigationIcon = {
            if (back != null) IconButton(back, Modifier.testTag("back")) { Icon(Icons.AutoMirrored.Filled.ArrowBack, files.w(FilesWord.BACK)) }
        }, actions = actions)
    }, bottomBar = bottom, content = content)
}

/** The tags as the tests' ids; each window of its own (a dialog, a sheet) says it again. */
@OptIn(ExperimentalComposeUiApi::class)
internal fun Modifier.ids() = semantics { testTagsAsResourceId = true }

/** A question, or (no yes) a line to be read. */
@Composable
internal fun Ask(files: RemoteFiles, title: String, text: String? = null, yes: String? = null, leave: () -> Unit, extra: (@Composable () -> Unit)? = null, go: () -> Unit = {}) {
    AlertDialog(leave, modifier = Modifier.ids(), confirmButton = { TextButton({ leave(); go() }, Modifier.testTag("yes")) { Text(yes ?: files.w(FilesWord.OK)) } },
        dismissButton = if (yes != null) ({ TextButton(leave) { Text(files.w(FilesWord.CANCEL)) } }) else null,
        title = { Text(title, style = MaterialTheme.typography.titleMedium) },
        text = if (text != null || extra != null) ({ Column(verticalArrangement = Arrangement.spacedBy(12.dp)) { if (text != null) Text(text); extra?.invoke() } }) else null)
}

/** Nothing to show, and why. */
@Composable
internal fun Empty(icon: ImageVector, title: String, modifier: Modifier = Modifier, text: String? = null, more: @Composable ColumnScope.() -> Unit = {}) {
    Column(modifier.fillMaxWidth().padding(32.dp), Arrangement.spacedBy(10.dp), Alignment.CenterHorizontally) {
        Icon(icon, null, Modifier.size(44.dp), MaterialTheme.colorScheme.outline)
        Text(title, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
        if (text != null) Text(text, Modifier.widthIn(max = 360.dp), MaterialTheme.colorScheme.onSurfaceVariant, style = MaterialTheme.typography.bodyMedium, textAlign = TextAlign.Center)
        more()
    }
}

@Composable
internal fun Header(text: String) = Text(text, Modifier.padding(start = 16.dp, end = 16.dp, top = 18.dp, bottom = 6.dp), MaterialTheme.colorScheme.primary, style = MaterialTheme.typography.labelLarge)

@Composable
internal fun Note(text: String, modifier: Modifier = Modifier, bad: Boolean = false) =
    Text(text, modifier.padding(horizontal = 16.dp, vertical = 4.dp), if (bad) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurfaceVariant, style = MaterialTheme.typography.bodySmall)

@Composable
internal fun Item(text: String, icon: ImageVector? = null, tag: String = "", enabled: Boolean = true, bad: Boolean = false, on: Boolean = false, tap: () -> Unit) {
    val c = if (!enabled) MaterialTheme.colorScheme.outline else if (bad) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface
    DropdownMenuItem({ Text(text, color = c, maxLines = 1, overflow = TextOverflow.Ellipsis) }, tap, Modifier.testTag(tag), enabled = enabled,
        leadingIcon = { if (icon != null) Icon(icon, null, tint = if (on) MaterialTheme.colorScheme.primary else c) })
}

@Composable
internal fun Line(modifier: Modifier = Modifier, content: @Composable RowScope.() -> Unit) =
    Row(modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp), Arrangement.spacedBy(10.dp), Alignment.CenterVertically, content)
