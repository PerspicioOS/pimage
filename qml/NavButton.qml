import QtQuick
import Perspicio.UI

// Botão redondo e discreto nas laterais da imagem (anterior / próxima). Específico do PImage.
Rectangle {
    id: btn

    property string glyph
    property bool shown: true
    property string accessibleName: glyph
    signal clicked()

    width: 44
    height: 44
    radius: 22
    color: Theme.menuBg
    border.color: Theme.border
    visible: opacity > 0
    opacity: shown ? (hover.hovered ? 1.0 : Theme.opacityControlIdle) : 0
    Behavior on opacity { NumberAnimation { duration: Theme.durationNav } }
    scale: tap.pressed ? 0.94 : 1.0
    Behavior on scale { NumberAnimation { duration: Theme.durationPress } }

    readonly property bool hovered: hover.hovered

    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.onPressAction: clicked()

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -2
        text: btn.glyph
        color: Theme.text
        font.pixelSize: 26
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: btn.clicked() }
}
