import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/quran_repository.dart';
import '../../domain/models/surah.dart';
import '../../domain/models/quran_page.dart';

final quranRepositoryProvider = Provider((ref) => QuranRepository());

final surahsProvider = FutureProvider<List<Surah>>((ref) async {
  final repository = ref.watch(quranRepositoryProvider);
  return repository.getSurahsFromData();
});

final quranInitProvider = FutureProvider<void>((ref) async {
  final repository = ref.watch(quranRepositoryProvider);
  // Just load the data by requesting page 1, which caches everything internally
  await repository.getPage(1);
});

final quranPageSyncProvider = Provider.family<QuranPage, int>((ref, pageNumber) {
  final repository = ref.watch(quranRepositoryProvider);
  return repository.getPageSync(pageNumber);
});
