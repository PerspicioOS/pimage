import QtQuick
import QtQuick.Layouts

// Tela inicial (nenhuma imagem aberta) e mensagem de erro (imagem que não abriu).
Item {
    id: root

    property bool error: false
    property bool onDark: false          // tela cheia: fundo sempre escuro, texto sempre claro
    property string title: error ? qsTr("Não foi possível abrir esta imagem") : qsTr("Nenhuma imagem aberta")
    property string message: qsTr("Abra uma imagem ou arraste uma para cá.")
    signal openRequested()

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 420)
        spacing: 10

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 8
            source: "qrc:/iris/icons/iris.svg"
            sourceSize: Qt.size(88, 88)
            opacity: root.error ? 0.45 : 0.9
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            color: root.onDark ? "#F2F3F5" : Theme.text
            font.pixelSize: 17
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.message
            color: root.onDark ? "#A3A7B0" : Theme.subtext
            font.pixelSize: 14
            wrapMode: Text.Wrap
        }
        PillButton {
            visible: !root.error
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            text: qsTr("Abrir imagem…")
            primary: true
            onClicked: root.openRequested()
        }
    }
}
