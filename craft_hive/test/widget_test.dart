import 'package:craft_hive/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows CraftHive sign-in and registration entry point', (
    tester,
  ) async {
    await tester.pumpWidget(const CraftHiveApp(restoreSession: false));
    await tester.pumpAndSettle();

    expect(find.text('CraftHive'), findsOneWidget);
    expect(find.text('Selamat datang kembali.'), findsOneWidget);
    expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
  });

  testWidgets('switches from sign-in to account registration', (tester) async {
    await tester.pumpWidget(const CraftHiveApp(restoreSession: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Temukan sarangmu.'), findsOneWidget);
    expect(find.text('Nama lengkap'), findsOneWidget);
    expect(find.text('Buat akun'), findsOneWidget);
  });
}
