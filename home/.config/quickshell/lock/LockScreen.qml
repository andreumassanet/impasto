// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   S C R E E N                                                  │
// │   session lock · one surface per screen                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Wayland

import "../components"
import "../services"

// The compositor's lock, through ext-session-lock. The compositor hides
// everything else once locked and keeps it hidden if this process dies, so a
// crash leaves the session locked rather than open. A reload is not a crash:
// it takes the lock down with the rest, so none happens while locked. The
// protocol requires a surface on every output before the session counts as
// locked.
WlSessionLock {
    id: root

    locked: LockService.locked

    // Published so anything waiting for the screen to be covered has a real
    // signal to wait on. A handler and not a `Binding` child: the lock's
    // default property is its surface, and a child declared beside it binds
    // nothing.
    //
    // The compositor can refuse the lock or end it (another locker is up), and
    // `locked` falls by itself: the service follows, or it would take the
    // screen for locked and never lock again. Later, since `secure` falls first.
    onSecureStateChanged: {
        LockService.secure = root.secure
        console.info(root.secure ? "The screen is locked." : "The screen is unlocked.")
        Qt.callLater(() => {
            if (!root.locked && LockService.locked)
                LockService.lost()
        })
    }

    WlSessionLockSurface {
        id: surface
        CornerGuard {}

        LockSurface {
            anchors.fill: parent
            output: surface.screen?.name ?? ""

            // The surface exists before it can hold the keyboard, so the field
            // claims it once the surface is up rather than on its own
            // completion.
            Component.onCompleted: claim()

            onSubmitted: password => LockService.submit(password)
        }
    }
}
