import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_bookings_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_chat_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_form_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_messages_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_matching.dart';

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Tebeng matching logic', () {
    test('evaluateTebengMatch detects Searah within 30 minutes', () {
      final today = DateTime(2026, 12, 7);
      final schedule = RideSchedule(
        id: 10,
        date: today,
        departureTime: '08:30',
        origin: 'Stasiun UI',
        destination: 'Perpusat UI',
      );

      final match = evaluateTebengMatch(
        schedule: schedule,
        origin: 'Stasiun UI',
        destination: 'Perpusat UI',
        requestedTime: '08:00',
        requestedDate: today,
        occurrenceDate: today,
      );

      expect(match.matched, isTrue);
      expect(match.matchLabel, 'Searah');
      expect(match.timeMatched, isTrue);
      expect(match.dayMatched, isTrue);
    });

    test('evaluateTebengMatch labels Beda Asal, Beda Tujuan, and Beda Jam', () {
      final today = DateTime(2026, 12, 7);
      final schedule = RideSchedule(
        id: 11,
        date: today,
        departureTime: '09:00',
        origin: 'Stasiun UI',
        destination: 'Perpusat UI',
      );

      final diffTime = evaluateTebengMatch(
        schedule: schedule,
        origin: 'Stasiun UI',
        destination: 'Perpusat UI',
        requestedTime: '08:00',
        requestedDate: today,
        occurrenceDate: today,
      );
      expect(diffTime.matchLabel, 'Beda Jam');

      final diffOrigin = evaluateTebengMatch(
        schedule: schedule,
        origin: 'Fakultas Teknik',
        destination: 'Perpusat UI',
        requestedTime: '09:00',
        requestedDate: today,
        occurrenceDate: today,
      );
      expect(diffOrigin.matchLabel, 'Beda Asal');

      final diffDest = evaluateTebengMatch(
        schedule: schedule,
        origin: 'Stasiun UI',
        destination: 'Fakultas Hukum',
        requestedTime: '09:00',
        requestedDate: today,
        occurrenceDate: today,
      );
      expect(diffDest.matchLabel, 'Beda Tujuan');
    });
  });

  group('Saling Tebeng screens', () {
    testWidgets('SalingTebengPage renders search filters and ride cards', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: SalingTebengPage()));
      await tester.pump();

      expect(find.text('SaLink - Nebeng'), findsOneWidget);
      expect(find.text('CARI TEBENGAN'), findsOneWidget);
      expect(find.text('Cari Nebeng'), findsOneWidget);
      expect(find.text('Tebengan Saya'), findsNothing);
      expect(find.text('Pesan'), findsNothing);
      expect(find.text('Tawarkan Tebengan'), findsNothing);
    });

    testWidgets('SalingTebengFormPage renders vehicle and weekly schedule', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: SalingTebengFormPage()));
      await tester.pump();

      expect(find.text('Tawarkan Tebengan'), findsOneWidget);
      expect(find.text('KENDARAAN'), findsOneWidget);
      expect(find.text('JADWAL MINGGUAN'), findsOneWidget);
      expect(find.text('SIMPAN TAWARAN'), findsOneWidget);

      await tester.tap(find.text('SIMPAN TAWARAN'));
      await tester.pump();
      expect(
        find.text('Silakan login untuk menawarkan tebengan.'),
        findsOneWidget,
      );
    });

    testWidgets('SalingTebengBookingsPage, MessagesPage, and ChatPage render', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: SalingTebengBookingsPage()),
      );
      await tester.pump();
      expect(find.text('Tebengan Saya'), findsWidgets);

      await tester.pumpWidget(
        const MaterialApp(home: SalingTebengMessagesPage()),
      );
      await tester.pump();
      expect(find.text('Pesan Nebeng'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: SalingTebengChatPage(
            schedule: dummyRideSchedules.first,
            rideDate: dummyRideSchedules.first.date,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Pesan Nebeng'), findsOneWidget);
      expect(
        find.text('Silakan login untuk melihat dan menggunakan chat tebengan.'),
        findsOneWidget,
      );
      expect(find.text('Kirim'), findsNothing);
    });
  });

  test('anonymous users cannot join a tebengan in the local store', () {
    final store = TebengStore.instance..setCurrentUser();
    final schedule = dummyRideSchedules.first;

    expect(
      store.joinRide(schedule: schedule, rideDate: schedule.date),
      'Silakan login untuk bergabung ke tebengan.',
    );
  });
}
