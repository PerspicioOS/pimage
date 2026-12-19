import QtQuick

// Bordas invisíveis para redimensionar a janela sem moldura.
Item {
    id: root

    property var win
    readonly property int m: 6

    component Edge: MouseArea {
        property int edges
        onPressed: root.win.startSystemResize(edges)
    }

    // Lados
    Edge { edges: Qt.LeftEdge;   cursorShape: Qt.SizeHorCursor; width: root.m
           anchors { left: parent.left; top: parent.top; bottom: parent.bottom; topMargin: root.m * 2; bottomMargin: root.m * 2 } }
    Edge { edges: Qt.RightEdge;  cursorShape: Qt.SizeHorCursor; width: root.m
           anchors { right: parent.right; top: parent.top; bottom: parent.bottom; topMargin: root.m * 2; bottomMargin: root.m * 2 } }
    Edge { edges: Qt.TopEdge;    cursorShape: Qt.SizeVerCursor; height: root.m
           anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: root.m * 2; rightMargin: root.m * 2 } }
    Edge { edges: Qt.BottomEdge; cursorShape: Qt.SizeVerCursor; height: root.m
           anchors { bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: root.m * 2; rightMargin: root.m * 2 } }

    // Cantos
    Edge { edges: Qt.TopEdge | Qt.LeftEdge;     cursorShape: Qt.SizeFDiagCursor; width: root.m * 2; height: root.m * 2
           anchors { top: parent.top; left: parent.left } }
    Edge { edges: Qt.TopEdge | Qt.RightEdge;    cursorShape: Qt.SizeBDiagCursor; width: root.m * 2; height: root.m * 2
           anchors { top: parent.top; right: parent.right } }
    Edge { edges: Qt.BottomEdge | Qt.LeftEdge;  cursorShape: Qt.SizeBDiagCursor; width: root.m * 2; height: root.m * 2
           anchors { bottom: parent.bottom; left: parent.left } }
    Edge { edges: Qt.BottomEdge | Qt.RightEdge; cursorShape: Qt.SizeFDiagCursor; width: root.m * 2; height: root.m * 2
           anchors { bottom: parent.bottom; right: parent.right } }
}
