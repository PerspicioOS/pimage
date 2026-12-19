import QtQuick

Rectangle {
    id: btn

    property string glyph
    signal clicked()

    implicitWidth: 34
    implicitHeight: 34
    radius: Theme.itemRadius
    opacity: enabled ? 1.0 : 0.35
    color: tap.pressed ? Theme.selected
                       : (hover.hovered ? Theme.hover : "transparent")

    Text {
        anchors.centerIn: parent
        text: btn.glyph
        color: Theme.text
        font.pixelSize: 20
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: btn.clicked() }
}
