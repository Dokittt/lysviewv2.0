// Lysview - where the town is chosen that Weather and Fuel are for.
import QtQuick 2.0

Item {
    id: page
    property string typed: ""
    property var found: []
    property string says: "Type your town, then tap Find."
    signal done()
    onVisibleChanged: if (visible) { typed = ""; found = []; says = "Type your town, then tap Find." }

    function find() {
        var name = typed.trim()
        if (name.length < 2) return
        found = []; says = "Looking for " + name
        online.fetch(2, "/v1/search?name=" + encodeURIComponent(name) + "&count=4&language=en&format=json", function(o) {
            found = o && o.results || []
            says = !o ? "No answer. Check that the car is online." : found.length ? "" : "No town with that name was found."
        })
    }
    Rectangle {
        x: 24; y: 104; width: parent.width - 48; height: 72; radius: 36; color: theme.card; border.width: 3; border.color: theme.main
        Text { objectName: "townTyped"; x: 28; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideLeft; font.pixelSize: 27; color: page.typed ? theme.text : theme.text2; text: page.typed || "Town" }
    }
    Text { objectName: "townSays"; x: 52; y: 200; width: parent.width - 104; visible: text !== ""; wrapMode: Text.WordWrap; text: page.says; color: theme.text2; font.pixelSize: 25 }
    Panel {
        y: 192; visible: page.found.length > 0
        Repeater {
            model: page.found
            Rectangle {
                objectName: "town" + index
                width: parent.width; height: 66; radius: 20; color: townPress.pressed ? theme.line : "transparent"
                Text { x: 8; width: 270; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: theme.text; font.pixelSize: 27 }
                Text { x: 290; width: parent.width - 298; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: [modelData.admin2 || modelData.admin1, modelData.country].filter(Boolean).join(", "); color: theme.text2; font.pixelSize: 22 }
                MouseArea { id: townPress; anchors.fill: parent; onClicked: { online.choose(modelData); page.done() } }
            }
        }
    }
    Keyboard {
        objectName: "townBoard"
        width: parent.width; anchors.bottom: parent.bottom; enter: "Find"
        onKey: if (code === 13) page.find(); else if (code === 8) page.typed = page.typed.slice(0, -1); else if (page.typed.length < 40) page.typed += String.fromCharCode(code)
    }
}
