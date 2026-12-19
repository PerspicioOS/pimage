import QtQuick
import QtQuick.Controls

MenuItem {
    id: control

    implicitWidth: 218
    implicitHeight: visible ? 36 : 0
    height: visible ? implicitHeight : 0
    clip: true

    contentItem: Text {
        text: control.text
        color: Theme.text
        opacity: control.enabled ? 1.0 : 0.4
        font.pixelSize: 14
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        leftPadding: 10
        rightPadding: control.subMenu ? 22 : 0
    }

    // seta dos submenus
    arrow: Text {
        visible: control.subMenu !== null
        x: control.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        text: "\u203A"
        color: Theme.text
        font.pixelSize: 18
    }

    background: Rectangle {
        radius: 9
        color: control.highlighted && control.enabled ? Theme.hover : "transparent"
    }
}
