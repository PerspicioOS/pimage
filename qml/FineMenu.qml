import QtQuick
import QtQuick.Controls

Menu {
    padding: 6
    delegate: FineMenuItem {}
    background: Rectangle {
        implicitWidth: 230
        radius: 14
        color: Theme.menuBg
        border.color: Theme.border
    }
}
