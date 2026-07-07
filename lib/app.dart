import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/config/app_config.dart';
import 'core/config/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'features/quran/data/repositories/quran_repository.dart';
import 'features/quran/data/repositories/bookmarks_repository.dart';
import 'features/quran/data/repositories/audio_repository.dart';
import 'features/quran/presentation/providers/quran_provider.dart';
import 'features/quran/presentation/providers/bookmarks_provider.dart';
import 'features/quran/presentation/providers/audio_provider.dart';
import 'features/quran/presentation/providers/tafsir_provider.dart';
import 'features/quran/presentation/providers/mutashabihat_provider.dart';

class NusukApp extends StatelessWidget {
  const NusukApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => QuranProvider(QuranRepository())),
        ChangeNotifierProvider(create: (_) {
          final provider = BookmarksProvider(BookmarksRepository());
          provider.loadBookmarks();
          return provider;
        }),
        ChangeNotifierProvider(create: (_) {
          final provider = AudioProvider(AudioRepository());
          // Wait to initialize until UI is ready if needed, or init now
          return provider;
        }),
        ChangeNotifierProvider(create: (_) => TafsirProvider()),
        ChangeNotifierProvider(create: (_) => MutashabihatProvider()),
      ],
      child: MaterialApp.router(
        title: AppConfig.appNameAr,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: AppRoutes.router,
        locale: const Locale('ar'),
        supportedLocales: const [
          Locale('ar'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
