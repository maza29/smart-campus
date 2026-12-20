import io
import json
import re
from pathlib import Path
from urllib.parse import urljoin

import pdfplumber
import requests
from bs4 import BeautifulSoup

BASE_URL = "https://old.vyatsu.ru/studentu-1/spravochnaya-informatsiya/raspisanie-zanyatiy-dlya-studentov.html"
USERS_PATH = Path("assets/mock_data/users.json")
OUTPUT_PATH = Path("assets/mock_data/schedules.json")

DAY_MAP = {
    "понедельник": "Пн",
    "вторник": "Вт",
    "среда": "Ср",
    "четверг": "Чт",
    "пятница": "Пт",
    "суббота": "Сб",
}

LESSON_TYPES = [
    ("Лекция", "Лекция"),
    ("Практическое занятие", "Практика"),
    ("Лабораторная работа", "Лабораторная"),
    ("Лабораторная", "Лабораторная"),
    ("Практика", "Практика"),
]


def load_target_groups() -> list[str]:
    users = json.loads(USERS_PATH.read_text(encoding="utf-8"))
    return sorted({u["groupName"] for u in users if u.get("groupName")})


def find_pdf_links(session: requests.Session, groups: list[str]) -> dict[str, str]:
    """Ищет ссылки на PDF-расписания для нужных групп на страницах факультетов ВятГУ."""
    resp = session.get(BASE_URL, timeout=20)
    resp.raise_for_status()
    soup = BeautifulSoup(resp.text, "html.parser")

    faculty_links = []
    for a in soup.find_all("a", href=True):
        href = a["href"]
        if "raspisanie" in href.lower() or "list_groups" in href.lower() or "fakultet" in href.lower():
            faculty_links.append(urljoin(BASE_URL, href))

    found: dict[str, str] = {}
    remaining = set(groups)

    for url in [BASE_URL] + list(dict.fromkeys(faculty_links)):
        if not remaining:
            break
        try:
            page = session.get(url, timeout=15)
            page.raise_for_status()
        except Exception:
            continue

        page_soup = BeautifulSoup(page.text, "html.parser")
        for a in page_soup.find_all("a", href=True):
            text = a.get_text(" ", strip=True)
            href = a["href"]
            for grp in list(remaining):
                if grp in text and ".pdf" in href.lower():
                    found[grp] = urljoin(url, href)
                    remaining.remove(grp)
    return found


def parse_cell_text(raw: str, group_name: str, day_code: str, idx: int, time_range: str) -> dict:
    clean = re.sub(r"\s+", " ", raw).strip()

    # Ищем аудиторию вида 1-237, 2-209, 9-101 в конце строки
    room_match = re.search(r"(\d+)\s*-\s*(\d+[а-яА-Яa-zA-Z]?)$", clean)
    if room_match:
        building = f"Корпус {room_match.group(1)}"
        room = f"ауд. {room_match.group(1)}-{room_match.group(2)}"
        clean = clean[: room_match.start()].strip()
    else:
        building = "ВятГУ"
        room = "уточнить"

    # Ищем ФИО преподавателя (Фамилия И.О.)
    teacher_match = re.search(r"([А-ЯЁ][а-яё\-]+\s+[А-ЯЁ]\.[А-ЯЁ]\.)$", clean)
    if teacher_match:
        teacher = teacher_match.group(1)
        clean = clean[: teacher_match.start()].strip()
    else:
        teacher = "Преподаватель не указан"

    # Ищем тип занятия
    lesson_type = "Занятие"
    for raw_type, short_type in LESSON_TYPES:
        if raw_type.lower() in clean.lower():
            lesson_type = short_type
            clean = re.sub(re.escape(raw_type), "", clean, flags=re.IGNORECASE).strip()
            break

    subject = clean.strip(" ,.-") or "Занятие"
    return {
        "id": f"{group_name}-{day_code}-{idx}",
        "timeRange": time_range.replace("-", " – "),
        "subject": subject,
        "lessonType": lesson_type,
        "building": building,
        "room": room,
        "teacher": teacher,
    }


def parse_pdf_schedule(pdf_bytes: bytes, group_name: str) -> dict[str, list[dict]]:
    week: dict[str, list[dict]] = {d: [] for d in ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб"]}
    current_day: str | None = None
    seen_days: set[str] = set()

    with pdfplumber.open(io.BytesIO(pdf_bytes)) as pdf:
        for page in pdf.pages:
            tables = page.extract_tables() or []
            for table in tables:
                for row in table:
                    if not row or len(row) < 3:
                        continue
                    day_cell = (row[0] or "").lower()
                    time_cell = (row[1] or "").strip()
                    info_cell = (row[2] or "").strip()

                    for ru_day, code in DAY_MAP.items():
                        if ru_day in day_cell:
                            # Берём первую неделю из PDF, чтобы не дублировать дни
                            if code in seen_days and current_day != code:
                                return week
                            current_day = code
                            seen_days.add(code)
                            break

                    if current_day and re.match(r"\d{2}:\d{2}\s*-\s*\d{2}:\d{2}", time_cell) and info_cell:
                        idx = len(week[current_day]) + 1
                        week[current_day].append(
                            parse_cell_text(info_cell, group_name, current_day, idx, time_cell)
                        )
    return week


def main() -> None:
    session = requests.Session()
    session.headers.update({"User-Agent": "SmartCampus-MVP-Parser/1.0"})

    groups = load_target_groups()
    existing = json.loads(OUTPUT_PATH.read_text(encoding="utf-8")) if OUTPUT_PATH.exists() else {}
    pdf_links = find_pdf_links(session, groups)

    for grp in groups:
        pdf_url = pdf_links.get(grp)
        if not pdf_url:
            print(f"[WARN] PDF для группы {grp} не найден")
            continue
        print(f"[INFO] Загружаю {grp}: {pdf_url}")
        pdf_resp = session.get(pdf_url, timeout=20)
        pdf_resp.raise_for_status()
        existing[grp] = parse_pdf_schedule(pdf_resp.content, grp)

    OUTPUT_PATH.write_text(json.dumps(existing, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[OK] Сохранено в {OUTPUT_PATH}")


if __name__ == "__main__":
    main()