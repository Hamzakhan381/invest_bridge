import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/providers.dart';
import 'package:invest_bridge/shared/widgets/theme_toggle_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeModeNotifier', () {
    test('defaults to ThemeMode.system and persists changes', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeProvider), ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), 'dark');

      await container
          .read(themeModeProvider.notifier)
          .cycleThemeMode(Brightness.dark);
      expect(container.read(themeModeProvider), ThemeMode.light);
    });

    test('loads persisted theme preference on initialization', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Trigger provider creation and allow async SharedPreferences read to settle.
      container.read(themeModeProvider);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(themeModeProvider), ThemeMode.dark);
    });
  });

  group('SavedProposalsNotifier', () {
    test('toggles and persists per-user bookmarked proposal IDs', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const userA = 'investor-a';
      const userB = 'investor-b';

      expect(container.read(savedProposalsProvider(userA)), isEmpty);

      await container
          .read(savedProposalsProvider(userA).notifier)
          .toggle('prop-1');
      await container
          .read(savedProposalsProvider(userA).notifier)
          .toggle('prop-2');

      expect(
        container.read(savedProposalsProvider(userA)),
        equals({'prop-1', 'prop-2'}),
      );
      expect(container.read(savedProposalsProvider(userB)), isEmpty);

      await container
          .read(savedProposalsProvider(userA).notifier)
          .toggle('prop-1');
      expect(container.read(savedProposalsProvider(userA)), equals({'prop-2'}));

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('saved_proposals_$userA'),
        equals(['prop-2']),
      );
    });
  });

  group('ThemeModeToggleButton', () {
    testWidgets('updates themeModeProvider when menu option is selected',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              appBar: AppBar(
                actions: const [ThemeModeToggleButton()],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ThemeModeToggleButton));
      await tester.pumpAndSettle();

      expect(find.text('System Default'), findsOneWidget);
      expect(find.text('Light Theme'), findsOneWidget);
      expect(find.text('Dark Theme'), findsOneWidget);

      await tester.tap(find.text('Dark Theme'));
      await tester.pumpAndSettle();

      expect(container.read(themeModeProvider), ThemeMode.dark);
    });
  });
}
