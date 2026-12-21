"""Small SmartCampus API: SQLite storage, auth, coworking bookings and schedule links."""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import re
import secrets
import sqlite3
import urllib.request
from datetime import datetime, timedelta, timezone
from html.parser import HTMLParser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse

ROOT = Path(__file__).resolve().parent
DB_PATH = Path(os.environ.get("SMARTCAMPUS_DB", ROOT / "smartcampus.sqlite3"))
HOST = os.environ.get("SMARTCAMPUS_HOST", "0.0.0.0")
PORT = int(os.environ.get("SMARTCAMPUS_PORT", "8080"))
SCHEDULE_PAGE = "https://old.vyatsu.ru/studentu-1/spravochnaya-informatsiya/raspisanie-zanyatiy-dlya-studentov.html"
GROUP_RE = re.compile(r"[А-ЯЁA-Z]{1,5}[бБbB]?[-–]?[А-ЯЁA-Z0-9]{2,}(?:[-–][А-ЯЁA-Z0-9]+){0,3}")
DATE_RE = re.compile(r"\d{1,2}[.\s]\d{1,2}[.\s]\d{4}")


def db():
    connection = sqlite3.connect(DB_PATH, timeout=15)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys=ON")
    return connection


def initialize():
    with db() as con:
        con.executescript("""
        CREATE TABLE IF NOT EXISTS users (
          id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE, full_name TEXT NOT NULL,
          group_name TEXT NOT NULL DEFAULT '', password_salt TEXT NOT NULL,
          password_hash TEXT NOT NULL, created_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS sessions (
          token_hash TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
          expires_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS bookings (
          id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id), building TEXT NOT NULL,
          room TEXT NOT NULL, starts_at TEXT NOT NULL, ends_at TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'active', created_at TEXT NOT NULL,
          UNIQUE(building, room, starts_at)
        );
        CREATE INDEX IF NOT EXISTS idx_bookings_user ON bookings(user_id, starts_at);
        """)
        # Demo profiles from the existing mock app are imported into SQLite once.
        # The app still accepts new registrations through POST /api/register.
        demo_file = ROOT.parent / "assets" / "mock_data" / "users.json"
        if demo_file.exists():
            for user in json.loads(demo_file.read_text(encoding="utf-8")):
                salt = secrets.token_bytes(16)
                con.execute("""INSERT OR IGNORE INTO users
                    (id,email,full_name,group_name,password_salt,password_hash,created_at)
                    VALUES (?,?,?,?,?,?,?)""", (user["id"], user["email"].lower(), user["fullName"],
                    user["groupName"], salt.hex(), password_digest(user["password"], salt).hex(), now_iso()))


def now_iso():
    return datetime.now(timezone.utc).isoformat()


def password_digest(password: str, salt: bytes) -> bytes:
    return hashlib.pbkdf2_hmac("sha256", password.encode(), salt, 180_000)


class SchedulePageParser(HTMLParser):
    """Associates official weekly PDF links with the most recently seen group label."""
    def __init__(self):
        super().__init__()
        self.group = ""
        self.in_link = False
        self.link_href = ""
        self.link_text = []
        self.links = []

    def handle_starttag(self, tag, attrs):
        if tag.lower() == "a":
            self.in_link = True
            self.link_href = dict(attrs).get("href", "")
            self.link_text = []

    def handle_data(self, data):
        clean = " ".join(data.split())
        if not clean:
            return
        if self.in_link:
            self.link_text.append(clean)
        else:
            match = GROUP_RE.search(clean)
            if match:
                self.group = match.group(0)

    def handle_endtag(self, tag):
        if tag.lower() == "a" and self.in_link:
            label = " ".join(self.link_text).strip()
            if self.link_href and DATE_RE.search(label):
                href = self.link_href
                if href.startswith("/"):
                    href = "https://old.vyatsu.ru" + href
                elif href.startswith("http://"):
                    href = "https://" + href[len("http://"):]
                self.links.append({"group": self.group, "week": label, "url": href})
            self.in_link = False


def schedule_groups():
    request = urllib.request.Request(SCHEDULE_PAGE, headers={"User-Agent": "SmartCampus/1.0"})
    with urllib.request.urlopen(request, timeout=20) as response:
        page = response.read().decode("utf-8", errors="replace")
    parser = SchedulePageParser()
    parser.feed(page)
    grouped = {}
    for link in parser.links:
        if link["group"]:
            grouped.setdefault(link["group"], []).append(link)
    return grouped


def find_overlap(con, building, room, start, end):
    return con.execute("""SELECT id,user_id,starts_at FROM bookings
        WHERE building=? AND room=? AND status='active'
        AND julianday(starts_at)<julianday(?) AND julianday(ends_at)>julianday(?)
        ORDER BY CASE WHEN julianday(starts_at)=julianday(?) THEN 0 ELSE 1 END
        LIMIT 1""", (building, room, end.isoformat(), start.isoformat(),
        start.isoformat())).fetchone()


def reserve(user_id, building, room, start, end):
    booking_id = "b-" + secrets.token_hex(10)
    with db() as con:
        # Serialize the conflict check and insert across concurrent requests.
        con.execute("BEGIN IMMEDIATE")
        if find_overlap(con, building, room, start, end):
            raise sqlite3.IntegrityError("Overlapping reservation")
        # Legacy schema has a unique constraint even on cancelled rows.
        con.execute("""DELETE FROM bookings WHERE building=? AND room=?
            AND starts_at=? AND status='cancelled'""",
            (building, room, start.isoformat()))
        con.execute("INSERT INTO bookings VALUES (?,?,?,?,?,?,?,?)",
            (booking_id, user_id, building, room, start.isoformat(),
             end.isoformat(), "active", now_iso()))
    return booking_id


def validate_interval(building, room, start, end):
    if (not building or not room or start.utcoffset() is None
            or end.utcoffset() is None or end <= start
            or start <= datetime.now(timezone.utc)):
        raise ValueError("Invalid booking interval")


class Handler(BaseHTTPRequestHandler):
    server_version = "SmartCampus/1.0"

    def log_message(self, fmt, *args):
        print("%s - %s" % (self.address_string(), fmt % args))

    def send_json(self, status, data):
        raw = json.dumps(data, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def read_json(self):
        length = min(int(self.headers.get("Content-Length", "0")), 1_000_000)
        return json.loads(self.rfile.read(length) or b"{}")

    def user(self):
        auth = self.headers.get("Authorization", "")
        if not auth.startswith("Bearer "):
            return None
        digest = hashlib.sha256(auth[7:].encode()).hexdigest()
        with db() as con:
            return con.execute("""SELECT u.id,u.email,u.full_name,u.group_name
                FROM sessions s JOIN users u ON u.id=s.user_id
                WHERE s.token_hash=? AND s.expires_at>?""", (digest, now_iso())).fetchone()

    def do_OPTIONS(self):
        self.send_json(204, {})

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/health":
            return self.send_json(200, {"ok": True, "storage": "sqlite"})
        if parsed.path == "/api/schedule/groups":
            try:
                groups = schedule_groups()
                return self.send_json(200, {"source": SCHEDULE_PAGE,
                    "groups": [{"name": name, "weeks": weeks} for name, weeks in sorted(groups.items())]})
            except Exception as exc:
                return self.send_json(502, {"error": "Не удалось получить расписание ВятГУ", "detail": str(exc)})
        if parsed.path == "/api/schedule":
            params = parse_qs(parsed.query)
            group = params.get("group", [""])[0].strip()
            if not group:
                return self.send_json(400, {"error": "Укажите параметр group"})
            try:
                weeks = schedule_groups().get(group, [])
                return self.send_json(200, {"group": group, "weeks": weeks,
                    "source": SCHEDULE_PAGE,
                    "message": "Официальное расписание доступно по недельным PDF-ссылкам."})
            except Exception as exc:
                return self.send_json(502, {"error": "Не удалось получить расписание ВятГУ", "detail": str(exc)})
        if parsed.path == "/api/bookings":
            current = self.user()
            if not current:
                return self.send_json(401, {"error": "Требуется вход"})
            with db() as con:
                rows = con.execute("""SELECT id,building,room,starts_at,ends_at,status
                    FROM bookings WHERE user_id=? AND status='active' ORDER BY starts_at""", (current["id"],)).fetchall()
            return self.send_json(200, {"items": [dict(row) for row in rows]})
        if parsed.path == "/api/booking-slots":
            building = parse_qs(parsed.query).get("building", ["Корпус 1"])[0]
            current = self.user()
            today = datetime.now().astimezone().replace(minute=0, second=0, microsecond=0)
            slots = []
            with db() as con:
                for offset in range(1, 13):
                    start = today + timedelta(hours=offset)
                    end = start + timedelta(hours=1)
                    room = "1-104"
                    booked = find_overlap(con, building, room, start, end)
                    slots.append({"id": f"{building}|{room}|{start.isoformat()}",
                        "roomName": "Коворкинг «Точка кипения» (1-104)", "building": building,
                        "capacityInfo": "до 6 чел. • Wi-Fi, розетки",
                        "timeRange": f"{start.astimezone().strftime('%H:%M')} – {end.astimezone().strftime('%H:%M')}",
                        "isBooked": bool(booked), "bookedByUserId": booked["user_id"] if booked and current and booked["user_id"] == current["id"] and datetime.fromisoformat(booked["starts_at"]) == start else None})
            return self.send_json(200, {"items": slots})
        return self.send_json(404, {"error": "Маршрут не найден"})

    def do_POST(self):
        path = urlparse(self.path).path
        try:
            data = self.read_json()
            if not isinstance(data, dict):
                raise ValueError("Expected JSON object")
        except Exception:
            return self.send_json(400, {"error": "Некорректный JSON"})
        if path in ("/api/register", "/api/login"):
            email = str(data.get("email", "")).strip().lower()
            password = str(data.get("password", ""))
            if "@" not in email or (path.endswith("register") and len(password) < 6) or not password:
                return self.send_json(400, {"error": "Укажите корректный email и пароль (при регистрации — не короче 6 символов)"})
            with db() as con:
                row = con.execute("SELECT * FROM users WHERE email=?", (email,)).fetchone()
                if path.endswith("register"):
                    if row:
                        return self.send_json(409, {"error": "Пользователь с таким email уже существует"})
                    salt = secrets.token_bytes(16)
                    user_id = "u-" + secrets.token_hex(12)
                    try:
                        con.execute("INSERT INTO users VALUES (?,?,?,?,?,?,?)", (user_id, email,
                            str(data.get("fullName", "Студент")).strip(), str(data.get("groupName", "")).strip(),
                            salt.hex(), password_digest(password, salt).hex(), now_iso()))
                    except sqlite3.IntegrityError:
                        return self.send_json(400, {"error": "Не удалось создать пользователя"})
                    row = con.execute("SELECT * FROM users WHERE id=?", (user_id,)).fetchone()
                elif not row or not hmac.compare_digest(password_digest(password, bytes.fromhex(row["password_salt"])).hex(), row["password_hash"]):
                    return self.send_json(401, {"error": "Неверный email или пароль"})
                token = secrets.token_urlsafe(32)
                con.execute("INSERT INTO sessions VALUES (?,?,?)", (hashlib.sha256(token.encode()).hexdigest(),
                    row["id"], (datetime.now(timezone.utc) + timedelta(days=30)).isoformat()))
                return self.send_json(200, {"token": token, "user": {"id": row["id"], "email": row["email"],
                    "fullName": row["full_name"], "role": "student", "groupName": row["group_name"], "course": ""}})
        if path == "/api/bookings":
            user = self.user()
            if not user:
                return self.send_json(401, {"error": "Требуется вход"})
            building = data.get("building")
            room = data.get("room")
            try:
                start = datetime.fromisoformat(str(data["startsAt"]).replace("Z", "+00:00"))
                end = datetime.fromisoformat(str(data["endsAt"]).replace("Z", "+00:00"))
                if not isinstance(building, str) or not isinstance(room, str):
                    raise ValueError()
                building, room = building.strip(), room.strip()
                validate_interval(building, room, start, end)
            except (KeyError, ValueError, TypeError):
                return self.send_json(400, {"error": "Нужны корпус, аудитория и корректный интервал времени"})
            try:
                booking_id = reserve(user["id"], building, room, start, end)
            except sqlite3.IntegrityError:
                return self.send_json(409, {"error": "Это время уже забронировано"})
            return self.send_json(201, {"id": booking_id, "building": building, "room": room,
                "startsAt": start.isoformat(), "endsAt": end.isoformat(), "status": "active"})
        if path == "/api/bookings/from-slot":
            user = self.user()
            if not user:
                return self.send_json(401, {"error": "Требуется вход"})
            try:
                building, room, start_raw = str(data["slotId"]).split("|", 2)
                start = datetime.fromisoformat(start_raw)
                end = start + timedelta(hours=1)
                building, room = building.strip(), room.strip()
                validate_interval(building, room, start, end)
            except (KeyError, ValueError, OverflowError):
                return self.send_json(400, {"error": "Некорректный слот"})
            try:
                booking_id = reserve(user["id"], building, room, start, end)
            except sqlite3.IntegrityError:
                return self.send_json(409, {"error": "Это время уже забронировано"})
            return self.send_json(201, {"id": booking_id, "building": building, "room": room,
                "startsAt": start.isoformat(), "endsAt": end.isoformat(), "status": "active"})
        return self.send_json(404, {"error": "Маршрут не найден"})

    def do_DELETE(self):
        parsed = urlparse(self.path)
        user = self.user()
        if not user:
            return self.send_json(401, {"error": "Требуется вход"})
        if parsed.path != "/api/bookings":
            return self.send_json(404, {"error": "Маршрут не найден"})
        slot = parse_qs(parsed.query).get("slotId", [""])[0]
        try:
            building, room, start_raw = slot.split("|", 2)
            start = datetime.fromisoformat(start_raw).isoformat()
        except ValueError:
            return self.send_json(400, {"error": "Некорректный слот"})
        with db() as con:
            cursor = con.execute("""UPDATE bookings SET status='cancelled' WHERE building=? AND room=?
                AND julianday(starts_at)=julianday(?) AND user_id=? AND status='active'""", (building, room, start, user["id"]))
        if cursor.rowcount == 0:
            return self.send_json(404, {"error": "Бронь не найдена"})
        return self.send_json(200, {"cancelled": True})


if __name__ == "__main__":
    initialize()
    print(f"SmartCampus API listens at http://{HOST}:{PORT}; database: {DB_PATH}")
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
