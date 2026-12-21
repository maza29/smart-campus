import unittest
from datetime import date
from unittest.mock import Mock, patch

from scripts import parse_vyatsu as parser


class ScheduleTests(unittest.TestCase):
    def test_select_current_period_and_fallback(self):
        session = Mock()
        session.get.return_value.text = """
        <div>GROUP</div><div class="listPeriod">
        <a href="new.pdf">с 04 01 2027 по 17 01 2027</a>
        <a href="current.pdf">с 21 12 2026 по 03 01 2027</a></div>
        """
        with patch.object(parser, "date", wraps=date) as clock:
            clock.today.return_value = date(2026, 12, 28)
            url, start = parser.find_pdf_links(session, ["GROUP"])["GROUP"]
            self.assertTrue(url.endswith("current.pdf"))
            self.assertEqual(start, date(2026, 12, 21))
            clock.today.return_value = date(2027, 2, 1)
            url, _ = parser.find_pdf_links(session, ["GROUP"])["GROUP"]
            self.assertTrue(url.endswith("new.pdf"))

    def test_select_week(self):
        rows = [
            ["понедельник", "08:00-09:30", "Первая"],
            ["вторник", "08:00-09:30", "Первая"],
            ["понедельник", "08:00-09:30", "Вторая"],
            ["вторник", "08:00-09:30", "Вторая"],
        ]
        with patch.object(parser.pdfplumber, "open") as opened:
            page = Mock()
            page.extract_tables.return_value = [rows]
            opened.return_value.__enter__.return_value.pages = [page]
            for index, subject in enumerate(["Первая", "Вторая"]):
                week = parser.parse_pdf_schedule(b"", "GROUP", index)
                self.assertEqual(week["Пн"][0]["subject"], subject)
                self.assertEqual(len(week["Вт"]), 1)


if __name__ == "__main__":
    unittest.main()
