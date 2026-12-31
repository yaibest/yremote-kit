// In by a one-time grant (libyremote docs/grants.md; docs/interface.md here): the app's own program at that computer had the
// grant made and handed the "give" message over; what is in it is the engine's to read.
package best.yai.yremote.screen

import android.content.Context
import best.yai.yremote.engine.Engine
import java.io.File

/** give: the message, its bytes as they came. platform: the platform's config, to go there by number (null: straight only).
 *  host: the address the app reaches that computer at, to go there straight (null: by number only). By number when it can. */
class RemoteGrant(val give: ByteArray, val platform: ByteArray? = null, val host: String? = null)

/** Which no it is (libyremote viewer.h YR_NO_*, in its order), when the state is REFUSED. */
enum class RemoteRefusal {
    NONE,
    OTHER,          // why has the computer's word
    GRANT,          // the computer does not know the grant
    EXPIRED,        // it came too late
    USED,           // it was used before
    KEY,            // it was made for another device
    PERMS,          // it lets less than need
    SCREEN,         // the computer's system does not let its screen be recorded; the files work without
    FULL;           // too many are connected there
    /** Another grant helps. */
    val another get() = this == GRANT || this == EXPIRED || this == USED || this == KEY || this == PERMS
}

/** name: this device's, seen at the computer. dir: a folder of the app's for the engine (its identity on a platform; kept, not
 *  backed up). need: Yr.PERM_*, of no use without these: less is refused (PERMS). toolsOnly: no picture, only the files
 *  (showPicture brings it). stay: when another grant is needed later (the connection was lost, the picture asked for), the
 *  session waits (wantsGrant) for regrant instead of ending. Throws IllegalStateException when the give is a no or no way
 *  leads there. Engine.start first. */
fun RemoteSession(context: Context, grant: RemoteGrant, name: String, dir: File, need: Int = 0, sound: Boolean = true, toolsOnly: Boolean = false, stay: Boolean = true): RemoteSession {
    dir.mkdirs()
    return RemoteSession(context, sound, toolsOnly) { key, touch, snd, tools, why ->
        Engine.open(key, grant.give, grant.platform, grant.host?.toByteArray(), dir.path.toByteArray(), name.toByteArray(), need, touch, snd, tools, stay, why)
    }
}
