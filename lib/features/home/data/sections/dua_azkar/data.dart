import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';
import 'articles/travel_dua_hajj.dart';
import 'articles/talbiyah_dua.dart';
import 'articles/haram_entry_dua.dart';
import 'articles/kaaba_view_dua.dart';
import 'articles/tawaf_dua_list.dart';
import 'articles/hajar_aswad_dua.dart';
import 'articles/after_tawaf_dua_list.dart';
import 'articles/yamani_hajar_dua.dart';
import 'articles/sai_dua_list.dart';
import 'articles/safa_climb_dua.dart';
import 'articles/marwa_climb_dua.dart';
import 'articles/arafat_dua.dart';
import 'articles/farewell_dua.dart';
import 'articles/return_dua.dart';
import 'articles/dua_mahmoud_hamoud.dart';
import 'articles/dua_mohammad_hassan.dart';
import 'articles/dua_maher_almuaiqly.dart';
import 'articles/dua_yasser_aldosari.dart';
import 'articles/dua_mishary_alafasy.dart';

final Category duaAzkarCategory = Category(
  id: 'dua_azkar',
  title: 'دعاء واذكار',
  icon: AppAssets.catDuaAzkar,
  subCategories: [
    SubCategory(
      id: 'hajj_umrah_duas',
      title: 'أدعية مناسك الحج والعمرة',
      articles: [
        Article(id: 'travel_dua_hajj', title: 'دعاء السفر', content: travelDuaHajjContent),
        Article(id: 'talbiyah_dua', title: 'دعاء التلبية في الحج والعمرة', content: talbiyahDuaContent),
        Article(id: 'haram_entry_dua', title: 'دعاء دخول الحرم', content: haramEntryDuaContent),
        Article(id: 'kaaba_view_dua', title: 'دعاء رؤية الكعبة', content: kaabaViewDuaContent),
        Article(id: 'tawaf_dua_list', title: 'دعاء الطواف', content: tawafDuaListContent),
        Article(id: 'hajar_aswad_dua', title: 'دعاء استلام الحجر الأسود', content: hajarAswadDuaContent),
        Article(id: 'after_tawaf_dua_list', title: 'دعاء بعد ركعتي الطواف', content: afterTawafDuaListContent),
        Article(id: 'yamani_hajar_dua', title: 'الدعاء بين الركن اليماني والحجر الأسود', content: yamaniHajarDuaContent),
        Article(id: 'sai_dua_list', title: 'دعاء السعي بين الصفا والمروة', content: saiDuaListContent),
        Article(id: 'safa_climb_dua', title: 'دعاء عند صعود الصفا', content: safaClimbDuaContent),
        Article(id: 'marwa_climb_dua', title: 'دعاء عند صعود المروة', content: marwaClimbDuaContent),
        Article(id: 'arafat_dua', title: 'دعاء عرفات', content: arafatDuaContent),
        Article(id: 'farewell_dua', title: 'دعاء وداع البيت', content: farewellDuaContent),
        Article(id: 'return_dua', title: 'دعاء الرجوع من الحج أو العمرة', content: returnDuaContent),
      ],
    ),
    SubCategory(
      id: 'arafah_duas',
      title: 'أدعية يوم عرفة',
      articles: [
        Article(id: 'dua_mahmoud_hamoud', title: 'دعاء الشيخ محمود الحمود', content: duaMahmoudHamoudContent),
        Article(id: 'dua_mohammad_hassan', title: 'دعاء الشيخ محمد حسان', content: duaMohammadHassanContent),
        Article(id: 'dua_maher_almuaiqly', title: 'دعاء الشيخ ماهر المعيقلي', content: duaMaherAlmuaiqlyContent),
        Article(id: 'dua_yasser_aldosari', title: 'دعاء الشيخ ياسر الدوسري', content: duaYasserAldosariContent),
        Article(id: 'dua_mishary_alafasy', title: 'دعاء الشيخ مشاري العفاسي', content: duaMisharyAlafasyContent),
      ],
    ),
  ],
);
