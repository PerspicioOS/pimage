pragma Singleton
import QtQuick

// Cores e medidas do Fine. Claro/escuro seguem automaticamente o tema do sistema (KDE).
QtObject {
    id: root

    property SystemPalette pal: SystemPalette { colorGroup: SystemPalette.Active }

    // Ligado pelo Main.qml quando o KWin está desfocando o fundo da janela
    property bool blur: false

    readonly property bool dark: pal.window.hslLightness < 0.5
    readonly property color accent: pal.highlight

    // Medidas
    readonly property int radius: 18
    readonly property int itemRadius: 10

    // Fundo translúcido (efeito "vidro")
    readonly property color windowBg: dark ? Qt.rgba(0.09, 0.10, 0.12, blur ? 0.74 : 0.95)
                                           : Qt.rgba(0.97, 0.97, 0.98, blur ? 0.74 : 0.95)
    readonly property color sidebarBg: dark ? Qt.rgba(1, 1, 1, 0.05)
                                            : Qt.rgba(0, 0, 0, 0.035)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.08)
                                        : Qt.rgba(0, 0, 0, 0.06)
    readonly property color selected: Qt.rgba(accent.r, accent.g, accent.b, dark ? 0.38 : 0.22)
    readonly property color border: dark ? Qt.rgba(1, 1, 1, 0.12)
                                         : Qt.rgba(0, 0, 0, 0.10)
    readonly property color fieldBg: dark ? Qt.rgba(1, 1, 1, 0.07)
                                          : Qt.rgba(0, 0, 0, 0.05)

    // Menus e janelinhas
    readonly property color menuBg: dark ? Qt.rgba(0.13, 0.14, 0.17, 0.98)
                                         : Qt.rgba(0.99, 0.99, 1.00, 0.98)

    // Pastas (azul arredondado)
    readonly property color folderBack: dark ? "#2A78C4" : "#3189DB"
    readonly property color folderTop: "#7AD0FF"
    readonly property color folderBottom: "#3DA6F7"
    readonly property color danger: "#E5484D"

    // Texto
    readonly property color text: dark ? "#F2F3F5" : "#1C1D21"
    readonly property color subtext: dark ? "#A3A7B0" : "#6B6F78"
}
