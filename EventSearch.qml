import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Rectangle {
  id: root

  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property var eventIndex: ({})
  property var session: null

  readonly property var hits: Model.searchEvents(eventIndex, field.text, 20)

  signal chosen(var item)

  function clear() {
    field.text = ""
  }

  implicitHeight: content.implicitHeight + Style.space(4) * 2
  radius: Style.cornerRadius
  color: Style.controlFill(field.activeFocus, false, root.foreground, Commons.Color.accent)
  border.width: Style.spacing.hairline
  border.color: field.activeFocus || field.text !== ""
    ? Commons.Color.accent
    : Style.normalBorderFor(root.foreground, Commons.Color.accent)

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(4)
    anchors.leftMargin: Style.space(10)
    spacing: Style.space(4)

    Item {
      width: parent.width
      height: Math.max(field.implicitHeight, Style.spacing.controlHeight)

      Text {
        id: icon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍉"
        color: Commons.Color.accent
        font.family: root.fontFamily
        font.pixelSize: Style.font.icon
      }

      TextField {
        id: field
        anchors.left: icon.right
        anchors.right: parent.right
        anchors.leftMargin: Style.space(4)
        anchors.rightMargin: Style.space(4)
        anchors.verticalCenter: parent.verticalCenter
        placeholderText: "Search events"
        foreground: root.foreground
        font.family: root.fontFamily
        background: null
        color: root.foreground

        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.hits.length === 1) root.chosen(root.hits[0])
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            if (field.text !== "") field.text = ""
            event.accepted = true
          }
        }
      }
    }

    Column {
      width: parent.width
      visible: field.text.trim() !== ""
      spacing: Style.space(2)

      Repeater {
        model: root.hits

        delegate: Item {
          id: hit
          required property var modelData
          required property int index
          width: parent.width
          height: lines.implicitHeight + Style.space(8)

          readonly property string whenText: {
            if (!root.session) return hit.modelData.dateKey || ""
            var date = Model.dateFromKey(hit.modelData.dateKey, new Date())
            var label = root.session.formatDate(date, "short")
            if (hit.modelData.allDay) return label
            var range = Model.timeRange(hit.modelData)
            if (isNaN(range.start)) return label
            return label + " · " + root.session.formatTime(range.start)
          }

          Rectangle {
            anchors.fill: parent
            radius: Style.space(3)
            color: hitMouse.containsMouse
              ? Style.hoverFillFor(root.foreground, Commons.Color.accent)
              : "transparent"
          }

          Column {
            id: lines
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Style.space(4)
            spacing: 0

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: hit.modelData.title || ""
              elide: Text.ElideRight
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: hit.whenText + (hit.modelData.calendarName ? " · " + hit.modelData.calendarName : "")
              elide: Text.ElideRight
              color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.68)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          MouseArea {
            id: hitMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chosen(hit.modelData)
          }
        }
      }

      Text {
        visible: root.hits.length === 0
        width: parent.width
        text: "No matching events"
        color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.6)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
