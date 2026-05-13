import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/quran_repository.dart';
import '../../domain/models/surah.dart';
import '../../domain/models/surah_detail.dart';

final quranRepositoryProvider = Provider((ref) => QuranRepository());

final surahsProvider = FutureProvider<List<Surah>>((ref) async {
  final repository = ref.watch(quranRepositoryProvider);
  return repository.getSurahs();
});

final surahDetailProvider = FutureProvider.family<SurahDetail, int>((ref, surahNumber) async {
  final repository = ref.watch(quranRepositoryProvider);
  return repository.getSurahDetail(surahNumber);
});
