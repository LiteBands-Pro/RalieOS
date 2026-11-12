import QtQuick
// Text with the Aether type scale: variant = caption | label | body | title | heading | display | clock
Text {
    property string variant: "body"
    readonly property var spec: ({
        caption: [Theme.fsCaption, Font.Normal], label: [Theme.fsLabel, Font.Medium], body: [Theme.fsBody, Font.Normal],
        title: [Theme.fsTitle, Font.DemiBold], heading: [Theme.fsHeading, Font.DemiBold],
        display: [Theme.fsDisplay, Font.DemiBold], clock: [Theme.fsClock, Font.Light] })[variant]
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: spec[0]
    font.weight: spec[1]
    textFormat: Text.PlainText   // never interpret markup: titles, SSIDs and notification text are untrusted
    elide: Text.ElideRight
    renderType: Text.NativeRendering
}
