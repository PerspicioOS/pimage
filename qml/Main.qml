import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import PImage
import Perspicio.UI

// A janela (vidro, desfoque, cantos, bordas de redimensionar), a barra, os botões, os menus,
// as janelinhas e os avisos vêm do Perspicio UI. Aqui fica só o que é do visualizador.
GlassWindow {
    id: win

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
    title: hasImage ? folder.currentName + " — PImage" : "PImage"
    // Tela cheia: fundo escuro sem borda (modo imersivo)
    frameColor: fullScreen ? Theme.immersiveBg : Theme.windowBg
    frameBorder: !fullScreen

    ImageFolder {
        id: folder
        onFolderEmptied: win.showToast(qsTr("Não há mais imagens nesta pasta."))
    }
    ImageInfo { id: info; path: folder.currentPath }
    SystemIntegration { id: sys }

    Component.onCompleted: {
        if (startPath !== "" && !folder.open(startPath))
            showToast(qsTr("Não foi possível abrir «%1».").arg(startPath.split("/").pop()))
    }

    // ---------- Ações ----------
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
        confirmDialog.openWith(qsTr("Usar o PImage para abrir imagens?"),
            qsTr("JPEG, PNG, WebP, BMP, GIF, TIFF e SVG passarão a abrir no PImage. "
                 + "Você pode mudar isso depois nas Configurações do sistema."),
            qsTr("Usar o PImage"))
    }

    function showToast(message) { toast.show(message) }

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
                win.showToast(qsTr("Esse arquivo não é uma imagem que o PImage consiga abrir."))
        }
    }

    ConfirmDialog {
        id: confirmDialog
        danger: false            // só muda uma preferência: botão na cor de destaque
        onConfirmed: {
            if (sys.setAsDefaultViewer()) win.showToast(qsTr("Pronto! As imagens agora abrem no PImage."))
            else win.showToast(qsTr("Não foi possível mudar o aplicativo padrão."))
        }
    }

    AboutDialog {
        id: aboutDialog
        appName: "PImage"
        version: sys.version
        iconSource: "qrc:/pimage/icons/pimage.svg"
        description: qsTr("Visualizador de imagens do Perspicio OS")
        details: qsTr("Software livre · Licença MIT\nSem anúncios, sem rastreamento, funciona sem internet.")
    }

    property bool isDefault: false
    GlassMenu {
        id: moreMenu
        onAboutToShow: win.isDefault = sys.isDefaultViewer()

        GlassMenuItem { text: qsTr("Abrir imagem…"); onTriggered: win.openDialog() }
        GlassMenuItem { text: qsTr("Abrir pasta da imagem"); enabled: win.hasImage; onTriggered: win.openFolder() }
        GlassMenuSeparator {}
        GlassMenuItem { text: qsTr("Ajustar à janela"); enabled: win.hasImage; onTriggered: view.fit() }
        GlassMenuItem { text: qsTr("Tamanho original"); enabled: win.hasImage; onTriggered: view.actualSize() }
        GlassMenuSeparator {}
        GlassMenuItem { text: qsTr("Apresentação de slides"); enabled: win.hasImage && folder.count > 1
                       onTriggered: win.toggleSlideshow() }
        GlassMenuItem { text: qsTr("Tela cheia"); onTriggered: win.setFullScreen(true) }
        GlassMenuSeparator {}
        GlassMenuItem { text: qsTr("Definir como padrão"); visible: !win.isDefault
                       onTriggered: win.askDefault() }
        GlassMenuItem { text: qsTr("Sobre o PImage"); onTriggered: aboutDialog.open() }
    }

    // Porcentagem do zoom; clicar alterna entre "ajustar" e "tamanho original"
    // (componente do PImage: mesmo formato do ToolbarButton, mais largo)
    component ZoomLabel: Rectangle {
        implicitWidth: 58
        implicitHeight: Theme.toolbarButtonSize
        radius: Theme.itemRadius
        color: zlTap.pressed ? Theme.selected : (zlHover.hovered ? Theme.hover : "transparent")
        opacity: enabled ? 1.0 : Theme.opacityDisabledButton
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Zoom: %1%. Alternar entre ajustar à janela e tamanho original")
                         .arg(Math.round(view.currentZoom * 100))
        Text {
            anchors.centerIn: parent
            text: Math.round(view.currentZoom * 100) + "%"
            color: Theme.text
            font.pixelSize: Theme.fontSmall
        }
        HoverHandler { id: zlHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: zlTap; onTapped: view.toggleFitActual(view.width / 2, view.height / 2) }
    }

    // ---------- Janela ----------
    // (o conteúdo da GlassWindow já começa 1 px dentro da borda)
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Barra superior (some na tela cheia)
        TitleBar {
            id: topBar
            visible: !win.fullScreen
            leftMargin: 18

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 60
                text: win.hasImage ? folder.currentName : "PImage"
                color: Theme.text
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
                elide: Text.ElideMiddle
            }
            Text {
                visible: win.hasImage && folder.count > 1
                Layout.rightMargin: 8
                text: qsTr("%1 de %2").arg(folder.index + 1).arg(folder.count)
                color: Theme.subtext
                font.pixelSize: Theme.fontSmall
            }

            RowLayout {
                spacing: 2
                visible: win.width >= 700
                enabled: win.hasImage && !view.failed
                ToolbarButton { glyph: "−"; accessibleName: qsTr("Reduzir"); onClicked: view.zoomOut() }
                ZoomLabel {}
                ToolbarButton { glyph: "+"; accessibleName: qsTr("Ampliar"); onClicked: view.zoomIn() }
            }
            Item { Layout.preferredWidth: 4; visible: win.width >= 700 }
            ToolbarButton { glyph: "↺"; accessibleName: qsTr("Girar à esquerda")
                            enabled: win.hasImage && !view.failed; visible: win.width >= 600; onClicked: view.rotate(-1) }
            ToolbarButton { glyph: "↻"; accessibleName: qsTr("Girar à direita")
                            enabled: win.hasImage && !view.failed; visible: win.width >= 600; onClicked: view.rotate(1) }
            ToolbarButton { glyph: "ⓘ"; accessibleName: qsTr("Informações da imagem")
                            enabled: win.hasImage; onClicked: infoPanel.shown = !infoPanel.shown }
            ToolbarButton { glyph: "⤢"; accessibleName: qsTr("Tela cheia"); onClicked: win.setFullScreen(true) }
            ToolbarButton { id: moreButton; glyph: "⋯"; accessibleName: qsTr("Mais opções")
                            onClicked: moreMenu.popup(moreButton, 0, moreButton.height + 6) }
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
                iconSource: "qrc:/pimage/icons/pimage.svg"
                title: error ? qsTr("Não foi possível abrir esta imagem") : qsTr("Nenhuma imagem aberta")
                actionText: qsTr("Abrir imagem…")
                message: error ? (info.tooLarge
                                    ? qsTr("A imagem é grande demais para abrir com segurança (%1 × %2 pixels).")
                                          .arg(info.width).arg(info.height)
                                    : qsTr("O arquivo pode estar corrompido ou em um formato que o PImage não abre."))
                               : qsTr("Abra uma imagem ou arraste uma para cá.")
                onActionTriggered: win.openDialog()
            }

            // "Carregando…" só aparece se a imagem demorar
            Text {
                anchors.centerIn: parent
                text: qsTr("Carregando…")
                color: win.fullScreen ? Theme.subtextOnDark : Theme.subtext
                font.pixelSize: Theme.fontBody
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
                accessibleName: qsTr("Imagem anterior")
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
                accessibleName: qsTr("Próxima imagem")
                shown: win.hasImage && folder.count > 1 && !win.idle
                       && (folder.index < folder.count - 1 || slideshow.running)
                onClicked: win.next()
                Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.durationPanel; easing.type: Easing.OutCubic } }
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
            GlassPanel {
                id: bottomBar
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 24
                width: barRow.implicitWidth + 20
                height: 50
                radius: height / 2
                visible: opacity > 0
                opacity: win.fullScreen && (!win.idle || bottomBarHover.hovered) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durationNav } }
                HoverHandler { id: bottomBarHover }

                Row {
                    id: barRow
                    anchors.centerIn: parent
                    spacing: 2
                    ToolbarButton { glyph: "‹"; accessibleName: qsTr("Imagem anterior")
                                    enabled: folder.count > 1; onClicked: win.previous() }
                    Text {
                        width: Math.max(implicitWidth + 12, 64)
                        height: Theme.toolbarButtonSize
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: win.hasImage ? qsTr("%1 de %2").arg(folder.index + 1).arg(folder.count) : ""
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                    }
                    ToolbarButton { glyph: "›"; accessibleName: qsTr("Próxima imagem")
                                    enabled: folder.count > 1; onClicked: win.next() }
                    Separator { vertical: true; anchors.verticalCenter: parent.verticalCenter }
                    ToolbarButton { glyph: "−"; accessibleName: qsTr("Reduzir"); enabled: win.hasImage; onClicked: view.zoomOut() }
                    ZoomLabel { enabled: win.hasImage }
                    ToolbarButton { glyph: "+"; accessibleName: qsTr("Ampliar"); enabled: win.hasImage; onClicked: view.zoomIn() }
                    Separator { vertical: true; anchors.verticalCenter: parent.verticalCenter }
                    ToolbarButton { glyph: "↺"; accessibleName: qsTr("Girar à esquerda"); enabled: win.hasImage; onClicked: view.rotate(-1) }
                    ToolbarButton { glyph: "↻"; accessibleName: qsTr("Girar à direita"); enabled: win.hasImage; onClicked: view.rotate(1) }
                    ToolbarButton { glyph: "ⓘ"; accessibleName: qsTr("Informações da imagem")
                                    enabled: win.hasImage; onClicked: infoPanel.shown = !infoPanel.shown }
                    ToolbarButton {
                        glyph: slideshow.running ? "❚❚" : "▶"
                        accessibleName: slideshow.running ? qsTr("Pausar apresentação") : qsTr("Iniciar apresentação")
                        enabled: win.hasImage && folder.count > 1
                        onClicked: win.toggleSlideshow()
                    }
                    ToolbarButton { glyph: "⤡"; accessibleName: qsTr("Sair da tela cheia"); onClicked: win.setFullScreen(false) }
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
                        win.showToast(qsTr("Nada aqui que o PImage consiga abrir."))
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

    // ---------- Aviso (erros e mensagens) ----------
    // O conteúdo da janela começa 1 px dentro da borda: margens 1 px menores que na 0.1.0.
    Toast {
        id: toast
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: win.fullScreen ? 89 : 19
        maxWidth: win.width - 60
    }
}
