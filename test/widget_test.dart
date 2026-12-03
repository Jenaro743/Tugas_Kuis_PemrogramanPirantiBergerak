// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:kuis_5520124108/main.dart';

void main() {
  testWidgets('Aplikasi terbuka dan navigasi ke fitur lokasi berfungsi',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Kuis [Mohamad Agip Jenaro]'), findsOneWidget);
    expect(find.text('Kamera'), findsNWidgets(2));
    expect(find.text('Aktifkan Kamera'), findsOneWidget);
    expect(find.text('Aktifkan Video'), findsOneWidget);

    await tester.tap(find.text('Lokasi').first);
    await tester.pumpAndSettle();
    expect(find.text('Cek Lokasi Sekarang'), findsOneWidget);
  });
}
