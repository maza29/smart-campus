import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'smart_campus_local.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: _onCreate,
    );
    return _db!;
  }

  static String hashPassword(String password) {
    return sha256.convert(utf8.encode('smartcampus_v1:$password')).toString();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL,
        group_name TEXT NOT NULL,
        course TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bookings (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        building TEXT NOT NULL,
        room TEXT NOT NULL,
        slot_date TEXT NOT NULL,
        start_hour INTEGER NOT NULL,
        end_hour INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        UNIQUE(building, room, slot_date, start_hour)
      )
    ''');

    await db.execute('''
      CREATE TABLE grades (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        semester INTEGER NOT NULL,
        subject TEXT NOT NULL,
        control_type TEXT NOT NULL,
        grade TEXT NOT NULL,
        teacher TEXT NOT NULL,
        exam_date TEXT NOT NULL
      )
    ''');

    await _seedUsers(db);
    await _seedGrades(db);
  }

  Future<void> _seedUsers(Database db) async {
    final rawJson = await rootBundle.loadString('assets/mock_data/users.json');
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    for (final item in decoded.cast<Map<String, dynamic>>()) {
      await db.insert(
        'users',
        {
          'id': item['id'] as String,
          'email': (item['email'] as String).trim().toLowerCase(),
          'password_hash': hashPassword(item['password'] as String),
          'full_name': item['fullName'] as String,
          'role': item['role'] as String,
          'group_name': item['groupName'] as String,
          'course': item['course'] as String,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> _seedGrades(Database db) async {
    final seed = <Map<String, dynamic>>[
      // ================= Ковалёва Валерия (2 курс, БТб-2101-03-00) =================
      // 1 семестр — январская сессия 2025
      // Зачёты (первые две недели: 13–24 января)
      {
        'user_id': 'u-valeria',
        'semester': 1,
        'subject': 'Математика',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Ходырев Г.Н.',
        'exam_date': '14.01.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 1,
        'subject': 'Информатика',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Будин А.Г.',
        'exam_date': '17.01.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 1,
        'subject': 'Иностранный язык',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Соловьева И.А.',
        'exam_date': '21.01.2025',
      },
      // Экзамены (вторые две недели: 27 января – 7 февраля)
      {
        'user_id': 'u-valeria',
        'semester': 1,
        'subject': 'Общая химия',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Ахмаров Ф.И.',
        'exam_date': '28.01.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 1,
        'subject': 'Физика',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Будин А.Г.',
        'exam_date': '31.01.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 1,
        'subject': 'Введение в специальность',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Широких И.Г.',
        'exam_date': '04.02.2025',
      },

      // 2 семестр — июньская сессия 2025
      // Зачёты (первые две недели: 2–13 июня)
      {
        'user_id': 'u-valeria',
        'semester': 2,
        'subject': 'Статистическая обработка данных',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Ходырев Г.Н.',
        'exam_date': '03.06.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 2,
        'subject': 'Безопасность жизнедеятельности',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Соловьева И.А.',
        'exam_date': '06.06.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 2,
        'subject': 'Экология',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Широких И.Г.',
        'exam_date': '10.06.2025',
      },
      // Экзамены (вторые две недели: 16–27 июня)
      {
        'user_id': 'u-valeria',
        'semester': 2,
        'subject': 'Органическая химия',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Ахмаров Ф.И.',
        'exam_date': '17.06.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 2,
        'subject': 'Микробиология',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Широких И.Г.',
        'exam_date': '20.06.2025',
      },
      {
        'user_id': 'u-valeria',
        'semester': 2,
        'subject': 'Физическая химия',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Лундовских И.А.',
        'exam_date': '24.06.2025',
      },

      // ================= Орлов Максим (4 курс, ЮРб-4901-01-00) =================
      // 1 семестр — январь 2023
      {
        'user_id': 'u-maxim',
        'semester': 1,
        'subject': 'Теория государства и права',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Мамедова О.В.',
        'exam_date': '16.01.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 1,
        'subject': 'Иностранный язык',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Соловьева И.А.',
        'exam_date': '19.01.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 1,
        'subject': 'Информатика',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Будин А.Г.',
        'exam_date': '23.01.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 1,
        'subject': 'История России',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Бакулин Ю.А.',
        'exam_date': '30.01.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 1,
        'subject': 'Конституционное право',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '02.02.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 1,
        'subject': 'Римское право',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Шак М.П.',
        'exam_date': '06.02.2023',
      },

      // 2 семестр — июнь 2023
      {
        'user_id': 'u-maxim',
        'semester': 2,
        'subject': 'Экономика',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Бакулин Ю.А.',
        'exam_date': '05.06.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 2,
        'subject': 'Безопасность жизнедеятельности',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Соловьева И.А.',
        'exam_date': '08.06.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 2,
        'subject': 'Логика',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Мамедова О.В.',
        'exam_date': '13.06.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 2,
        'subject': 'Гражданское право',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '19.06.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 2,
        'subject': 'Административное право',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Шак М.П.',
        'exam_date': '22.06.2023',
      },
      {
        'user_id': 'u-maxim',
        'semester': 2,
        'subject': 'Уголовное право',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Мамедова О.В.',
        'exam_date': '26.06.2023',
      },

      // 3 семестр — январь 2024
      {
        'user_id': 'u-maxim',
        'semester': 3,
        'subject': 'Финансовое право',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Бакулин Ю.А.',
        'exam_date': '15.01.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 3,
        'subject': 'Трудовое право',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Шак М.П.',
        'exam_date': '18.01.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 3,
        'subject': 'Право социального обеспечения',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Соловьева И.А.',
        'exam_date': '22.01.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 3,
        'subject': 'Гражданский процесс',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '29.01.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 3,
        'subject': 'Уголовный процесс',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Мамедова О.В.',
        'exam_date': '01.02.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 3,
        'subject': 'Муниципальное право',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Шак М.П.',
        'exam_date': '05.02.2024',
      },

      // 4 семестр — июнь 2024
      {
        'user_id': 'u-maxim',
        'semester': 4,
        'subject': 'Земельное право',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '03.06.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 4,
        'subject': 'Экологическое право',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Широких И.Г.',
        'exam_date': '06.06.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 4,
        'subject': 'Правоохранительные органы',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Мамедова О.В.',
        'exam_date': '11.06.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 4,
        'subject': 'Арбитражный процесс',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '17.06.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 4,
        'subject': 'Налоговое право',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Бакулин Ю.А.',
        'exam_date': '20.06.2024',
      },
      {
        'user_id': 'u-maxim',
        'semester': 4,
        'subject': 'Международное право',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Шак М.П.',
        'exam_date': '24.06.2024',
      },

      // 5 семестр — январь 2025
      {
        'user_id': 'u-maxim',
        'semester': 5,
        'subject': 'Правовое регулирование банкротства',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '14.01.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 5,
        'subject': 'Корпоративное право',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Мамедова О.В.',
        'exam_date': '17.01.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 5,
        'subject': 'Право интеллектуальной собственности',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Шак М.П.',
        'exam_date': '21.01.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 5,
        'subject': 'Адвокатура',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Мамедова О.В.',
        'exam_date': '28.01.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 5,
        'subject': 'Прокурорский надзор',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '31.01.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 5,
        'subject': 'Криминалистика',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Шак М.П.',
        'exam_date': '04.02.2025',
      },

      // 6 семестр — июнь 2025
      {
        'user_id': 'u-maxim',
        'semester': 6,
        'subject': 'Регулирование труда категорий работников',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Шак М.П.',
        'exam_date': '02.06.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 6,
        'subject': 'Экономика',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Бакулин Ю.А.',
        'exam_date': '05.06.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 6,
        'subject': 'Безопасность жизнедеятельности',
        'control_type': 'Зачёт',
        'grade': 'Зачтено',
        'teacher': 'Соловьева И.А.',
        'exam_date': '10.06.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 6,
        'subject': 'Международное частное право',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Шак М.П.',
        'exam_date': '16.06.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 6,
        'subject': 'Судебная практика',
        'control_type': 'Экзамен',
        'grade': 'Хорошо (4)',
        'teacher': 'Котельникова Е.А.',
        'exam_date': '19.06.2025',
      },
      {
        'user_id': 'u-maxim',
        'semester': 6,
        'subject': 'Правовая статистика',
        'control_type': 'Экзамен',
        'grade': 'Отлично (5)',
        'teacher': 'Бакулин Ю.А.',
        'exam_date': '23.06.2025',
      },
    ];

    for (final row in seed) {
      await db.insert('grades', row);
    }
  }
}