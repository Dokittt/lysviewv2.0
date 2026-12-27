// Lysview - the cheapest fuel near the car.
import QtQuick 2.0

Item {
    id: page
    signal placeAsked()

    Text {
        objectName: "fuelSays"
        x: 60; width: parent.width - 120; y: 300; visible: !online.near.length
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: theme.text2; font.pixelSize: 28
        text: !online.placed ? "Choose your town once. After that the prices are those near the car, if the car tells where it is."
            : online.loading ? "Getting the prices" : online.heard ? "No price within 15 miles. The lists cover part of Great Britain's stations only. If you are there, check that the car is online." : ""
    }
    Panel {
        y: 104; visible: online.near.length > 0
        Repeater {
            model: online.near
            Item {
                objectName: "station" + index
                property string told: modelData[2].toFixed(1) + " " + modelData[0]
                width: parent.width; height: 88
                Text { x: 0; y: 13; width: 440; elide: Text.ElideRight; text: modelData[0]; color: theme.text; font.pixelSize: 27 }
                Text { x: 0; y: 49; width: 440; elide: Text.ElideRight; textFormat: Text.PlainText; text: modelData[3].toFixed(1) + " mi" + (modelData[4] > 1 ? ", " + modelData[4] + " days old" : "") + ", " + modelData[1]; color: theme.text2; font.pixelSize: 21 }
                Text { anchors.right: unit.left; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; text: modelData[2].toFixed(1); color: theme.text; font.pixelSize: 42 }
                Text { id: unit; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "p"; color: theme.text2; font.pixelSize: 26 }
                Rectangle { y: parent.height; width: parent.width; height: 1; visible: index < online.near.length - 1; color: theme.line; opacity: .6 }
            }
        }
    }
    Key { objectName: "fuelKind"; x: 24; y: 656; width: parent.width - 48; height: 76; visible: online.placed; label: online.fuelNames[online.fuel] + ", tap to change"; onTapped: online.nextFuel() }
    Place { credit: "Prices from Asda, Esso, SGN and others"; onChangeAsked: page.placeAsked() }
}
