import QtQuick
import QtQuick.Shapes
import "icons.js" as I
// Flat stroke icon from the shared 24px set (GPU-drawn, tintable, no image memory).
Item {
    id: root
    property string name: ""
    property color color: Theme.text
    property int size: 16
    implicitWidth: size; implicitHeight: size
    Shape {
        width: 24; height: 24; scale: root.size / 24; transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color; strokeWidth: I.stroke; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: I.paths[root.name] || "" }
        }
    }
}
