import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Perspicio.UI

// Painel flutuante com as informações da imagem (tecla I). Aparece por cima da imagem, sem
// tomar espaço fixo da janela. (Específico do PImage; a superfície é o GlassPanel do Perspicio UI.)
GlassPanel {
    id: panel

    property bool shown: false
    property var details: []
    signal closeRequested()
    signal openFolderRequested()

    width: 300
    height: Math.min(implicitHeight, parent ? parent.height - 24 : implicitHeight)
    implicitHeight: body.implicitHeight + 28

    visible: opacity > 0
    opacity: shown ? 1 : 0
    transform: Translate { x: panel.shown ? 0 : 16; Behavior on x { NumberAnimation { duration: Theme.durationPanel; easing.type: Easing.OutCubic } } }
    Behavior on opacity { NumberAnimation { duration: Theme.durationPanel } }

    // Não deixa clique ou roda do mouse "vazar" para a imagem embaixo
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 14
        anchors.leftMargin: 18
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: qsTr("Informações")
                color: Theme.text
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
            }
            ToolbarButton { glyph: "×"; accessibleName: qsTr("Fechar informações")
                            implicitWidth: 30; implicitHeight: 30; onClicked: panel.closeRequested() }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: rows.implicitHeight
            contentHeight: rows.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: rows
                width: parent.width
                spacing: 10

                Repeater {
                    model: panel.details
                    delegate: Column {
                        required property var modelData
                        width: rows.width
                        spacing: 2
                        Text {
                            text: modelData.label
                            color: Theme.subtext
                            font.pixelSize: Theme.fontCaption
                        }
                        TextEdit {
                            width: parent.width - 6
                            text: modelData.value
                            color: Theme.text
                            font.pixelSize: Theme.fontBody
                            wrapMode: Text.WrapAnywhere
                            readOnly: true
                            selectByMouse: true
                            selectionColor: Theme.selected
                            selectedTextColor: Theme.text
                        }
                    }
                }
            }
        }

        PillButton {
            Layout.topMargin: 4
            text: qsTr("Abrir pasta")
            onClicked: panel.openFolderRequested()
        }
    }
}
