import QtQuick
import qs.Commons
import qs.Ui

Item {
  id: root

  required property QtObject bar
  required property var hostWidget
  property var weather: null
  property var mediaService: null
  property date now: new Date()

  readonly property int baseWidth: Style.space(760)
  readonly property int gap: Style.space(12)
  readonly property int agendaSlide: session.agendaOpen ? session.agendaWidth + gap : 0
  readonly property int inspectorSlide: session.inspectorOpen ? session.inspectorWidth + gap : 0

  implicitWidth: baseWidth + agendaSlide + inspectorSlide
  implicitHeight: Style.space(420)

  focus: true
  Keys.onPressed: function(event) {
    if (event.key === Qt.Key_Escape) {
      session.backOut()
      event.accepted = true
    }
  }

  Connections {
    target: root.hostWidget
    function onOpenedChanged() {
      if (root.hostWidget.opened) {
        session.refresh()
        root.forceActiveFocus()
      } else {
        session.resetToToday()
      }
    }
  }

  Connections {
    target: session
    function onAgendaOpenChanged() {
      if (session.agendaOpen)
        Qt.callLater(function() { agendaCard.showNow() })
    }
  }

  CalendarSession {
    id: session
    hostWidget: root.hostWidget
    bar: root.bar
    agenda: agendaCard
  }

  Row {
    anchors.fill: parent
    spacing: 0

    Column {
      width: parent.width - mediaSlot.width - agendaSlot.width - inspectorSlot.width
      height: parent.height
      spacing: root.gap

      SettingsCard {
        visible: session.settingsOpen
        width: parent.width
        height: parent.height
        session: session
      }

      WeatherCard {
        visible: !session.settingsOpen
        width: parent.width
        height: Style.space(132)
        bar: root.bar
        weather: root.weather
        now: root.now
      }

      CalendarCard {
        visible: !session.settingsOpen
        width: parent.width
        height: parent.height - Style.space(144)
        bar: root.bar
        session: session
      }
    }

    Item {
      id: agendaSlot
      width: session.agendaOpen ? root.gap + session.agendaWidth : 0
      height: parent.height
      clip: true

      AgendaCard {
        id: agendaCard
        x: root.gap
        width: session.agendaWidth
        height: parent.height
        session: session
        opacity: session.agendaOpen ? 1 : 0
      }
    }

    Item {
      id: inspectorSlot
      width: session.inspectorOpen ? root.gap + session.inspectorWidth : 0
      height: parent.height
      clip: true

      InspectorCard {
        x: root.gap
        width: session.inspectorWidth
        height: parent.height
        session: session
        opacity: session.inspectorOpen ? 1 : 0
      }
    }

    Item {
      id: mediaSlot
      width: root.gap + Style.space(270)
      height: parent.height

      MediaCard {
        id: mediaCard
        x: root.gap
        width: Style.space(270)
        height: parent.height
        bar: root.bar
        mediaService: root.mediaService
      }
    }
  }

  ConfirmDialog {
    anchors.fill: parent
    opened: session.pendingDelete !== null
    message: session.pendingDelete
      ? session.tr("confirm.deleteMessage", [session.pendingDelete.form.title || session.tr("common.noTitle")])
      : ""
    confirmText: session.tr("confirm.delete")
    cancelText: session.tr("common.cancel")
    fontFamily: session.contentFontFamily
    onConfirmed: session.pendingDelete.run()
    onCanceled: session.pendingDelete = null
  }

  ChoiceDialog {
    anchors.fill: parent
    opened: session.choiceMessage !== ""
    message: session.choiceMessage
    firstText: session.choiceFirst
    secondText: session.choiceSecond
    fontFamily: session.contentFontFamily
    language: session.language
    onFirst: session.answerChoice("first")
    onSecond: session.answerChoice("second")
    onCanceled: session.answerChoice(null)
  }
}
