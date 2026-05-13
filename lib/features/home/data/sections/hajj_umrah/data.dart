import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';
import 'articles/hajj_status.dart';
import 'articles/hajj_umrah_virtues.dart';
import 'articles/hajj_benefits.dart';
import 'articles/hajj_ruling.dart';
import 'articles/hajj_months.dart';
import 'articles/hajj_conditions.dart';
import 'articles/umrah_ruling.dart';
import 'articles/umrah_pillars.dart';
import 'articles/travel_dua.dart';
import 'articles/travel_etiquette_art.dart';
import 'articles/shortening_prayer.dart';
import 'articles/shortening_conditions.dart';
import 'articles/combining_prayer.dart';
import 'articles/combining_ruling.dart';
import 'articles/fajr_witr_travel.dart';
import 'articles/sunnah_travel.dart';
import 'articles/haram_characteristics.dart';
import 'articles/makkah_virtues.dart';
import 'articles/madinah_virtues.dart';
import 'articles/entering_makkah_etiquette.dart';
import 'articles/prophet_mosque_etiquette.dart';
import 'articles/ihram_art.dart';
import 'articles/miqat_locations.dart';
import 'articles/ihram_prohibitions_art.dart';
import 'articles/muhrim_allowed.dart';
import 'articles/haram_prohibitions.dart';
import 'articles/tawaf_art.dart';
import 'articles/tawaf_types.dart';
import 'articles/tawaf_dua_art.dart';
import 'articles/after_tawaf_dua.dart';
import 'articles/sai_art.dart';
import 'articles/sai_dua.dart';
import 'articles/safa_dua.dart';
import 'articles/marwa_dua.dart';
import 'articles/hajj_types.dart';
import 'articles/tarwiyah_day.dart';
import 'articles/arafah_day.dart';
import 'articles/nahr_day_mina.dart';
import 'articles/jamarat_art.dart';
import 'articles/jamarat_aqaba_dua.dart';
import 'articles/missing_hady_ruling.dart';
import 'articles/missing_hady_fasting.dart';
import 'articles/tamattu_hady_conditions.dart';
import 'articles/prophet_hajj_description.dart';
import 'articles/hajj_steps_ordered.dart';
import 'articles/umrah_steps_ordered.dart';

final Category hajjUmrahCategory = Category(
  id: 'hajj_umrah',
  title: 'الحج والعمرة',
  icon: AppAssets.catHajjUmrah,
  subCategories: [
    SubCategory(
      id: 'status_virtues',
      title: 'منزلة الحج والعمرة وفضائلهما',
      articles: [
        Article(id: 'hajj_status', title: 'منزلة الحج في الإسلام', content: hajjStatusContent),
        Article(id: 'hajj_umrah_virtues', title: 'فضائل الحج والعمرة', content: hajjUmrahVirtuesContent),
        Article(id: 'hajj_benefits', title: 'منافع الحج وفوائده', content: hajjBenefitsContent),
      ],
    ),
    SubCategory(
      id: 'ruling',
      title: 'حكم الحج والعمرة',
      articles: [
        Article(id: 'hajj_ruling', title: 'حكم الحج في الإسلام', content: hajjRulingContent),
        Article(id: 'hajj_months', title: 'أشهر الحج والعمرة', content: hajjMonthsContent),
        Article(id: 'hajj_conditions', title: 'شروط الحج', content: hajjConditionsContent),
        Article(id: 'umrah_ruling', title: 'حكم العمرة', content: umrahRulingContent),
        Article(id: 'umrah_pillars', title: 'أركان العمرة', content: umrahPillarsContent),
      ],
    ),
    SubCategory(
      id: 'travel_etiquette',
      title: 'أحكام السفر وآدابه',
      articles: [
        Article(id: 'travel_dua', title: 'دعاء السفر', content: travelDuaContent),
        Article(id: 'travel_etiquette_art', title: 'آداب السفر', content: travelEtiquetteArtContent),
        Article(id: 'shortening_prayer', title: 'قصر الصلاة في السفر', content: shorteningPrayerContent),
        Article(id: 'shortening_conditions', title: 'شروط قصر الصلاة', content: shorteningConditionsContent),
        Article(id: 'combining_prayer', title: 'جمع الصلاة في السفر', content: combiningPrayerContent),
        Article(id: 'combining_ruling', title: 'حكم الجمع في السفر', content: combiningRulingContent),
        Article(id: 'fajr_witr_travel', title: 'ركعتا الفجر والوتر في السفر', content: fajrWitrTravelContent),
        Article(id: 'sunnah_travel', title: 'السنن الرواتب في السفر', content: sunnahTravelContent),
      ],
    ),
    SubCategory(
      id: 'makkah_madinah',
      title: 'فضل مكة والمدينة وآداب زيارتهما',
      articles: [
        Article(id: 'haram_characteristics', title: 'خصائص البلد الحرام', content: haramCharacteristicsContent),
        Article(id: 'makkah_virtues', title: 'فضائل مكة المكرمة', content: makkahVirtuesContent),
        Article(id: 'madinah_virtues', title: 'فضائل المدينة المنورة', content: madinahVirtuesContent),
        Article(id: 'entering_makkah_etiquette', title: 'آداب دخول مكة والمسجد الحرام', content: enteringMakkahEtiquetteContent),
        Article(id: 'prophet_mosque_etiquette', title: 'آداب زيارة المسجد النبوي', content: prophetMosqueEtiquetteContent),
      ],
    ),
    SubCategory(
      id: 'ihram_prohibitions',
      title: 'الإحرام ومحظوراته',
      articles: [
        Article(id: 'ihram_art', title: 'الاحرام', content: ihramArtContent),
        Article(id: 'miqat_locations', title: 'أماكن الإحرام', content: miqatLocationsContent),
        Article(id: 'ihram_prohibitions_art', title: 'محظورات الإحرام', content: ihramProhibitionsArtContent),
        Article(id: 'muhrim_allowed', title: 'ما يباح للمحرم', content: muhrimAllowedContent),
        Article(id: 'haram_prohibitions', title: 'محظورات مكة والمدينة', content: haramProhibitionsContent),
      ],
    ),
    SubCategory(
      id: 'tawaf_say',
      title: 'الطواف والسعي',
      articles: [
        Article(id: 'tawaf_art', title: 'الطواف', content: tawafArtContent),
        Article(id: 'tawaf_types', title: 'أنواع الطواف', content: tawafTypesContent),
        Article(id: 'tawaf_dua_art', title: 'دعاء الطواف', content: tawafDuaArtContent),
        Article(id: 'after_tawaf_dua', title: 'دعاء بعد ركعتي الطواف', content: afterTawafDuaContent),
        Article(id: 'sai_art', title: 'السعي بين الصفا والمروة', content: saiArtContent),
        Article(id: 'sai_dua', title: 'دعاء السعي بين الصفا والمروة', content: saiDuaContent),
        Article(id: 'safa_dua', title: 'دعاء عند صعود الصفا', content: safaDuaContent),
        Article(id: 'marwa_dua', title: 'دعاء عند صعود المروة', content: marwaDuaContent),
      ],
    ),
    SubCategory(
      id: 'hajj_rituals',
      title: 'أعمال الحج ومناسكه',
      articles: [
        Article(id: 'hajj_types', title: 'الإفراد والتمتع والقران في الحج', content: hajjTypesContent),
        Article(id: 'tarwiyah_day', title: 'يوم التروية', content: tarwiyahDayContent),
        Article(id: 'arafah_day', title: 'يوم عرفة', content: arafahDayContent),
        Article(id: 'nahr_day_mina', title: 'أعمال يوم النحر بمنى', content: nahrDayMinaContent),
        Article(id: 'jamarat_art', title: 'الجمرات', content: jamaratArtContent),
        Article(id: 'jamarat_aqaba_dua', title: 'دعاء رمي جمرة العقبة', content: jamaratAqabaDuaContent),
      ],
    ),
    SubCategory(
      id: 'sacrificial_offering',
      title: 'الهدي وأحكامه',
      articles: [
        Article(id: 'missing_hady_ruling', title: 'حكم من لم يجد الهدي', content: missingHadyRulingContent),
        Article(id: 'missing_hady_fasting', title: 'وقت الصيام لمن لم يجد الهدي', content: missingHadyFastingContent),
        Article(id: 'tamattu_hady_conditions', title: 'شروط هدي التمتع', content: tamattuHadyConditionsContent),
      ],
    ),
    SubCategory(
      id: 'prophet_hajj',
      title: 'صفة حج النبي صلى الله عليه وسلم',
      articles: [
        Article(id: 'prophet_hajj_description', title: 'صفة حج النبي صلى الله عليه وسلم', content: prophetHajjDescriptionContent),
      ],
    ),
    SubCategory(
      id: 'hajj_steps_order',
      title: 'خطوات الحج بالترتيب',
      articles: [
        Article(id: 'hajj_steps_ordered', title: 'خطوات الحج بالترتيب', content: hajjStepsOrderedContent),
      ],
    ),
    SubCategory(
      id: 'umrah_steps_order',
      title: 'خطوات العمرة بالترتيب',
      articles: [
        Article(id: 'umrah_steps_ordered', title: 'خطوات العمرة بالترتيب', content: umrahStepsOrderedContent),
      ],
    ),
  ],
);
