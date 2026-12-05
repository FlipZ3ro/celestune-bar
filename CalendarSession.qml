import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model
import "QuickAddParser.js" as QuickAddParser
import "Strings.js" as Strings

// Calendar state for the Celestune dashboard. No KeyboardPanel: the dashboard
// owns layout. Event rows come from the bar widget's FileView.
Item {
  id: root

  width: 0
  height: 0
  visible: false

  required property var hostWidget
  required property var bar
  property var agenda: null

  readonly property var settings: hostWidget && hostWidget.settings ? hostWidget.settings : ({})
  readonly property bool opened: !!(hostWidget && hostWidget.opened)

  function setting(key, fallback) {
    if (hostWidget && typeof hostWidget.setting === "function")
      return hostWidget.setting(key, fallback)
    return fallback
  }

  readonly property string language: Strings.resolveLanguage(setting("language", "auto"), Qt.locale().name)
  readonly property var uiLocale: Qt.locale(Strings.localeName(language))
  readonly property var datePatterns: language === "pt"
    ? { hero: "d 'de' MMMM", long: "dddd, d 'de' MMMM", short: "ddd, d MMM", month: "MMMM 'de' yyyy" }
    : { hero: "MMMM d", long: "dddd, MMMM d", short: "ddd, MMM d", month: "MMMM yyyy" }

  function tr(key, args) {
    return Strings.tr(root.language, key, args)
  }

  function formatDate(date, style) {
    var text = root.uiLocale.toString(date, root.datePatterns[style])
    return style === "short" ? text.replace(/\./g, "") : text
  }

  function formatTime(ms) {
    return Qt.formatDateTime(new Date(ms), root.eventTimeFormat)
  }

  property date today: new Date()
  readonly property string todayKey: Model.keyForDate(today)
  property date nowTick: new Date()
  readonly property real nowMs: nowTick.getTime()

  property int viewYear: today.getFullYear()
  property int viewMonth: today.getMonth()
  readonly property date viewDate: new Date(viewYear, viewMonth, 1)

  readonly property int weekStart: Model.normalizedWeekStart(setting("weekStartDay", null), Qt.locale().firstDayOfWeek)
  readonly property var weekdays: Model.weekdayOrder(weekStart)
  readonly property bool showLunarDates: setting("showLunarDates", false) === true
  readonly property string lunarCalendar: String(setting("lunarCalendar", "vietnamese"))
  readonly property var weeks: Model.monthGrid(viewYear, viewMonth, weekStart, todayKey, eventIndex, showLunarDates, lunarCalendar)
  readonly property var weekdayLabels: weekdays.map(function(day) {
    return String(root.uiLocale.dayName(day, Locale.ShortFormat)).replace(/\.$/, "").toUpperCase()
  })

  readonly property var eventDoc: (hostWidget && hostWidget.eventDoc) || null
  readonly property bool eventVersionMismatch: !!hostWidget && hostWidget.eventVersionMismatch === true
  readonly property var eventIndex: Model.indexEventsByDate(Model.visibleEvents(
    eventDoc ? eventDoc.events : [], hiddenCalendars, {
      hideWorkingLocation: !showWorkingLocation,
      hideDeclined: hideDeclined
    }))

  readonly property int syncIntervalSeconds: 300
  readonly property string syncState: eventVersionMismatch
    ? "version"
    : Model.syncState(eventDoc, nowMs, syncIntervalSeconds)

  readonly property string setupCommand: Model.commandPathFromUrl(
    Qt.resolvedUrl("sync/setup"), Quickshell.env("HOME") || "")
  readonly property string writeSetupCommand: root.setupCommand + (root.caldavSource ? " --caldav" : " --write")
  readonly property string eventCommand: Model.localPathFromUrl(
    Qt.resolvedUrl("sync/omarchy-calendar-event"))

  readonly property var layout: Model.layoutFromSettings(root.settings)
  readonly property bool showWorkingLocation: setting("showWorkingLocation", false)
  readonly property bool hideDeclined: setting("hideDeclined", false)
  readonly property string eventTimeFormat: String(setting("eventTimeFormat", "HH:mm") || "HH:mm")

  property var hiddenCalendars: []
  readonly property var writableCalendars: (eventDoc && eventDoc.writableCalendars) || []
  readonly property bool canWrite: writableCalendars.length > 0
  readonly property bool caldavSource: Model.sourceBackend(eventDoc ? eventDoc.source : "") === "caldav"

  property bool agendaOpen: false
  property bool formOpen: false
  property var formInitial: null
  property bool writeBusy: false
  property string writeError: ""
  property string pendingPurpose: ""
  property string pendingToast: ""
  property var pendingDelete: null
  property string choiceMessage: ""
  property string choiceFirst: ""
  property string choiceSecond: ""
  property var choiceCallback: null

  property string selectedDayKey: todayKey
  readonly property bool selectedIsToday: selectedDayKey === todayKey
  readonly property var daySections: Model.daySections(
    Model.eventsForDateKey(eventIndex, selectedDayKey), nowMs, selectedIsToday)
  readonly property var dayItems: daySections.allDay.concat(daySections.timed)
  readonly property var upcomingDays: Model.upcomingDays(eventIndex, selectedDayKey, 5, 3).map(function(day) {
    var relative = Model.relativeDayLabel(day.key, root.todayKey, root.language)
    var date = root.formatDate(Model.dateFromKey(day.key, root.today), "short")
    return { key: day.key, rows: day.rows, more: day.more, all: day.all, label: relative !== "" ? relative + " · " + date : date }
  })
  readonly property string dayHeading: {
    var relative = Model.relativeDayLabel(root.selectedDayKey, root.todayKey, root.language)
    var date = root.formatDate(Model.dateFromKey(root.selectedDayKey, root.today), "long")
    return relative !== "" ? relative + " · " + date : date
  }

  property string selectedEventKey: ""
  property bool detailsOpen: false
  readonly property var selectedItem: {
    for (var i = 0; i < root.dayItems.length; i++)
      if (Model.eventIdentity(root.dayItems[i]) === root.selectedEventKey) return root.dayItems[i]
    return null
  }
  property bool settingsOpen: false
  readonly property bool inspectorOpen: !settingsOpen && (formOpen || (detailsOpen && selectedItem !== null))

  readonly property var nextUp: {
    if (!root.selectedIsToday) return null
    var timed = root.daySections.timed
    for (var i = 0; i < timed.length; i++)
      if (timed[i].phase !== "past" && !timed[i].done && !Model.isDeclined(timed[i])) return timed[i]
    return null
  }

  readonly property int snoozeMinutes: 5
  readonly property var recentlyFired: hostWidget && hostWidget.recentlyFired ? hostWidget.recentlyFired : ({})
  readonly property string snoozeText: tr("notify.snooze", [snoozeMinutes])
  readonly property bool selectedSnoozable: recentlyFired !== null && canSnooze(selectedItem)
  readonly property bool nextUpSnoozable: recentlyFired !== null && canSnooze(nextUp)

  function canSnooze(event) {
    return !!event && !!root.hostWidget && typeof root.hostWidget.canSnooze === "function"
      && root.hostWidget.canSnooze(event, root.nowMs)
  }

  function snooze(event) {
    if (event && root.hostWidget && typeof root.hostWidget.snooze === "function")
      root.hostWidget.snooze(event, root.snoozeMinutes)
  }

  readonly property string quickText: agenda ? String(agenda.quickText || "") : ""
  readonly property var quickParsed: QuickAddParser.parseQuickAdd(quickText, nowTick, language)
  readonly property var quickUnderstood: QuickAddParser.quickAddUnderstood(quickText, nowTick, language)
  readonly property var quickPreview: {
    var preview = QuickAddParser.quickAddPreview(quickText, nowTick, language, {
      day: function(key) {
        return key === root.todayKey ? root.tr("day.today") : root.formatDate(Model.dateFromKey(key, root.today), "short")
      },
      time: function(minutes) {
        var at = new Date(root.today)
        at.setHours(Math.floor(minutes / 60), minutes % 60, 0, 0)
        return root.formatTime(at.getTime())
      },
      span: function(minutes) { return Model.spanText(minutes, root.language) },
      days: function(count) { return Strings.trn(root.language, "quick.days", count) },
      ends: function(text) { return root.tr("quick.ends", [text]) },
      repeat: function(preset, key) {
        var options = Model.repeatOptions(key, root.language, false)
        for (var i = 0; i < options.length; i++)
          if (options[i].value === preset) return options[i].label
        return preset
      },
      allDay: function() { return root.tr("quick.allDay") }
    })
    if (!root.canWrite) {
      preview.opensForm = false
      if (preview.hint === "quick.hintGuest") preview.hint = ""
    }
    return preview
  }

  property string toastText: ""
  property bool toastError: false
  property bool setupCommandCopied: false
  property bool writeSetupCommandCopied: false

  readonly property color contentForeground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property int agendaWidth: Style.space(330)
  readonly property int inspectorWidth: Style.space(290)

  function toggleTimeFormat() {
    var next = root.eventTimeFormat.indexOf("AP") !== -1 ? "HH:mm" : "h:mm AP"
    persistSettings({ eventTimeFormat: next })
  }

  function showToast(text, isError) {
    root.toastText = text
    root.toastError = isError === true
    toastTimer.restart()
  }

  function dismissToast() {
    toastTimer.stop()
    root.toastText = ""
  }

  function adoptSettings() {
    var next = Model.hiddenCalendarIds(setting("hiddenCalendars", []))
    if (!Model.sameList(root.hiddenCalendars, next)) root.hiddenCalendars = next
  }

  function persistSettings(values) {
    var entry = { id: "celestune-bar", unit: setting("unit", "metric") }
    for (var existing in root.settings) if (existing !== "id") entry[existing] = root.settings[existing]
    if (!("unit" in entry) || entry.unit === undefined || entry.unit === "")
      entry.unit = "metric"
    for (var key in values) entry[key] = values[key]

    if (root.hostWidget && "settings" in root.hostWidget) root.hostWidget.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline("celestune-bar", entry)
  }

  function toggleCalendar(calendarId) {
    root.hiddenCalendars = Model.toggleHiddenCalendar(root.hiddenCalendars, calendarId)
    persistSettings({ hiddenCalendars: root.hiddenCalendars })
  }

  function setWeekStart(day) {
    var next = Model.normalizedWeekStart(day, root.weekStart)
    if (next === root.weekStart) return
    persistSettings({ weekStartDay: Model.weekStartSettingName(next) })
  }

  function toggleWeekStart() {
    setWeekStart(Model.toggledWeekStart(root.weekStart))
  }

  function copyText(text) {
    textCopier.text = String(text || "")
    textCopier.stdinEnabled = true
    textCopier.running = true
  }

  function copySetupCommand() {
    copyText(root.setupCommand)
    root.setupCommandCopied = true
    copiedReset.restart()
  }

  function copyWriteSetupCommand() {
    copyText(root.writeSetupCommand)
    root.writeSetupCommandCopied = true
    copiedReset.restart()
  }

  function copyLink(url) {
    var safe = Model.safeUrl(url)
    if (!safe) return
    copyText(safe)
    root.showToast(root.tr("toast.linkCopied"))
  }

  onSettingsChanged: root.adoptSettings()
  Component.onCompleted: root.adoptSettings()

  function refresh() {
    root.today = new Date()
    root.nowTick = root.today
    root.showMonthOf(root.todayKey)
  }

  function showMonthOf(key) {
    var date = Model.dateFromKey(key, root.today)
    root.viewYear = date.getFullYear()
    root.viewMonth = date.getMonth()
  }

  function goToToday() {
    root.selectDay(root.todayKey)
  }

  function moveMonth(delta) {
    var next = Model.stepMonth(viewYear, viewMonth, delta)
    root.viewYear = next.year
    root.viewMonth = next.month
  }

  function selectDay(key) {
    root.selectedDayKey = String(key)
    root.selectedEventKey = ""
    root.detailsOpen = false
    root.showMonthOf(key)
  }

  function selectDayFromUser(key) {
    var next = String(key)
    if (root.agendaOpen && root.selectedDayKey === next) {
      if (root.formOpen) return
      root.detailsOpen = false
      root.selectedEventKey = ""
      root.agendaOpen = false
      return
    }
    root.settingsOpen = false
    root.selectDay(next)
    root.agendaOpen = true
  }

  function resetToToday() {
    root.goToToday()
    root.agendaOpen = false
    root.detailsOpen = false
    if (root.formOpen) root.closeForm()
    root.settingsOpen = false
  }

  function selectEvent(item) {
    if (!item) return
    if (root.formOpen && !root.writeBusy) root.closeForm()
    if (item.dateKey !== root.selectedDayKey) root.selectDay(item.dateKey)
    root.selectedEventKey = Model.eventIdentity(item)
    root.detailsOpen = true
    root.agendaOpen = true
  }

  function backOut() {
    if (root.choiceMessage !== "") root.answerChoice(null)
    else if (root.pendingDelete !== null) root.pendingDelete = null
    else if (root.formOpen) root.closeForm()
    else if (root.detailsOpen && root.selectedItem) root.detailsOpen = false
    else if (root.selectedEventKey !== "") root.selectedEventKey = ""
    else if (root.settingsOpen) root.settingsOpen = false
    else if (root.agendaOpen) root.agendaOpen = false
    else if (root.hostWidget && root.hostWidget.close) root.hostWidget.close()
  }

  function openExternally(url) {
    var safe = Model.safeUrl(url)
    if (!safe) return
    Qt.openUrlExternally(safe)
  }

  function joinItem(item) {
    root.openExternally(Model.meetingJoinUrlFor(item))
  }

  function openEvent(item) {
    root.openExternally(Model.eventUrlFor(item))
  }

  function isEditable(item) {
    return !!item && Model.isWritable(item, root.writableCalendars)
      && !/todoist/i.test(String(item.calendarName || ""))
  }

  function submitQuickAdd(moreOptions) {
    var parsed = root.quickParsed
    if (moreOptions && root.canWrite) {
      if (parsed) root.openForm(QuickAddParser.quickAddForm(parsed, root.writableCalendars[0].id))
      else root.newEvent()
      if (root.agenda && root.agenda.clearQuickAdd) root.agenda.clearQuickAdd()
      return
    }
    if (!parsed) {
      if (root.quickText.trim() !== "") root.showToast(root.tr("quick.needsTitle"))
      return
    }
    if (!root.canWrite && root.caldavSource) {
      root.showToast(root.tr("toast.writeOff"))
      return
    }
    if (!root.canWrite) {
      Qt.openUrlExternally(Model.safeUrl(QuickAddParser.googleTemplateUrl(parsed)))
      root.showToast(root.tr("toast.openedInGoogle"))
      if (root.agenda && root.agenda.clearQuickAdd) root.agenda.clearQuickAdd()
      return
    }
    if (parsed.guests.length > 0) {
      root.openForm(QuickAddParser.quickAddForm(parsed, root.writableCalendars[0].id))
      if (root.agenda && root.agenda.clearQuickAdd) root.agenda.clearQuickAdd()
      return
    }
    if (root.writeBusy) return
    root.pendingToast = root.tr("toast.created", [parsed.title])
    root.runEvent({
      action: "create",
      scope: "this",
      sendUpdates: "none",
      event: QuickAddParser.quickAddForm(parsed, root.writableCalendars[0].id)
    }, "save")
    if (root.agenda && root.agenda.clearQuickAdd) root.agenda.clearQuickAdd()
    root.selectDayFromUser(parsed.dateKey)
  }

  function openForm(form) {
    if (!root.canWrite || !form) return
    root.settingsOpen = false
    root.writeError = ""
    root.formInitial = form
    root.formOpen = true
    root.agendaOpen = true
  }

  function newEvent() {
    if (!root.canWrite) return
    root.openForm(Model.newEventForm(
      root.selectedDayKey,
      Model.defaultFormTimes(root.selectedDayKey, root.nowTick),
      root.writableCalendars[0].id))
  }

  function closeForm() {
    root.formOpen = false
    root.formInitial = null
    root.writeError = ""
  }

  function editEvent(row) {
    root.runEvent({ action: "get", calendarId: row.calendarId, eventId: row.id }, "edit")
  }

  function deleteEvent(row) {
    root.runEvent({ action: "get", calendarId: row.calendarId, eventId: row.id }, "delete")
  }

  function ask(message, firstText, secondText, callback) {
    root.choiceMessage = message
    root.choiceFirst = firstText
    root.choiceSecond = secondText
    root.choiceCallback = callback
  }

  function answerChoice(answer) {
    var callback = root.choiceCallback
    root.choiceMessage = ""
    root.choiceCallback = null
    if (callback && answer) callback(answer)
  }

  function saveForm(form) {
    var initial = root.formInitial || {}
    var choice = { scope: "this", sendUpdates: "none" }
    var series = String(form.recurringEventId || "") !== ""
    if (series && form.repeat !== initial.repeat) choice.scope = "all"
    var askScope = series && form.repeat === initial.repeat
    var creating = String(form.eventId || "") === ""

    function run() {
      root.pendingToast = creating
        ? root.tr("toast.created", [form.title || root.tr("common.noTitle")])
        : root.tr("toast.saved")
      root.runEvent({
        action: creating ? "create" : "update",
        scope: choice.scope,
        sendUpdates: choice.sendUpdates,
        event: form
      }, "save")
    }

    function askInvitations() {
      if (Model.otherGuests(form).length === 0) return run()
      root.ask(root.tr("ask.sendInvites"), root.tr("ask.send"), root.tr("ask.dontSend"),
        function(answer) { choice.sendUpdates = answer === "first" ? "all" : "none"; run() })
    }

    if (askScope)
      root.ask(root.tr("ask.editRecurring"), root.tr("ask.thisEvent"), root.tr("ask.allEvents"),
        function(answer) { choice.scope = answer === "first" ? "this" : "all"; askInvitations() })
    else
      askInvitations()
  }

  function startDelete(form) {
    var choice = { scope: "this", sendUpdates: "none" }
    var series = String(form.recurringEventId || "") !== ""
    var guests = Model.otherGuests(form).length > 0

    function run() {
      root.pendingToast = root.tr("toast.deleted", [form.title || root.tr("common.noTitle")])
      root.runEvent({
        action: "delete",
        calendarId: form.calendarId,
        eventId: form.eventId,
        recurringEventId: form.recurringEventId || "",
        scope: choice.scope,
        sendUpdates: choice.sendUpdates
      }, "remove")
    }

    function askCancellations() {
      if (!guests) return run()
      root.ask(root.tr("ask.sendCancellations"), root.tr("ask.send"), root.tr("ask.dontSend"),
        function(answer) { choice.sendUpdates = answer === "first" ? "all" : "none"; run() })
    }

    if (series)
      root.ask(root.tr("ask.deleteRecurring"), root.tr("ask.thisEvent"), root.tr("ask.allEvents"),
        function(answer) { choice.scope = answer === "first" ? "this" : "all"; askCancellations() })
    else if (guests)
      askCancellations()
    else
      root.pendingDelete = { form: form, run: run }
  }

  function runEvent(request, purpose) {
    if (root.writeBusy) return
    root.writeBusy = true
    root.writeError = ""
    root.pendingPurpose = purpose
    writeProcess.request = JSON.stringify(request)
    writeProcess.stdinEnabled = true
    writeProcess.command = [root.eventCommand]
    writeProcess.running = true
    writeTimeout.restart()
  }

  function failWrite(message) {
    root.writeError = message
    root.pendingToast = ""
    if (!root.formOpen) root.showToast(root.tr("toast.error", [message]), true)
  }

  function onWriteReply(text) {
    if (!root.writeBusy) return
    writeTimeout.stop()
    root.writeBusy = false
    root.pendingDelete = null
    var purpose = root.pendingPurpose
    root.pendingPurpose = ""
    var reply = Model.parseWriteReply(text, root.language)
    if (!reply.ok) {
      root.failWrite(reply.error)
      return
    }
    if (purpose === "edit") {
      root.openForm(reply.event)
      return
    }
    if (purpose === "delete") {
      root.startDelete(reply.event)
      return
    }
    if (root.pendingToast !== "") root.showToast(root.pendingToast)
    root.pendingToast = ""
    if (root.formOpen) root.closeForm()
  }

  function whenText(item) {
    if (!item) return ""
    var range = Model.timeRange(item)
    if (isNaN(range.start)) return ""
    var start = new Date(range.start)
    if (item.allDay) {
      var last = new Date(Math.max(range.start, range.end - 86400000))
      var label = root.formatDate(start, "long")
      if (Model.keyForDate(last) !== Model.keyForDate(start)) label += " – " + root.formatDate(last, "long")
      return label + " · " + root.tr("insp.allDay")
    }
    var end = new Date(range.end)
    var minutes = Math.round((range.end - range.start) / 60000)
    if (Model.keyForDate(end) !== Model.keyForDate(start))
      return root.formatDate(start, "long") + " " + root.formatTime(range.start)
        + " – " + root.formatDate(end, "long") + " " + root.formatTime(range.end)
    return root.formatDate(start, "long") + " · " + root.formatTime(range.start) + "–" + root.formatTime(range.end)
      + " (" + Model.spanText(minutes, root.language) + ")"
  }

  function dotsForDate(date) {
    return Model.eventColors(root.eventIndex, Model.keyForDate(date), 3)
  }

  function keyForDate(date) {
    return Model.keyForDate(date)
  }

  Process {
    id: textCopier
    property string text: ""
    command: ["wl-copy"]
    onStarted: {
      write(textCopier.text)
      textCopier.stdinEnabled = false
    }
  }

  Timer {
    id: copiedReset
    interval: 2000
    onTriggered: {
      root.setupCommandCopied = false
      root.writeSetupCommandCopied = false
    }
  }

  Timer {
    id: toastTimer
    interval: 5000
    onTriggered: root.toastText = ""
  }

  Process {
    id: writeProcess
    property string request: ""
    onStarted: {
      write(writeProcess.request)
      writeProcess.stdinEnabled = false
    }
    stdout: StdioCollector {
      id: writeOutput
      waitForEnd: true
      onStreamFinished: root.onWriteReply(text)
    }
    onExited: writeExitGrace.restart()
  }

  Timer {
    id: writeExitGrace
    interval: 500
    onTriggered: root.onWriteReply(writeOutput.text)
  }

  Timer {
    id: writeTimeout
    interval: 60000
    onTriggered: {
      if (!root.writeBusy) return
      writeProcess.running = false
      root.writeBusy = false
      root.pendingPurpose = ""
      root.pendingDelete = null
      root.failWrite(root.tr("error.timeout"))
    }
  }

  SystemClock {
    id: clock
    enabled: root.opened
    precision: SystemClock.Minutes
    onDateChanged: {
      root.nowTick = clock.date
      if (Model.keyForDate(clock.date) === String(root.todayKey)) return
      var followToday = root.selectedDayKey === root.todayKey
      root.today = clock.date
      if (followToday) root.goToToday()
    }
  }
}
