import QtQuick
import QtQuick.Controls

MenuSeparator {
    padding: 4
    visible: true
    height: visible ? implicitHeight : 0
    contentItem: Rectangle {
        implicitWidth: 200
        implicitHeight: 1
        color: Theme.border
    }
}
