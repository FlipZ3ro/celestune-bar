import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

BorderSurface {
  id: root

  required property QtObject bar
  property var session: null
  property date shownDate: session ? session.viewDate : new Date()

  readonly property color fg: bar ? bar.foreground : Commons.Color.foreground
  readonly property string family: bar ? bar.fontFamily : Style.font.family
  readonly property string selectedKey: session ? session.selectedDayKey : ""
  readonly property bool settingsOpen: session ? session.settingsOpen : false

  function changeMonth(delta) {
    if (session) session.moveMonth(delta)
  }

  function resetToday() {
    if (session) session.resetToToday()
  }

  function selectDay(date) {
    if (session) session.selectDayFromUser(Model.keyForDate(date))
  }

  function dayTooltip(date) {
    if (!session) return ""
    var events = Model.eventsForDateKey(session.eventIndex, Model.keyForDate(date))
    if (!events || events.length === 0) return ""
    var lines = []
    var shown = Math.min(3, events.length)
    for (var i = 0; i < shown; i++)
      lines.push(Model.text(events[i].title) || "(No title)")
    if (events.length > 3) lines.push("+" + (events.length - 3))
    return lines.join("\n")
  }

  color: Style.normalFillFor(root.fg, Commons.Color.accent)
  borderSpec: Border.controlSpec("normal", root.fg, Commons.Color.accent)
  radius: Style.cornerRadius * 1.35

  Column {
    anchors.fill: parent
    anchors.margins: Style.space(14)
    spacing: Style.space(3)
    visible: !root.settingsOpen

    WheelHandler {
      onWheel: function(event) {
        if (event.angleDelta.y === 0) return
        root.changeMonth(event.angleDelta.y > 0 ? -1 : 1)
      }
    }

    Row {
      width: parent.width
      height: Style.space(30)

      Button {
        iconText: "󰅁"
        tooltipText: "Previous month"
        foreground: root.fg
        horizontalPadding: Style.spacing.controlPaddingY
        verticalPadding: Style.spacing.controlPaddingY
        onClicked: root.changeMonth(-1)
      }

      Item {
        width: parent.width - Style.space(96)
        height: parent.height

        Text {
          anchors.centerIn: parent
          text: Qt.formatDate(root.shownDate, "MMMM yyyy")
          color: Commons.Color.accent
          font.family: root.family
          font.pixelSize: Style.font.subtitle
          font.bold: true

          MouseArea {
            id: monthTitleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.resetToday()
          }

          PanelToolTip {
            visible: monthTitleMouse.containsMouse
            text: "Back to today"
            fontFamily: root.family
          }
        }
      }

      Button {
        iconText: "󰅂"
        tooltipText: "Next month"
        foreground: root.fg
        horizontalPadding: Style.spacing.controlPaddingY
        verticalPadding: Style.spacing.controlPaddingY
        onClicked: root.changeMonth(1)
      }

      Button {
        iconText: "󰒓"
        tooltipText: "Calendar settings"
        foreground: root.fg
        horizontalPadding: Style.spacing.controlPaddingY
        verticalPadding: Style.spacing.controlPaddingY
        onClicked: if (root.session) root.session.settingsOpen = !root.session.settingsOpen
      }
    }

    QQC.DayOfWeekRow {
      id: daysRow
      width: parent.width
      height: Style.space(24)
      locale: monthGrid.locale

      delegate: Text {
        required property var model
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: model.shortName.slice(0, 2).toUpperCase()
        color: model.day === 0 || model.day === 6
          ? Commons.Color.accent : Qt.darker(root.fg, 1.35)
        font.family: root.family
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }

    QQC.MonthGrid {
      id: monthGrid
      width: parent.width
      height: parent.height - Style.space(60)
      month: root.shownDate.getMonth()
      year: root.shownDate.getFullYear()
      locale: Qt.locale()
      spacing: Style.space(2)

      delegate: Item {
        id: dayCell
        required property var model

        readonly property string dayKey: Model.keyForDate(model.date)
        readonly property var dots: root.session ? root.session.dotsForDate(model.date) : []
        readonly property bool selected: root.selectedKey !== "" && dayKey === root.selectedKey
        readonly property bool hasDots: dots && dots.length > 0
        readonly property string tip: root.dayTooltip(model.date)

        implicitWidth: Style.space(48)
        implicitHeight: Style.space(32)
        opacity: model.month === monthGrid.month || model.today ? 1 : 0.32
        readonly property real markSide: Math.floor(Math.max(0, Math.min(
          width - Style.space(6), height - Style.space(10))))

        Item {
          id: mark
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.top: parent.top
          width: dayCell.markSide
          height: width

          Rectangle {
            anchors.fill: parent
            radius: 0
            antialiasing: false
            visible: dayCell.model.today || dayCell.selected || dayMouse.containsMouse
            color: dayCell.model.today
              ? Commons.Color.accent
              : (dayMouse.containsMouse
                  ? Style.hoverFillFor(root.fg, Commons.Color.accent)
                  : "transparent")
            border.width: dayCell.selected ? 1 : 0
            border.color: dayCell.model.today ? root.fg : Commons.Color.accent
          }
        }

        Text {
          anchors.centerIn: mark
          text: dayCell.model.date.getDate()
          color: dayCell.model.today ? Commons.Color.background
            : (dayCell.model.date.getDay() === 0 || dayCell.model.date.getDay() === 6
                ? Commons.Color.accent : root.fg)
          font.family: root.family
          font.pixelSize: Style.font.bodySmall
          font.bold: dayCell.model.today || dayCell.selected
        }

        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.top: mark.bottom
          anchors.topMargin: Style.space(2)
          spacing: Style.space(2)
          visible: dayCell.hasDots

          Repeater {
            model: dayCell.dots

            Rectangle {
              required property var modelData
              width: Style.space(3)
              height: width
              radius: width / 2
              color: modelData
              opacity: dayCell.model.month === monthGrid.month ? 0.9 : 0.4
            }
          }
        }

        MouseArea {
          id: dayMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.selectDay(dayCell.model.date)
        }

        PanelToolTip {
          visible: dayMouse.containsMouse && dayCell.tip !== ""
          text: dayCell.tip
          fontFamily: root.family
        }
      }
    }
  }
}
