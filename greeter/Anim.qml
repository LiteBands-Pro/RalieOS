import QtQuick
// Default animation: use as `Behavior on x { Anim {} }`. Only runs on change, so idle cost is zero.
NumberAnimation {
    duration: Motion.normal
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.ease
}
