import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/quran_repository.dart';
import '../../domain/models/surah.dart';
import '../../domain/models/quran_page.dart';

final quranRepositoryProvider = Provider((ref) => QuranRepository());

final surahsProvider = FutureProvider<List<Surah>>((ref) async {
  final repository = ref.watch(quranRepositoryProvider);
  return repository.getSurahsFromData();
});

final quranPageProvider = FutureProvider.family<QuranPage, int>((ref, pageNumber) async {
  final repository = ref.watch(quranRepositoryProvider);
  return repository.getPage(pageNumber);
});
