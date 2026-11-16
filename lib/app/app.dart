import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waqti/app/router.dart';
import 'package:waqti/app/theme/app_theme.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/features/settings/providers/settings_providers.dart';
import 'package:waqti/l10n/app_localizations.dart';

class WaqtiApp extends ConsumerWidget {
  const WaqtiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      builder: (context, child) =>
          AppTheme.withLocaleFont(context, child ?? const SizedBox.shrink()),
    );
  }
}
