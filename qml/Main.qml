import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Iris

ApplicationWindow {
    id: win

    readonly property bool maximized: visibility === Window.Maximized
    readonly property bool fullScreen: visibility === Window.FullScreen
    readonly property bool hasImage: folder.count > 0 && folder.currentPath !== ""
    // Alguma janelinha aberta: os atalhos de teclado do app ficam desligados
    readonly property bool modal: aboutDialog.opened || confirmDialog.opened || fileDialog.visible
                                  || moreMenu.visible
    property bool wasMaximized: false       // para voltar da tela cheia como estava

    visible: true
    width: 1040
    height: 700
    minimumWidth: 520
    minimumHeight: 380
    title: hasImage ? folder.currentName + " — Iris" : "Iris"
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint
    background: null

    ImageFolder {
        id: folder
        onFolderEmptied: win.showToast(qsTr("Não há mais imagens nesta pasta."))
    }
    ImageInfo { id: info; path: folder.currentPath }
    SystemIntegration { id: sys }

    // Desfoque do fundo (vidro fosco) feito pelo KWin; cantos acompanham o arredondamento da janela
    WindowBlur {
        id: windowBlur
        window: win
        radius: win.maximized || win.fullScreen ? 0 : Theme.radius
        onAvailableChanged: Theme.blur = available
    }

    Component.onCompleted: {
        if (startPath !== "" && !folder.open(startPath))
            showToast(qsTr("Não foi possível abrir «%1».").arg(startPath.split("/").pop()))
    }

    // ---------- Ações ----------
    function toggleMaximize() {
        if (maximized) showNormal(); else showMaximized()
    }
    function setFullScreen(on) {
        if (on === fullScreen) return
        if (on) {
            wasMaximized = maximized
            showFullScreen()
        } else {
            slideshow.running = false
            if (wasMaximized) showMaximized(); else showNormal()
        }
    }
    function toggleSlideshow() {
        if (!hasImage) return
        if (slideshow.running) {
            slideshow.running = false
        } else {
            setFullScreen(true)
            slideshow.restart()
        }
        poke()
    }
    function next()     { folder.next(slideshow.running); if (slideshow.running) slideshow.restart() }
    function previous() { folder.previous(slideshow.running); if (slideshow.running) slideshow.restart() }

    function openDialog() {
        fileDialog.currentFolder = folder.folderPath !== "" ? sys.fileUrl(folder.folderPath) : sys.picturesUrl
        fileDialog.open()
    }
    function openFolder() {
        if (!sys.openFolder(folder.folderPath))
            showToast(qsTr("Não foi possível abrir a pasta."))
    }
    function askDefault() {
        confirmDialog.danger = false
        confirmDialog.openWith(qsTr("Usar o Iris para abrir imagens?"),
            qsTr("JPEG, PNG, WebP, BMP, GIF, TIFF e SVG passarão a abrir no Iris. "
                 + "Você pode mudar isso depois nas Configurações do sistema."),
            qsTr("Usar o Iris"))
    }

    function showToast(message) {
        toastText.text = message
        toast.shown = true
        toastTimer.restart()
    }

    // Controles que somem sozinhos quando o mouse fica parado
    property bool idle: false
    function poke() { idle = false; idleTimer.restart() }
    Timer {
        id: idleTimer
        interval: 2200
        running: true
        onTriggered: {
            if (!prevButton.hovered && !nextButton.hovered && !bottomBarHover.hovered) win.idle = true
            else restart()
        }
    }

    Timer {
        id: slideshow
        interval: 4000
        repeat: true
        onTriggered: folder.next(true)
    }

    // ---------- Atalhos ----------
    Shortcut { sequences: ["Ctrl+O"]; enabled: !win.modal; onActivated: win.openDialog() }
    Shortcut { sequences: ["Ctrl+W"]; onActivated: win.close() }
    Shortcut { sequences: ["Ctrl+Q"]; onActivated: Qt.quit() }
    Shortcut { sequences: ["Right"]; enabled: !win.modal; onActivated: win.next() }
    Shortcut { sequences: ["Left"];  enabled: !win.modal; onActivated: win.previous() }
    Shortcut { sequences: ["Home"];  enabled: !win.modal; onActivated: folder.first() }
    Shortcut { sequences: ["End"];   enabled: !win.modal; onActivated: folder.last() }
    Shortcut { sequences: ["+", "=", "Ctrl++", "Ctrl+="]; enabled: !win.modal; onActivated: view.zoomIn() }
    Shortcut { sequences: ["-", "Ctrl+-"];               enabled: !win.modal; onActivated: view.zoomOut() }
    Shortcut { sequences: ["Ctrl+0"]; enabled: !win.modal; onActivated: view.fit() }
    Shortcut { sequences: ["Ctrl+1"]; enabled: !win.modal; onActivated: view.actualSize() }
    Shortcut { sequences: ["R"];       enabled: !win.modal && win.hasImage; onActivated: view.rotate(1) }
    Shortcut { sequences: ["Shift+R"]; enabled: !win.modal && win.hasImage; onActivated: view.rotate(-1) }
    Shortcut { sequences: ["F11"]; enabled: !win.modal; onActivated: win.setFullScreen(!win.fullScreen) }
    Shortcut { sequences: ["I"];   enabled: !win.modal && win.hasImage; onActivated: infoPanel.shown = !infoPanel.shown }
    Shortcut { sequences: ["F5"];  enabled: !win.modal; onActivated: win.toggleSlideshow() }
    Shortcut {
        sequences: ["Escape"]
        enabled: !win.modal
        onActivated: {
            if (win.fullScreen) win.setFullScreen(false)
            else if (infoPanel.shown) infoPanel.shown = false
        }
    }

    // ---------- Janelinhas ----------
    FileDialog {
        id: fileDialog
        title: qsTr("Abrir imagem")
        fileMode: FileDialog.OpenFile
        nameFilters: [sys.nameFilter, qsTr("Todos os arquivos (*)")]
        onAccepted: {
            if (!folder.open(selectedFile.toString()))
                win.showToast(qsTr("Esse arquivo não é uma imagem que o Iris consiga abrir."))
        }
    }

    ConfirmDialog {
        id: confirmDialog
        onConfirmed: {
            if (sys.setAsDefaultViewer()) win.showToast(qsTr("Pronto! As imagens agora abrem no Iris."))
            else win.showToast(qsTr("Não foi possível mudar o aplicativo padrão."))
        }
    }

    AboutDialog { id: aboutDialog; version: sys.version }

    property bool isDefault: false
    FineMenu {
        id: moreMenu
        onAboutToShow: win.isDefault = sys.isDefaultViewer()

        FineMenuItem { text: qsTr("Abrir imagem…"); onTriggered: win.openDialog() }
        FineMenuItem { text: qsTr("Abrir pasta da imagem"); enabled: win.hasImage; onTriggered: win.openFolder() }
        FineMenuSeparator {}
        FineMenuItem { text: qsTr("Ajustar à janela"); enabled: win.hasImage; onTriggered: view.fit() }
        FineMenuItem { text: qsTr("Tamanho original"); enabled: win.hasImage; onTriggered: view.actualSize() }
        FineMenuSeparator {}
        FineMenuItem { text: qsTr("Apresentação de slides"); enabled: win.hasImage && folder.count > 1
                       onTriggered: win.toggleSlideshow() }
        FineMenuItem { text: qsTr("Tela cheia"); onTriggered: win.setFullScreen(true) }
        FineMenuSeparator {}
        FineMenuItem { text: qsTr("Definir como padrão"); visible: !win.isDefault
                       onTriggered: win.askDefault() }
        FineMenuItem { text: qsTr("Sobre o Iris"); onTriggered: aboutDialog.open() }
    }

    // Botão redondinho da barra de título (fechar, minimizar, maximizar) — igual ao do Fine
    component WinDot: Rectangle {
        property color dotColor
        signal clicked()
        width: 14; height: 14; radius: 7
        color: dotColor
        opacity: dotHover.hovered ? 1.0 : 0.85
        HoverHandler { id: dotHover }
        TapHandler { onTapped: parent.clicked() }
    }

    // Porcentagem do zoom; clicar alterna entre "ajustar" e "tamanho original"
    component ZoomLabel: Rectangle {
        implicitWidth: 58
        implicitHeight: 34
        radius: Theme.itemRadius
        color: zlTap.pressed ? Theme.selected : (zlHover.hovered ? Theme.hover : "transparent")
        opacity: enabled ? 1.0 : 0.35
        Text {
            anchors.centerIn: parent
            text: Math.round(view.currentZoom * 100) + "%"
            color: Theme.text
            font.pixelSize: 13
        }
        HoverHandler { id: zlHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: zlTap; onTapped: view.toggleFitActual(view.width / 2, view.height / 2) }
    }

    // ---------- Janela ----------
    Rectangle {
        id: frame
        anchors.fill: parent
        radius: win.maximized || win.fullScreen ? 0 : Theme.radius
        color: win.fullScreen ? "#0B0C0E" : Theme.windowBg
        border.color: win.fullScreen ? "transparent" : Theme.border
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            // Barra superior (some na tela cheia)
            Item {
                id: topBar
                Layout.fillWidth: true
                Layout.preferredHeight: win.fullScreen ? 0 : 56
                visible: !win.fullScreen

                DragHandler {
                    target: null
                    onActiveChanged: if (active) win.startSystemMove()
                }
                TapHandler { onDoubleTapped: win.toggleMaximize() }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 16
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 60
                        text: win.hasImage ? folder.currentName : "Iris"
                        color: Theme.text
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        elide: Text.ElideMiddle
                    }
                    Text {
                        visible: win.hasImage && folder.count > 1
                        Layout.rightMargin: 8
                        text: qsTr("%1 de %2").arg(folder.index + 1).arg(folder.count)
                        color: Theme.subtext
                        font.pixelSize: 13
                    }

                    RowLayout {
                        spacing: 2
                        visible: win.width >= 700
                        enabled: win.hasImage && !view.failed
                        ToolbarButton { glyph: "−"; onClicked: view.zoomOut() }
                        ZoomLabel {}
                        ToolbarButton { glyph: "+"; onClicked: view.zoomIn() }
                    }
                    Item { Layout.preferredWidth: 4; visible: win.width >= 700 }
                    ToolbarButton { glyph: "↺"; enabled: win.hasImage && !view.failed; visible: win.width >= 600; onClicked: view.rotate(-1) }
                    ToolbarButton { glyph: "↻"; enabled: win.hasImage && !view.failed; visible: win.width >= 600; onClicked: view.rotate(1) }
                    ToolbarButton { glyph: "ⓘ"; enabled: win.hasImage; onClicked: infoPanel.shown = !infoPanel.shown }
                    ToolbarButton { glyph: "⤢"; onClicked: win.setFullScreen(true) }
                    ToolbarButton { id: moreButton; glyph: "⋯"; onClicked: moreMenu.popup(moreButton, 0, moreButton.height + 6) }

                    Row {
                        Layout.leftMargin: 10
                        spacing: 8
                        WinDot { dotColor: "#FEBC2E"; onClicked: win.showMinimized() }
                        WinDot { dotColor: "#28C840"; onClicked: win.toggleMaximize() }
                        WinDot { dotColor: "#FF5F57"; onClicked: win.close() }
                    }
                }
            }

            // Área da imagem
            Item {
                id: stage
                Layout.fillWidth: true
                Layout.fillHeight: true
                // afastada 6 px das bordas: assim a foto ampliada não cobre os cantos arredondados
                readonly property int inset: win.maximized || win.fullScreen ? 0 : 6
                Layout.leftMargin: inset
                Layout.rightMargin: inset
                Layout.bottomMargin: inset
                clip: true

                ImageView {
                    id: view
                    anchors.fill: parent
                    visible: win.hasImage
                    source: folder.currentUrl
                    prefetchSource: folder.nextUrl
                    naturalWidth: info.width
                    naturalHeight: info.height
                    vector: info.vector
                    animated: info.animated
                    infoValid: info.valid
                    tooLarge: info.tooLarge
                    hideCursor: win.fullScreen && win.idle     // na tela cheia, o cursor some com o mouse parado
                    onActivity: win.poke()
                }

                EmptyState {
                    anchors.fill: parent
                    visible: !win.hasImage || view.failed
                    error: win.hasImage && view.failed
                    onDark: win.fullScreen
                    message: error ? (info.tooLarge
                                        ? qsTr("A imagem é grande demais para abrir com segurança (%1 × %2 pixels).")
                                              .arg(info.width).arg(info.height)
                                        : qsTr("O arquivo pode estar corrompido ou em um formato que o Iris não abre."))
                                   : qsTr("Abra uma imagem ou arraste uma para cá.")
                    onOpenRequested: win.openDialog()
                }

                // "Carregando…" só aparece se a imagem demorar
                Text {
                    anchors.centerIn: parent
                    text: qsTr("Carregando…")
                    color: win.fullScreen ? "#A3A7B0" : Theme.subtext
                    font.pixelSize: 14
                    visible: win.hasImage && view.status === Image.Loading && loadingDelay.passed
                    Timer {
                        id: loadingDelay
                        property bool passed: false
                        interval: 350
                        running: view.status === Image.Loading
                        onRunningChanged: if (running) passed = false
                        onTriggered: passed = true
                    }
                }

                NavButton {
                    id: prevButton
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "‹"
                    shown: win.hasImage && folder.count > 1 && !win.idle
                           && (folder.index > 0 || slideshow.running)
                    onClicked: win.previous()
                }
                NavButton {
                    id: nextButton
                    anchors.right: parent.right
                    anchors.rightMargin: infoPanel.shown ? infoPanel.width + 28 : 16
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "›"
                    shown: win.hasImage && folder.count > 1 && !win.idle
                           && (folder.index < folder.count - 1 || slideshow.running)
                    onClicked: win.next()
                    Behavior on anchors.rightMargin { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }

                InfoPanel {
                    id: infoPanel
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: win.fullScreen ? 12 : 2
                    anchors.rightMargin: 12
                    shown: false
                    details: shown && win.hasImage ? info.details : []
                    onCloseRequested: shown = false
                    onOpenFolderRequested: win.openFolder()
                }

                // Barra flutuante da tela cheia
                Rectangle {
                    id: bottomBar
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 24
                    width: barRow.implicitWidth + 20
                    height: 50
                    radius: 25
                    color: Theme.menuBg
                    border.color: Theme.border
                    visible: opacity > 0
                    opacity: win.fullScreen && (!win.idle || bottomBarHover.hovered) ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    HoverHandler { id: bottomBarHover }

                    Row {
                        id: barRow
                        anchors.centerIn: parent
                        spacing: 2
                        ToolbarButton { glyph: "‹"; enabled: folder.count > 1; onClicked: win.previous() }
                        Text {
                            width: Math.max(implicitWidth + 12, 64)
                            height: 34
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: win.hasImage ? qsTr("%1 de %2").arg(folder.index + 1).arg(folder.count) : ""
                            color: Theme.subtext
                            font.pixelSize: 13
                        }
                        ToolbarButton { glyph: "›"; enabled: folder.count > 1; onClicked: win.next() }
                        Rectangle { width: 1; height: 22; anchors.verticalCenter: parent.verticalCenter; color: Theme.border }
                        ToolbarButton { glyph: "−"; enabled: win.hasImage; onClicked: view.zoomOut() }
                        ZoomLabel { enabled: win.hasImage }
                        ToolbarButton { glyph: "+"; enabled: win.hasImage; onClicked: view.zoomIn() }
                        Rectangle { width: 1; height: 22; anchors.verticalCenter: parent.verticalCenter; color: Theme.border }
                        ToolbarButton { glyph: "↺"; enabled: win.hasImage; onClicked: view.rotate(-1) }
                        ToolbarButton { glyph: "↻"; enabled: win.hasImage; onClicked: view.rotate(1) }
                        ToolbarButton { glyph: "ⓘ"; enabled: win.hasImage; onClicked: infoPanel.shown = !infoPanel.shown }
                        ToolbarButton {
                            glyph: slideshow.running ? "❚❚" : "▶"
                            enabled: win.hasImage && folder.count > 1
                            onClicked: win.toggleSlideshow()
                        }
                        ToolbarButton { glyph: "⤡"; onClicked: win.setFullScreen(false) }
                    }
                }

                // Arrastar e soltar imagens (ou uma pasta) de outro programa, como o Fine
                DropArea {
                    id: drop
                    anchors.fill: parent
                    keys: ["text/uri-list"]
                    onDropped: d => {
                        if (d.hasUrls && folder.openUrls(d.urls)) {
                            d.acceptProposedAction()
                        } else {
                            win.showToast(qsTr("Nada aqui que o Iris consiga abrir."))
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 10
                    radius: Theme.radius - 6
                    visible: drop.containsDrag
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
                    border.color: Theme.accent
                    border.width: 2
                }
            }
        }

        // ---------- Aviso (erros e mensagens) — igual ao do Fine ----------
        Rectangle {
            id: toast
            property bool shown: false
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: win.fullScreen ? 90 : 20
            width: Math.min(toastText.implicitWidth + 40, parent.width - 60)
            height: 46
            radius: 23
            color: Theme.menuBg
            border.color: Theme.border
            visible: opacity > 0
            opacity: shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Text {
                id: toastText
                anchors.centerIn: parent
                width: parent.width - 28
                horizontalAlignment: Text.AlignHCenter
                color: Theme.text
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Timer { id: toastTimer; interval: 4500; onTriggered: toast.shown = false }
        }
    }

    ResizeHandles {
        anchors.fill: parent
        win: win
        visible: !win.maximized && !win.fullScreen
    }
}
