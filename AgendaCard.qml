import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

BorderSurface {
  id: root

  required property var session

  readonly property var layout: session ? session.layout : ({})
  property alias quickText: agenda.quickText

  function clearQuickAdd() {
    agenda.clearQuickAdd()
  }

  function showNow() {
    agenda.showNow()
  }

  color: Style.normalFillFor(session.contentForeground, Commons.Color.accent)
  borderSpec: Border.controlSpec("normal", session.contentForeground, Commons.Color.accent)
  radius: Style.cornerRadius * 1.35

  Behavior on opacity {
    NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
  }

  AgendaColumn {
    id: agenda
    anchors.fill: parent
    anchors.margins: Style.space(14)
    foreground: root.session.contentForeground
    fontFamily: root.session.contentFontFamily
    language: root.session.language
    timeFormat: root.session.eventTimeFormat
    nowMs: root.session.nowMs
    todayKey: root.session.todayKey
    isToday: root.session.selectedIsToday
    canWrite: root.session.canWrite
    busy: root.session.writeBusy && !root.session.formOpen
    showQuickAdd: root.layout.showQuickAdd !== false
    showNextUp: root.layout.showNextUp !== false
    showNowProgress: root.layout.showNowProgress !== false
    showUpcomingDays: root.layout.showUpcomingDays !== false
    dayHeading: root.session.dayHeading
    lunarDateText: root.session.showLunarDates
      ? Model.lunarDateText(root.session.selectedDayKey, root.session.language, root.session.lunarCalendar)
      : ""
    daySummary: Model.daySummary(root.session.daySections, root.session.language)
    sections: root.session.daySections
    upcoming: root.session.upcomingDays
    nextUp: root.session.nextUp
    selectedKey: root.session.selectedEventKey
    selectedSnoozable: root.session.selectedSnoozable
    nextUpSnoozable: root.session.nextUpSnoozable
    snoozeText: root.session.snoozeText
    syncState: root.session.syncState
    setupCommand: root.session.setupCommand
    setupCommandCopied: root.session.setupCommandCopied
    quickPreview: root.session.quickPreview
    quickCalendarName: root.session.canWrite && root.session.writableCalendars.length > 0
      ? root.session.writableCalendars[0].name : ""
    quickUnderstood: root.session.quickUnderstood
    eventIndex: root.session.eventIndex
    session: root.session
    toastText: root.session.toastText
    toastError: root.session.toastError
    onItemSelected: function(item) { root.session.selectEvent(item) }
    onJoinRequested: function(item) { root.session.joinItem(item) }
    onSnoozeRequested: function(item) { root.session.snooze(item) }
    onDaySelected: function(key) { root.session.selectDayFromUser(key) }
    onQuickSubmitted: function(moreOptions) { root.session.submitQuickAdd(moreOptions) }
    onNewEventRequested: root.session.newEvent()
    onSetupCopyRequested: root.session.copySetupCommand()
    onToastDismissed: root.session.dismissToast()
  }
}
