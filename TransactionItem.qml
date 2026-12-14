import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Rectangle {
    id: item
    property string title: ""
    property string category: ""
    property real amount: 0
    property string date: ""
    property bool isIncome: false
    property string icon: "💸"

    height: 64
    radius: 10
    color: hoverArea.containsMouse ? "#F1F5F9" : "transparent"

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        Rectangle {
            width: 40; height: 40
            radius: 20
            color: isIncome ? "#D1FAE5" : "#FEE2E2"
            Text {
                anchors.centerIn: parent
                text: item.icon
                font.pixelSize: 18
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Label {
                text: item.title
                font.pixelSize: 14
                font.bold: true
                color: "#1E293B"
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Label {
                text: item.category + " · " + item.date
                font.pixelSize: 11
                color: "#64748B"
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        Label {
            text: (isIncome ? "+" : "−") + item.amount.toLocaleString(Qt.locale("ru_RU"), 'f', 0) + " ₽"
            font.pixelSize: 14
            font.bold: true
            color: isIncome ? "#10B981" : "#EF4444"
        }
    }
}