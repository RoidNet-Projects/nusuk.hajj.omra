import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/quran_provider.dart';
import '../providers/bookmarks_provider.dart';
import 'mushaf_page_view.dart';

class SurahListPage extends StatefulWidget {
  const SurahListPage({super.key});

  @override
  State<SurahListPage> createState() => _SurahListPageState();
}

class _SurahListPageState extends State<SurahListPage> {
  @override
  void initState() {
    super.initState();
    // Initialize QuranProvider on screen load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<QuranProvider>(context, listen: false).initialize();
    });
  }

  void _showBookmarksBottomSheet(BuildContext context, bool isDarkMode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDarkMode ? AppColors.background : AppColors.background,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.only(top: 12, bottom: 24, left: 16, right: 16),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.white30 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bookmarks_rounded,
                        color: isDarkMode ? AppColors.secondary : AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'الإشارات المرجعية',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                    color: isDarkMode ? Colors.white70 : AppColors.textSecondary,
                  ),
                ],
              ),
              const Divider(height: 24),
              Expanded(
                child: Consumer<BookmarksProvider>(
                  builder: (context, provider, child) {
                    final bookmarks = provider.bookmarks;
                    if (bookmarks.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.bookmark_border_rounded,
                              size: 72,
                              color: (isDarkMode ? AppColors.secondary : AppColors.primary).withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'لا توجد إشارات مرجعية حالياً',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDarkMode ? Colors.white70 : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'يمكنك إضافة إشارة مرجعية أثناء القراءة بالضغط على زر الحفظ بأعلى المصحف',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDarkMode ? AppColors.textSecondary : AppColors.textSecondary.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: bookmarks.length,
                      itemBuilder: (context, index) {
                        final bookmark = bookmarks[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          color: isDarkMode ? AppColors.surface : AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isDarkMode 
                                  ? AppColors.secondary.withValues(alpha: 0.15) 
                                  : AppColors.primary.withValues(alpha: 0.06),
                              width: 1,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: (isDarkMode ? AppColors.secondary : AppColors.primary).withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.bookmark_rounded,
                                color: isDarkMode ? AppColors.secondary : AppColors.primary,
                              ),
                            ),
                            title: Text(
                              'سورة ${bookmark.surahName} - صفحة ${bookmark.pageNumber}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDarkMode ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'أُضيفت في: ${bookmark.addedAt.year}-${bookmark.addedAt.month.toString().padLeft(2, '0')}-${bookmark.addedAt.day.toString().padLeft(2, '0')} ${bookmark.addedAt.hour.toString().padLeft(2, '0')}:${bookmark.addedAt.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode ? AppColors.textSecondary : AppColors.textSecondary,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded),
                              color: AppColors.error,
                              onPressed: () {
                                provider.removeBookmark(bookmark.pageNumber);
                              },
                            ),
                            onTap: () {
                              Navigator.pop(context); // Close bottom sheet
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MushafPageView(initialPage: bookmark.pageNumber),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'القرآن الكريم',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: isDarkMode ? AppColors.background : AppColors.primary,
        foregroundColor: Colors.white,
        systemOverlayStyle: isDarkMode ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => _showBookmarksBottomSheet(context, isDarkMode),
            tooltip: 'الإشارات المرجعية',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/background.webp'),
            fit: BoxFit.cover,
          ),
        ),
        child: Consumer<QuranProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return Center(
                child: CircularProgressIndicator(
                  color: isDarkMode ? AppColors.secondary : AppColors.primary,
                ),
              );
            }

            if (provider.error != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 64,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'حدث خطأ أثناء تحميل السور',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDarkMode ? Colors.white70 : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: isDarkMode ? AppColors.background : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة'),
                        onPressed: () => provider.initialize(),
                      ),
                    ],
                  ),
                ),
              );
            }

            final surahs = provider.surahs;
            if (surahs.isEmpty) {
              return Center(
                child: Text(
                  'لا توجد سور متاحة حالياً',
                  style: TextStyle(
                    fontSize: 16,
                    color: isDarkMode ? Colors.white70 : AppColors.textSecondary,
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: surahs.length,
              itemBuilder: (context, index) {
                final surah = surahs[index];
                return _buildSurahCard(context, surah, isDarkMode);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSurahCard(BuildContext context, dynamic surah, bool isDarkMode) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDarkMode ? AppColors.surface : AppColors.surface,
      elevation: 2,
      shadowColor: (isDarkMode ? Colors.black : AppColors.primary).withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDarkMode 
              ? AppColors.secondary.withValues(alpha: 0.15) 
              : AppColors.primary.withValues(alpha: 0.06),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDarkMode 
                ? AppColors.secondary.withValues(alpha: 0.1) 
                : AppColors.primary.withValues(alpha: 0.06),
            shape: BoxShape.circle,
            border: Border.all(
              color: isDarkMode ? AppColors.secondary.withValues(alpha: 0.4) : AppColors.primary.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(
              '${surah.id}',
              style: TextStyle(
                color: isDarkMode ? AppColors.secondary : AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ),
        title: Text(
          'سورة ${surah.name}',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : AppColors.textPrimary,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'البداية: صفحة ${surah.startPage}  •  الآيات: ${surah.totalVerses}',
            style: TextStyle(
              fontSize: 13,
              color: isDarkMode ? AppColors.textSecondary : AppColors.textSecondary,
            ),
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: isDarkMode ? AppColors.secondary : AppColors.primary,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MushafPageView(initialPage: surah.startPage),
            ),
          );
        },
      ),
    );
  }
}
