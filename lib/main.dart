import 'package:flutter/material.dart';
import 'core/api_session.dart';
import 'features/auth/data/repositories/api_auth_repository.dart';
import 'features/auth/data/repositories/sqlite_auth_repository.dart';
import 'features/auth/domain/usecases/login_usecase.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/booking/data/repositories/api_booking_repository.dart';
import 'features/booking/data/repositories/sqlite_booking_repository.dart';
import 'features/booking/domain/usecases/book_slot_usecase.dart';
import 'features/booking/domain/usecases/cancel_booking_usecase.dart';
import 'features/booking/domain/usecases/get_booking_slots_usecase.dart';
import 'features/qr_pass/data/repositories/mock_qr_pass_repository.dart';
import 'features/qr_pass/domain/usecases/generate_qr_pass_usecase.dart';
import 'features/schedule/data/datasources/memory_schedule_local_datasource.dart';
import 'features/schedule/data/datasources/vyatsu_schedule_remote_datasource.dart';
import 'features/schedule/data/repositories/schedule_repository_impl.dart';
import 'features/schedule/domain/usecases/get_schedule_usecase.dart';
import 'features/schedule/domain/usecases/report_schedule_error_usecase.dart';
import 'features/schedule/presentation/pages/home_schedule_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final useBackend = ApiSession.baseUrl.isNotEmpty;
  final authRepository =
  useBackend ? ApiAuthRepository() : SqliteAuthRepository();
  final loginUseCase = LoginUseCase(authRepository);

  final scheduleRepository = ScheduleRepositoryImpl(
    remote: VyatsuScheduleRemoteDataSource(),
    local: MemoryScheduleLocalDataSource(),
  );
  final getScheduleUseCase = GetScheduleUseCase(scheduleRepository);
  final reportScheduleErrorUseCase =
  ReportScheduleErrorUseCase(scheduleRepository);

  final generateQrPassUseCase = GenerateQrPassUseCase(MockQrPassRepository());

  final bookingRepository =
  useBackend ? ApiBookingRepository() : SqliteBookingRepository();
  final getBookingSlotsUseCase = GetBookingSlotsUseCase(bookingRepository);
  final bookSlotUseCase = BookSlotUseCase(bookingRepository);
  final cancelBookingUseCase = CancelBookingUseCase(bookingRepository);

  runApp(
    SmartCampusApp(
      loginUseCase: loginUseCase,
      getScheduleUseCase: getScheduleUseCase,
      reportScheduleErrorUseCase: reportScheduleErrorUseCase,
      generateQrPassUseCase: generateQrPassUseCase,
      getBookingSlotsUseCase: getBookingSlotsUseCase,
      bookSlotUseCase: bookSlotUseCase,
      cancelBookingUseCase: cancelBookingUseCase,
    ),
  );
}

class SmartCampusApp extends StatelessWidget {
  final LoginUseCase loginUseCase;
  final GetScheduleUseCase getScheduleUseCase;
  final ReportScheduleErrorUseCase reportScheduleErrorUseCase;
  final GenerateQrPassUseCase generateQrPassUseCase;
  final GetBookingSlotsUseCase getBookingSlotsUseCase;
  final BookSlotUseCase bookSlotUseCase;
  final CancelBookingUseCase cancelBookingUseCase;

  const SmartCampusApp({
    super.key,
    required this.loginUseCase,
    required this.getScheduleUseCase,
    required this.reportScheduleErrorUseCase,
    required this.generateQrPassUseCase,
    required this.getBookingSlotsUseCase,
    required this.bookSlotUseCase,
    required this.cancelBookingUseCase,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0284C7),
      primary: const Color(0xFF0284C7),
      secondary: const Color(0xFF38BDF8),
      surface: Colors.white,
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'SmartCampus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0C4A6E),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: LoginPage(
        loginUseCase: loginUseCase,
        onLoggedIn: (user) => HomeSchedulePage(
          user: user,
          getScheduleUseCase: getScheduleUseCase,
          reportScheduleErrorUseCase: reportScheduleErrorUseCase,
          generateQrPassUseCase: generateQrPassUseCase,
          getBookingSlotsUseCase: getBookingSlotsUseCase,
          bookSlotUseCase: bookSlotUseCase,
          cancelBookingUseCase: cancelBookingUseCase,
          loginUseCase: loginUseCase,
        ),
      ),
    );
  }
}