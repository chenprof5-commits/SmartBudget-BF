import 'package:flutter_test/flutter_test.dart';
import 'package:smartbudget_bf/main.dart';

void main() {
  testWidgets('App should render SmartBudget', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartBudgetApp());
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Verify the app renders
    expect(find.text('SmartBudget BF'), findsWidgets);
  });
}
