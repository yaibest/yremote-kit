// How this app gets a grant: from grant-server.py. A real one asks its own program at that computer over the channel the two
// have already, and hands the "give" on as it came.
package org.example.kitviewer

import best.yai.yremote.screen.RemoteGrant
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class Grants(private val server: String) {
    suspend fun get(perms: Int, used: Boolean = false): RemoteGrant = withContext(Dispatchers.IO) {
        val u = URL(server + if (used) "?again=1" else "?perms=$perms")
        val c = u.openConnection() as HttpURLConnection
        c.connectTimeout = 5000
        c.readTimeout = 30000
        try {
            check(c.responseCode == 200) { "no grant: ${c.responseCode} ${c.responseMessage}" }
            val o = JSONObject(c.inputStream.use { it.readBytes() }.decodeToString())
            RemoteGrant(o.getJSONObject("give").toString().toByteArray(), o.optJSONObject("platform")?.toString()?.toByteArray(), u.host)
        } finally { c.disconnect() }
    }
}
