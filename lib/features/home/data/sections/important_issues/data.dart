import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';
import 'articles/ruling_immediacy.dart';
import 'articles/ihram_prohibitions_ruling.dart';
import 'articles/menstruating_woman_tawaf.dart';
import 'articles/hajj_substitution.dart';
import 'articles/dead_with_mandatory_hajj.dart';
import 'articles/donating_hajj_for_dead.dart';
import 'articles/hiring_for_hajj.dart';
import 'articles/hajj_missed.dart';
import 'articles/how_to_exit_missed_hajj.dart';
import 'articles/muzdalifah_stay_ruling.dart';
import 'articles/farewell_tawaf_ruling.dart';

final Category importantIssuesCategory = Category(
  id: 'important_issues',
  title: 'مسائل هامة',
  icon: AppAssets.catImportantIssues,
  subCategories: [
    SubCategory(
      id: 'general_issues',
      title: 'مسائل هامة',
      articles: [
        Article(id: 'ruling_immediacy', title: 'هل وجوب الحج على الفور ام على التراخي', content: rulingImmediacyContent),
        Article(id: 'ihram_prohibitions_ruling', title: 'حكم من ارتكب شيئاً من محظورات الإحرام', content: ihramProhibitionsRulingContent),
        Article(id: 'menstruating_woman_tawaf', title: 'حكم المحرمة إذا حاضت قبل طواف العمرة', content: menstruatingWomanTawafContent),
        Article(id: 'hajj_substitution', title: 'حكم النيابة في فرض الحج', content: hajjSubstitutionContent),
        Article(id: 'dead_with_mandatory_hajj', title: 'حكم من مات وعليه حجٌّ واجِبٌ', content: deadWithMandatoryHajjContent),
        Article(id: 'donating_hajj_for_dead', title: 'حكم التبرع بالحج عن الميت', content: donatingHajjForDeadContent),
        Article(id: 'hiring_for_hajj', title: 'حكم الاستئجار على الحج', content: hiringForHajjContent),
        Article(id: 'hajj_missed', title: 'حكم فوات الحج', content: hajjMissedContent),
        Article(id: 'how_to_exit_missed_hajj', title: 'كيفية تحلل من فاته الحج', content: howToExitMissedHajjContent),
        Article(id: 'muzdalifah_stay_ruling', title: 'حكم المبيت بمزدلفة', content: muzdalifahStayRulingContent),
        Article(id: 'farewell_tawaf_ruling', title: 'حكم طواف الوداع للحاج', content: farewellTawafRulingContent),
      ],
    ),
  ],
);
