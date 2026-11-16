import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waqti/app/app.dart';
import 'package:waqti/core/providers/shared_prefs_provider.dart';
import 'package:waqti/features/settings/providers/settings_providers.dart';

Future<void> pumpApp(WidgetTester tester, Map<String, Object> prefsValues) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const WaqtiApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder inNavBar(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  testWidgets('tabs switch and keep English labels', (tester) async {
    await pumpApp(tester, {localePrefKey: 'en'});

    expect(inNavBar('Home'), findsOneWidget);
    expect(selectedTab(tester), 0);

    await tester.tap(inNavBar('Tasks'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 2);

    await tester.tap(inNavBar('Habits'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 3);
  });

  testWidgets('Arabic locale shows Arabic labels and RTL layout', (tester) async {
    await pumpApp(tester, {localePrefKey: 'ar'});

    expect(inNavBar('المهام'), findsOneWidget);
    expect(inNavBar('Tasks'), findsNothing);

    final direction = Directionality.of(tester.element(find.byType(NavigationBar)));
    expect(direction, TextDirection.rtl);
  });
}
