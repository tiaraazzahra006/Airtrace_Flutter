import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:airtrace_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('Airtrace app can start', (WidgetTester tester) async {
    await tester.pumpWidget(const AirtraceApp());
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Beranda'), findsWidgets);
  });
}
