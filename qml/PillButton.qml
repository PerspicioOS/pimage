import QtQuick

Rectangle {
    id: btn

    property string text
    property bool primary: false
    property bool danger: false
    signal clicked()

    implicitWidth: label.implicitWidth + 36
    implicitHeight: 36
    radius: height / 2
    readonly property color baseColor: danger ? Theme.danger : Theme.accent
    color: primary ? (tap.pressed ? Qt.darker(baseColor, 1.2) : baseColor)
                   : (hover.hovered ? Theme.hover : Theme.fieldBg)

    Text {
        id: label
        anchors.centerIn: parent
        text: btn.text
        color: btn.primary ? (btn.danger ? "white" : Theme.pal.highlightedText) : Theme.text
        font.pixelSize: 14
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: btn.clicked() }
}
