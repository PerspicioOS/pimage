import QtQuick
import QtQuick.Window
import Perspicio.UI

// A área da imagem: ajustar à janela, zoom (no cursor), mover quando ampliada e girar.
// Nada disso altera o arquivo: é só a forma de mostrar. (Específico do PImage.)
// Durações sem equivalente no Theme ficam aqui, mas zeram com as animações reduzidas do sistema.
Item {
    id: root

    property url source
    property url prefetchSource           // próxima imagem, carregada antes para a troca ser instantânea
    property int naturalWidth: 0          // tamanho real em pixels (orientação EXIF já aplicada)
    property int naturalHeight: 0
    property bool vector: false
    property bool animated: false
    property bool infoValid: true
    property bool tooLarge: false
    property bool hideCursor: false

    // Estado da visualização
    property bool fitMode: true
    property real zoom: 1
    property int rotationSteps: 0         // em passos de 90°, pode passar de 4 (anima sempre pelo lado certo)
    property real panX: 0
    property real panY: 0

    readonly property int angle: ((rotationSteps % 4) + 4) % 4 * 90
    readonly property bool swapped: angle === 90 || angle === 270
    readonly property real rotatedWidth: swapped ? naturalHeight : naturalWidth
    readonly property real rotatedHeight: swapped ? naturalWidth : naturalHeight
    readonly property real fitZoom: rotatedWidth > 0 && rotatedHeight > 0
        ? Math.min(vector ? 1000 : 1, (width - 2 * margin) / rotatedWidth, (height - 2 * margin) / rotatedHeight)
        : 1
    readonly property real currentZoom: fitMode ? fitZoom : zoom
    // Reduzir além de "ajustar à janela" não ajuda; no SVG ampliado dá para voltar ao 100%
    readonly property real minZoom: vector ? Math.min(fitZoom, 1) : fitZoom
    readonly property real maxZoom: 16
    readonly property int margin: Window.window && Window.window.visibility === Window.FullScreen ? 0 : 12
    readonly property bool canPan: !fitMode && (rotatedWidth * currentZoom > width + 1
                                               || rotatedHeight * currentZoom > height + 1)

    readonly property int status: imageLoader.item ? imageLoader.item.status : Image.Null
    readonly property bool ready: status === Image.Ready
    readonly property bool failed: source.toString() !== "" && (!infoValid || status === Image.Error)

    signal activity()                     // o mouse mexeu (para mostrar os controles escondidos)

    // ---------- Ações ----------
    readonly property int durationRotate: Theme.reduceMotion ? 0 : 200
    readonly property int durationImageFade: Theme.reduceMotion ? 0 : 120
    function animateNext() { animating = true; animTimer.restart() }
    property bool animating: false
    Timer { id: animTimer; interval: 220; onTriggered: root.animating = false }

    function reset() {
        fitMode = true
        zoom = 1
        rotationSteps = 0
        panX = 0
        panY = 0
        detailBox = 0
    }
    function fit() { animateNext(); fitMode = true; panX = 0; panY = 0 }
    function actualSize() { setZoom(1, width / 2, height / 2, true) }
    function toggleFitActual(px, py) {
        if (fitMode && Math.abs(fitZoom - 1) > 0.01) setZoom(1, px, py, true)
        else fit()
    }
    function zoomIn()  { setZoom(currentZoom * 1.25, width / 2, height / 2, true) }
    function zoomOut() { setZoom(currentZoom / 1.25, width / 2, height / 2, true) }
    function rotate(dir) {
        animateNext()
        rotationSteps += dir
        if (!fitMode) clampPan()
    }

    // Zoom mantendo parado o ponto (px, py) que está debaixo do cursor
    function setZoom(newZoom, px, py, animate) {
        if (naturalWidth <= 0) return
        newZoom = Math.max(minZoom, Math.min(maxZoom, newZoom))
        var old = currentZoom
        if (Math.abs(newZoom - old) < 1e-6) return
        if (animate) animateNext()
        // Chegou ao tamanho de "ajustar": volta ao modo ajustar (que acompanha a janela)
        if (Math.abs(newZoom / fitZoom - 1) < 0.002) { fitMode = true; panX = 0; panY = 0; return }
        var f = newZoom / old
        var cx = width / 2 + panX
        var cy = height / 2 + panY
        fitMode = false
        zoom = newZoom
        panX = px - width / 2 - (px - cx) * f
        panY = py - height / 2 - (py - cy) * f
        clampPan()
    }

    function clampPan() {
        var mx = Math.max(0, (rotatedWidth * currentZoom - width) / 2)
        var my = Math.max(0, (rotatedHeight * currentZoom - height) / 2)
        panX = Math.max(-mx, Math.min(mx, panX))
        panY = Math.max(-my, Math.min(my, panY))
    }

    onWidthChanged: if (!fitMode) clampPan()
    onHeightChanged: if (!fitMode) clampPan()
    onSourceChanged: reset()

    // ---------- Imagem ----------
    Item {
        id: content
        width: root.naturalWidth
        height: root.naturalHeight
        x: (root.width - width) / 2 + root.panX
        y: (root.height - height) / 2 + root.panY
        rotation: root.rotationSteps * 90
        scale: root.currentZoom
        transformOrigin: Item.Center
        visible: !root.failed

        Behavior on rotation { enabled: root.animating; NumberAnimation { duration: root.durationRotate; easing.type: Easing.OutCubic } }
        Behavior on scale    { enabled: root.animating; NumberAnimation { duration: Theme.durationNav; easing.type: Easing.OutCubic } }
        Behavior on x        { enabled: root.animating; NumberAnimation { duration: Theme.durationNav; easing.type: Easing.OutCubic } }
        Behavior on y        { enabled: root.animating; NumberAnimation { duration: Theme.durationNav; easing.type: Easing.OutCubic } }

        Loader {
            id: imageLoader
            anchors.fill: parent
            active: root.source.toString() !== "" && root.infoValid
            sourceComponent: root.animated ? animatedComponent : stillComponent
        }
    }

    // Tamanho em que o SVG é desenhado: acompanha o zoom em degraus, para ficar nítido sem redesenhar sempre
    readonly property int vectorRenderSize: {
        var dpr = Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
        var need = Math.max(naturalWidth, naturalHeight) * currentZoom * dpr
        var s = 512
        while (s < need && s < 8192) s *= 2
        return s
    }

    // Fotos: duas camadas. A de base tem o tamanho da tela (abre rápido e gasta pouca memória);
    // a de detalhe só é carregada quando a imagem é ampliada além disso, e some ao voltar.
    // SVG é desenhado no tamanho em que aparece.
    readonly property int baseBox: {
        var dpr = Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
        return Math.min(4096, pow2(Math.max(Screen.width, Screen.height) * dpr))
    }
    function pow2(v) { var s = 512; while (s < v && s < 8192) s *= 2; return s }
    // Resolução que o zoom atual pede (lado maior, em pixels de tela)
    readonly property real neededSize: {
        var dpr = Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
        return Math.max(naturalWidth, naturalHeight) * currentZoom * dpr
    }
    property int detailBox: 0
    Timer {
        id: detailTimer
        interval: 150
        onTriggered: {
            var natural = Math.max(root.naturalWidth, root.naturalHeight)
            var want = (!root.vector && natural > root.baseBox && root.neededSize > root.baseBox * 1.05)
                       ? Math.min(8192, root.pow2(root.neededSize)) : 0
            // só troca para mais (evita recarregar a cada passo da roda); zera ao voltar ao tamanho da base
            if (want === 0 || want > root.detailBox) root.detailBox = want
        }
    }
    onNeededSizeChanged: detailTimer.restart()

    Component {
        id: stillComponent
        Item {
            readonly property int status: base.status

            Image {
                id: base
                anchors.fill: parent
                source: root.source
                asynchronous: !root.vector
                autoTransform: true
                cache: true
                fillMode: Image.Stretch
                sourceSize: root.vector ? Qt.size(root.vectorRenderSize, root.vectorRenderSize)
                                        : Qt.size(root.baseBox, root.baseBox)
                smooth: root.currentZoom < 3
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { enabled: base.status === Image.Ready; NumberAnimation { duration: root.durationImageFade } }
                onStatusChanged: if (status === Image.Ready) root.prefetchNow()
            }
            Image {
                id: detail
                anchors.fill: parent
                source: root.detailBox > 0 ? root.source : ""
                asynchronous: true
                autoTransform: true
                cache: false
                fillMode: Image.Stretch
                sourceSize: Qt.size(root.detailBox, root.detailBox)
                smooth: root.currentZoom < 3
                visible: status === Image.Ready
            }
        }
    }

    Component {
        id: animatedComponent
        AnimatedImage {
            source: root.source
            asynchronous: true
            autoTransform: true
            cache: false
            fillMode: Image.Stretch
            smooth: root.currentZoom < 3
            playing: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { enabled: status === Image.Ready; NumberAnimation { duration: root.durationImageFade } }
            onStatusChanged: if (status === Image.Ready) root.prefetchNow()
        }
    }

    // Pré-carrega a próxima foto (só fotos comuns; GIF e SVG carregam na hora)
    function prefetchNow() {
        var s = prefetchSource.toString().toLowerCase()
        prefetcher.source = (s === "" || /\.(svgz?|gif)$/.test(s)) ? "" : prefetchSource
    }
    onPrefetchSourceChanged: if (ready) prefetchNow()
    Image {
        id: prefetcher
        visible: false
        asynchronous: true
        autoTransform: true
        cache: true
        sourceSize: Qt.size(root.baseBox, root.baseBox)
    }

    // ---------- Mouse: arrastar, roda, clique duplo; touchpad: pinça ----------
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: root.hideCursor ? Qt.BlankCursor
                   : root.canPan ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
        property real lastX
        property real lastY

        onPressed: m => { lastX = m.x; lastY = m.y }
        onPositionChanged: m => {
            root.activity()
            if (pressed && root.canPan) {
                root.panX += m.x - lastX
                root.panY += m.y - lastY
                root.clampPan()
            }
            lastX = m.x
            lastY = m.y
        }
        onDoubleClicked: m => root.toggleFitActual(m.x, m.y)
        onWheel: w => {
            var d = w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x
            if (d === 0) return
            root.setZoom(root.currentZoom * Math.pow(1.0015, d), w.x, w.y, false)
        }
    }

    PinchHandler {
        target: null
        property real startZoom: 1
        onActiveChanged: if (active) startZoom = root.currentZoom
        onActiveScaleChanged: root.setZoom(startZoom * activeScale, centroid.position.x, centroid.position.y, false)
    }
}
