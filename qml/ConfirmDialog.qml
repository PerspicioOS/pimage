import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Pergunta de confirmação para ações que não podem ser desfeitas.
Popup {
    id: dlg

    property string title
    property string message
    property string confirmText: qsTr("Confirmar")
    property string mode          // definido por quem chama ("delete" ou "empty")
    property var paths: []
    property bool danger: true    // Iris: falso para confirmações que não apagam nada
    signal confirmed()

    function openWith(titleText, messageText, confirmLabel) {
        title = titleText
        message = messageText
        confirmText = confirmLabel
        open()
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 400
    modal: true
    focus: true
    padding: 22
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.30); radius: Theme.radius }

    background: Rectangle {
        radius: 20
        color: Theme.menuBg
        border.color: Theme.border
    }

    contentItem: ColumnLayout {
        spacing: 12

        Text {
            text: dlg.title
            color: Theme.text
            font.pixelSize: 17
            font.weight: Font.DemiBold
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        Text {
            text: dlg.message
            color: Theme.subtext
            font.pixelSize: 14
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: 6
            spacing: 8
            PillButton { text: qsTr("Cancelar"); onClicked: dlg.close() }
            PillButton {
                text: dlg.confirmText
                primary: true
                danger: dlg.danger
                onClicked: { dlg.close(); dlg.confirmed() }
            }
        }
    }
}
