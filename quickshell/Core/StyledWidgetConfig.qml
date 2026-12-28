import Quickshell.Io

// Shared JsonObject base for styleable background widget config nodes
JsonObject {
    property string style: "material"
    property bool showBorders: false
    property int borderWidth: 2
    property real borderOpacity: 0.3
    property string borderColorRole: "primary"
    property string liquidGlassPreset: "liquid"
    property bool liquidGlassRimEnabled: true
    property string liquidGlassRimStyle: "specular"
    property int liquidGlassRimWidth: 1
    property real liquidGlassRimStrength: 1.0
    property string liquidGlassRimColor: "white"
}
