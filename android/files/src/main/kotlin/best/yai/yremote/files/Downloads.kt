package best.yai.yremote.files

import androidx.core.content.FileProvider

/** What was downloaded, lent to the app it is opened with (a class of its own: an app may have a FileProvider already). */
class Downloads : FileProvider(R.xml.yremote_file_paths)
