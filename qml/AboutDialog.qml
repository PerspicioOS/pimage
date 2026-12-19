import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// "Sobre o Iris" (mesmo formato das janelinhas do Fine)
Popup {
    id: dlg

    property string version

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 340
    modal: true
    focus: true
    padding: 24
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.30); radius: Theme.radius }

    background: Rectangle {
        radius: 20
        color: Theme.menuBg
        border.color: Theme.border
    }

    contentItem: ColumnLayout {
        spacing: 6

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 8
            source: "qrc:/iris/icons/iris.svg"
            sourceSize: Qt.size(72, 72)
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Iris " + dlg.version
            color: Theme.text
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("Visualizador de imagens do Perspicio OS")
            color: Theme.subtext
            font.pixelSize: 14
            wrapMode: Text.Wrap
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("Software livre · GPL-3.0 ou posterior\nSem anúncios, sem rastreamento, funciona sem internet.")
            color: Theme.subtext
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        PillButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            text: qsTr("Fechar")
            onClicked: dlg.close()
        }
    }
}
