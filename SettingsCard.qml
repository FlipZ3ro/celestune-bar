import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

BorderSurface {
  id: root

  required property var session

  readonly property var calendars: Model.calendarsInDocument(session.eventDoc)
  readonly property var counts: Model.calendarEventCounts(session.eventDoc)

  color: Style.normalFillFor(session.contentForeground, Commons.Color.accent)
  borderSpec: Border.controlSpec("normal", session.contentForeground, Commons.Color.accent)
  radius: Style.cornerRadius * 1.35

  Column {
    id: column
    anchors.fill: parent
    anchors.margins: Style.space(14)
    spacing: Style.space(10)

    Row {
      width: parent.width
      height: Style.space(30)
      spacing: Style.space(8)

      Button {
        iconText: "󰅁"
        foreground: root.session.contentForeground
        horizontalPadding: Style.spacing.controlPaddingY
        verticalPadding: Style.spacing.controlPaddingY
        onClicked: root.session.settingsOpen = false
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "Calendar"
        color: Commons.Color.accent
        font.family: root.session.contentFontFamily
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
    }

    Flickable {
      width: parent.width
      height: parent.height - Style.space(40)
      contentWidth: width
      contentHeight: body.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: body
        width: parent.width
        spacing: Style.space(8)

        Text {
          text: "CALENDARS"
          color: Commons.Color.accent
          font.family: root.session.contentFontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 1.2
        }

        Repeater {
          model: root.calendars

          ToggleRow {
            required property var modelData
            foreground: root.session.contentForeground
            fontFamily: root.session.contentFontFamily
            label: modelData.name
            swatch: modelData.color
            note: String(root.counts[modelData.id] || 0)
            checked: !Model.isCalendarHidden(root.session.hiddenCalendars, modelData.id)
            onActivated: root.session.toggleCalendar(modelData.id)
          }
        }

        Text {
          visible: root.calendars.length === 0
          width: parent.width
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          text: root.session.syncState === "missing"
            ? root.session.tr("sync.missingPanel", [root.session.setupCommand])
            : "No calendars in the last sync."
          color: Qt.darker(root.session.contentForeground, 1.4)
          font.family: root.session.contentFontFamily
          font.pixelSize: Style.font.caption
        }

        Rectangle {
          width: parent.width
          height: 1
          color: Qt.rgba(root.session.contentForeground.r,
            root.session.contentForeground.g, root.session.contentForeground.b, 0.12)
        }

        Text {
          text: "GENERAL"
          color: Commons.Color.accent
          font.family: root.session.contentFontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 1.2
        }

        ToggleRow {
          foreground: root.session.contentForeground
          fontFamily: root.session.contentFontFamily
          label: root.session.eventTimeFormat.indexOf("AP") !== -1 ? "12-hour times" : "24-hour times"
          hint: "Agenda, next up, and event details use this clock."
          checked: root.session.eventTimeFormat.indexOf("AP") !== -1
          onActivated: root.session.toggleTimeFormat()
        }

        ToggleRow {
          foreground: root.session.contentForeground
          fontFamily: root.session.contentFontFamily
          label: "Week starts Monday"
          hint: "The other click on the month still works from the grid."
          checked: root.session.weekStart === 1
          onActivated: root.session.toggleWeekStart()
        }

        ToggleRow {
          foreground: root.session.contentForeground
          fontFamily: root.session.contentFontFamily
          label: "Lunar dates"
          hint: "Vietnamese, Chinese or Korean rules, 1976–2050."
          checked: root.session.showLunarDates
          onActivated: root.session.persistSettings({ showLunarDates: !root.session.showLunarDates })
        }

        ToggleRow {
          foreground: root.session.contentForeground
          fontFamily: root.session.contentFontFamily
          label: "Show declined"
          hint: "Invitations you said no to stay struck through when shown."
          checked: !root.session.hideDeclined
          onActivated: root.session.persistSettings({ hideDeclined: !root.session.hideDeclined })
        }

        ToggleRow {
          foreground: root.session.contentForeground
          fontFamily: root.session.contentFontFamily
          label: "Working locations"
          hint: "Google’s work-from-home markers. Hidden by default."
          checked: root.session.showWorkingLocation
          onActivated: root.session.persistSettings({ showWorkingLocation: !root.session.showWorkingLocation })
        }

        ToggleRow {
          foreground: root.session.contentForeground
          fontFamily: root.session.contentFontFamily
          label: "Desktop reminders"
          hint: "Notify at each event’s reminder times."
          checked: root.session.setting("reminders", true) !== false
          onActivated: root.session.persistSettings({
            reminders: root.session.setting("reminders", true) === false
          })
        }

        Text {
          width: parent.width
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: Qt.darker(root.session.contentForeground, 1.4)
          font.family: root.session.contentFontFamily
          font.pixelSize: Style.font.caption
          text: {
            if (root.session.syncState === "missing")
              return root.session.tr("sync.missingPanel", [root.session.setupCommand])
            if (root.session.syncState === "stale")
              return root.session.tr("sync.stalePanel")
            if (root.session.syncState === "version")
              return root.session.tr("sync.versionPanel")
            var doc = root.session.eventDoc
            var count = doc && doc.events ? doc.events.length : 0
            return count + " events · " + String((doc && doc.source) || "")
          }
        }
      }
    }
  }
}
