import 'package:flutter_test/flutter_test.dart';
import 'package:form_gym_tracker/main.dart';

void main() {
  testWidgets('shows the sign-in screen when signed out', (tester) async {
    await tester.pumpWidget(const FormApp());

    expect(find.text('YOUR TRAINING, IN FOCUS'), findsOneWidget);
  });
}
