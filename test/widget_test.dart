import 'package:flutter_test/flutter_test.dart';
import 'package:alki_laundry/main.dart';

void main() {
  testWidgets('Test app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const AlkiLaundryApp());
    expect(find.text('Alki Laundry'), findsWidgets);
  });
}
