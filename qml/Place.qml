// Lysview - the last line of the pages Weather and Fuel: which place they are for, who the numbers are from, and the way to another town.
import QtQuick 2.0

Item {
    id: line
    property string credit: ""
    signal changeAsked()
    x: 24; y: 748; width: parent.width - 48; height: 84
    Text { x: 12; y: 12; width: 440; elide: Text.ElideRight; text: online.where || "No town yet"; color: theme.text; font.pixelSize: 25 }
    Text { x: 12; y: 47; text: line.credit; color: theme.text2; font.pixelSize: 20 }
    Key { objectName: "changePlace"; anchors.right: parent.right; width: 220; height: 76; label: online.placed ? "Change town" : "Choose town"; strong: !online.placed; onTapped: line.changeAsked() }
}
