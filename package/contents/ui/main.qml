import QtQuick
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

WallpaperItem {
    id: wallpaper

    Xmb {
        anchors.fill: parent
        running: !windowCover.covered
        Component.onCompleted: time = (Date.now() / 1000) % 3600   // don't always start at the same frame
    }

    // Pause while a maximised or full-screen window covers this screen (like the original's default)
    Item {
        id: windowCover
        property int count: 0
        readonly property bool covered: count > 0
        TaskManager.VirtualDesktopInfo { id: vdi }
        TaskManager.ActivityInfo { id: ai }
        TaskManager.TasksModel {
            id: tasks
            groupMode: TaskManager.TasksModel.GroupDisabled
            filterByScreen: true
            screenGeometry: (wallpaper.parent && wallpaper.parent.screenGeometry) ? wallpaper.parent.screenGeometry : Qt.rect(0, 0, 0, 0)
            filterByVirtualDesktop: true
            virtualDesktop: vdi.currentDesktop
            filterByActivity: true
            activity: ai.currentActivity
            filterMinimized: true
        }
        Instantiator {
            model: tasks
            delegate: QtObject {
                required property var model
                property bool covers: model.IsWindow === true && (model.IsMaximized === true || model.IsFullScreen === true)
                onCoversChanged: windowCover.count += covers ? 1 : -1
                Component.onCompleted: if (covers) windowCover.count += 1
                Component.onDestruction: if (covers) windowCover.count -= 1
            }
        }
    }
}
