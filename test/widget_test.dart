import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kc_store/providers/auth_provider.dart';
import 'package:kc_store/screens/login_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('App initialization smoke test renders LoginScreen', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    // Verify that KC Store login screen is rendered.
    expect(find.text('KC STORE'), findsOneWidget);
    expect(find.text('CLOTHING & FASHION POS'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
  });
}
