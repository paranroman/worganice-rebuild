import 'dart:io';
import 'package:flutter/material.dart';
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
    await tester.tap(find.widgetWithText(OutlinedButton, role));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('Admin can open event and see estimate, then logout', (
    tester,
  ) async {
    await tester.pumpWidget(const WOrganice());
    await login(tester, 'Admin WO');
    await tester.tap(find.text('Pernikahan Alya & Raka'));
    await tester.pumpAndSettle();
    expect(find.text('Rp12.500.000'), findsOneWidget);
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Coba dengan data contoh'), findsOneWidget);
  });

  testWidgets(
    'Each demo client sees only its own event without edit controls',
    (tester) async {
      await tester.pumpWidget(const WOrganice());
      await login(tester, 'Klien Alya & Raka');
      expect(find.text('Pernikahan Alya & Raka'), findsOneWidget);
      expect(find.text('Pernikahan Nadia & Dimas'), findsNothing);
      expect(find.text('Tambah acara'), findsNothing);
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      await login(tester, 'Klien Nadia & Dimas');
      expect(find.text('Pernikahan Nadia & Dimas'), findsOneWidget);
      expect(find.text('Pernikahan Alya & Raka'), findsNothing);
    },
  );
}
