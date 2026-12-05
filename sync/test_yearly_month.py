"""A yearly day-of-month rule stays in the month it starts."""

import unittest
from datetime import timezone, timedelta

from omarchy_calendar_sync.ics import Ics

FEED = """BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//test//EN
BEGIN:VEVENT
UID:birthday@example.com
DTSTART;VALUE=DATE:20231005
DTEND;VALUE=DATE:20231006
RRULE:FREQ=YEARLY;INTERVAL=1;BYMONTHDAY=5
SUMMARY:October birthday
END:VEVENT
END:VCALENDAR
"""

URL = "https://calendar.google.com/calendar/ical/example/private-abc/basic.ics"
DUBAI = timezone(timedelta(hours=4))


class YearlyMonthTests(unittest.TestCase):
    def setUp(self):
        self.client = Ics(
            [{"url": URL, "name": "Birthdays"}],
            fetch=lambda _url: FEED.encode(),
            local_tz=DUBAI,
        )
        self.calendar_id = self.client.calendars()[0]["id"]

    def test_december_and_january_do_not_inherit_an_october_birthday(self):
        events = self.client.events(
            self.calendar_id,
            "2026-11-28T00:00:00+04:00",
            "2027-02-03T00:00:00+04:00",
        )
        self.assertEqual(events, [])

    def test_the_birthday_lands_on_the_next_october(self):
        events = self.client.events(
            self.calendar_id,
            "2027-10-01T00:00:00+04:00",
            "2027-10-31T00:00:00+04:00",
        )
        self.assertEqual([event["start"]["date"] for event in events], ["2027-10-05"])


if __name__ == "__main__":
    unittest.main()
