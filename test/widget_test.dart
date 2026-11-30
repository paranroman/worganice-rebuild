import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worganice_rebuild/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  const channel = MethodChannel('id.worganice/storage');
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('wo-widget');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => temp.path);
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await temp.delete(recursive: true);
  });

  Future<void> login(WidgetTester tester, String role) async {
    final isAdmin = role == 'Admin WO';
    final entrance = find.text(
      isAdmin ? 'Masuk sebagai Admin • demo' : 'Masuk sebagai Klien • demo',
    );
    await tester.ensureVisible(entrance);
    await tester.tap(entrance);
    if (!isAdmin) {
      await tester.pumpAndSettle();
      await tester.tap(find.text(role));
    }
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('Admin can open event and see estimate, then logout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const WOrganice());
    await login(tester, 'Admin WO');
    await tester.tap(find.text('Alya & Raka'));
    await tester.pumpAndSettle();
    expect(find.text('Estimasi Rp12.500.000'), findsOneWidget);
    await tester.tap(find.text('Lihat rincian →'));
    await tester.pumpAndSettle();
    expect(find.text('Paket & estimasi'), findsOneWidget);
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang'), findsOneWidget);
  });

  testWidgets(
    'Each demo client sees only its own event without edit controls',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const WOrganice());
      await login(tester, 'Klien Alya & Raka');
      expect(find.text('Alya & Raka'), findsOneWidget);
      expect(find.text('Nadia & Dimas'), findsNothing);
      expect(find.text('Ubah informasi acara'), findsNothing);
      await tester.tap(find.text('Persiapan'));
      await tester.pumpAndSettle();
      expect(find.text('Persiapan hari bahagia'), findsOneWidget);
      expect(find.text('Persiapan 75%'), findsOneWidget);
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      await login(tester, 'Klien Nadia & Dimas');
      expect(find.text('Nadia & Dimas'), findsOneWidget);
      expect(find.text('Alya & Raka'), findsNothing);
    },
  );
}
