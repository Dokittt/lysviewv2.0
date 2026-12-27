// Lysview - the colours of the whole app, by the role they play, for night and day. Change them here only. main.qml has it as `theme`,
// which every other file sees.
import QtQuick 2.0

QtObject {
    property bool day: false
    property string end: day ? "-day.png" : ".png"        // of a picture's name
    property color surface: day ? "#e3e6ea" : "#090a0c"    // behind everything
    property color card: day ? "#b0ffffff" : "#1cffffff"   // a tile, a list, or a button that is not the next step
    property color line: day ? "#26000000" : "#38ffffff"   // a card while it is pressed, and what divides a list
    property color text: day ? "#14161a" : "#ffffff"
    property color text2: day ? "#4c535d" : "#b4bbc5"      // less important text
    property int accent: 0                                 // which of these the tile or button to press next has
    property var accents: [["Neutral", "#14161a", "#cfd3d9"], ["Blue", "#1f5aa8", "#8fbcff"], ["Copper", "#8a4522", "#eab08c"], ["Sand", "#6b5632", "#dfcba6"], ["Green", "#1d6b4c", "#8fd9b6"]]
    property color main: accents[accent][day ? 1 : 2]
    property color mainDown: accent ? Qt.darker(main, 1.25) : day ? "#3c424b" : "#aeb3bb"
    property color mainText: day ? "#ffffff" : "#0c0d10"
    property color mainText2: day ? (accent ? "#e4e7eb" : "#aeb5bf") : (accent ? "#30343b" : "#454b54")
    property color good: day ? "#1f9d63" : "#6fe3a8"       // connected, shut, switched on
    property color warn: day ? "#c26a00" : "#ffb454"       // open, or to be looked at
}
