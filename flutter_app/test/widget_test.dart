import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:portal_mahasiswa/main.dart';

void main() {
  testWidgets('Tanpa token tersimpan, aplikasi membuka halaman login', (WidgetTester tester) async {
    // Simulasikan penyimpanan kosong (belum pernah login)
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const PortalApp());
    await tester.pumpAndSettle();

    expect(find.text('Portal Mahasiswa'), findsOneWidget);
    expect(find.text('NIM'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}