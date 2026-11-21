/* Aether OS installer: horizontal step bar (pill per step), inspired by the CachyOS branding's QML progress list.
   Colors come from branding.desc (style: Sidebar*), which mirror design/tokens.json. */
import io.calamares.ui 1.0
import io.calamares.core 1.0
import QtQuick 2.15

Rectangle {
    id: sideBar
    color: Branding.styleString(Branding.SidebarBackground)
    height: 52
    width: parent.width

    Rectangle {   // hairline under the bar
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: "#2D3252"
    }

    Row {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 8

        Image {
            id: logo
            y: (row.height - height) / 2
            width: 28
            height: 28
            fillMode: Image.PreserveAspectFit
            source: "file:/" + Branding.imagePath(Branding.ProductLogo)
            sourceSize.height: 56
            smooth: true
        }

        Repeater {
            id: steps
            model: ViewManager
            Rectangle {
                readonly property bool current: index == ViewManager.currentStepIndex
                readonly property bool done: index < ViewManager.currentStepIndex
                y: (row.height - height) / 2
                width: Math.max(80, (row.width - logo.width - row.spacing * (steps.count + 1)) / Math.max(1, steps.count))
                height: 34
                radius: 17
                color: current ? Branding.styleString(Branding.SidebarBackgroundCurrent) : "transparent"
                border.width: current ? 0 : 1
                border.color: done ? "#444964" : "#2D3252"

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 20
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: (done ? "\u2713  " : "") + display
                    color: current ? Branding.styleString(Branding.SidebarTextCurrent)
                                   : (done ? Branding.styleString(Branding.SidebarText) : "#A0A7C2")
                    font.pixelSize: 13
                    font.weight: current ? Font.DemiBold : Font.Normal
                }
            }
        }
    }
}
