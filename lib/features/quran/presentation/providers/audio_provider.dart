import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/repositories/audio_repository.dart';

/// وضع التشغيل
enum PlayMode {
  /// تشغيل متسلسل (آية → آية → ...) بدون تكرار
  sequential,
  /// تكرار الآية الحالية N مرة ثم الانتقال
  repeat,
  /// آية واحدة ثم يتوقف
  single,
}

/// معدّل التكرار (للوضع repeat)
/// null = تكرار لا نهائي، N = عدد مرات التكرار
/// قيم مسموحة: null, 2, 3, 6
const _repeatOptions = <int?>[2, 3, 6, null];

/// مفتاح حفظ القارئ المختار بين الجلسات
const _kReciterPref = 'audio_reciter_id';

/// حالة الآية بالنسبة للتشغيل (للتلوين)
enum VersePlayState { notPlayed, playing, played }

/// محرك التشغيل الصوتي. يدير التلاوة والتكرار والتسلسل وتتبّع التقدم.
class AudioProvider with ChangeNotifier {
  final AudioRepository _repository;
  final AudioPlayer _player = AudioPlayer();

  /// قائمة الآيات الحالية (الموجودة على الصفحة المعروضة)
  /// كل عنصر: {surah, ayah, text, name}
  List<Map<String, dynamic>> _queue = [];
  int _currentIndex = -1;

  PlayMode _mode = PlayMode.sequential;
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _error;

  /// هل ميزة الاستماع مُفعّلة؟ (بوابة: إن false لا يستجيب رقم الآية للنقر)
  bool _listeningEnabled = false;

  /// القارئ الحالي (الافتراضي: السديس)
  String _reciterId = AudioRepository.defaultReciterId;
  /// معدّل التكرار: null=لا نهائي، N=عدد المرات
  int? _repeatCount;
  /// كم مرة تكررت الآية الحالية (يُصفّر عند الانتقال)
  int _repeatIteration = 0;

  /// نسبة التقدم للآية الحالية (0.0 - 1.0)
  /// في Notifier منفصل حتى لا يعيد بناء المصحف مع كل تحديث للموضع
  final ValueNotifier<double> progressNotifier = ValueNotifier<double>(0.0);
  /// مدة الآية الحالية بالملي ثانية (تُحدّث من onDurationChanged)
  int _durationMs = 0;

  /// الآيات التي مرّ التشغيل عليها (للتلوين الخفيف)
  final Set<String> _playedKeys = {};

  AudioProvider({required AudioRepository repository})
      : _repository = repository {
    _setupListeners();
    _loadReciter();
  }

  /// يحمّل القارئ المحفوظ من الجلسة السابقة.
  Future<void> _loadReciter() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kReciterPref);
      if (saved != null && saved != _reciterId) {
        // تحقّق أن المعرف المحفوظ لا يزال ضمن القرّاء المتوفّرين
        final exists = AudioRepository.reciters.any((r) => r.id == saved);
        if (exists) {
          _reciterId = saved;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error loading saved reciter: $e');
    }
  }

  // ── Getters ──
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  String? get error => _error;
  PlayMode get mode => _mode;
  bool get isListeningEnabled => _listeningEnabled;
  String get reciterId => _reciterId;
  String get reciterName => _repository.reciterById(_reciterId).name;
  int? get repeatCount => _repeatCount;
  /// عداد التكرار الحالي (1..N) للعرض
  int get repeatIteration => _repeatIteration;
  double get progress => progressNotifier.value;
  bool get isAudioActive => _currentIndex >= 0;
  int get currentSurah => _currentIndex >= 0 ? _queue[_currentIndex]['surah'] as int : 0;
  int get currentAyah => _currentIndex >= 0 ? _queue[_currentIndex]['ayah'] as int : 0;
  String get currentText => _currentIndex >= 0 ? _queue[_currentIndex]['text'] as String : '';
  String get currentName => _currentIndex >= 0 ? _queue[_currentIndex]['name'] as String : '';

  /// حالة آية محددة (للتلوين في المصحف)
  VersePlayState stateFor(int surah, int ayah) {
    final key = '$surah:$ayah';
    if (_currentIndex >= 0 &&
        currentSurah == surah &&
        currentAyah == ayah) {
      return VersePlayState.playing;
    }
    if (_playedKeys.contains(key)) {
      return VersePlayState.played;
    }
    return VersePlayState.notPlayed;
  }

  // ─ـ Listeners ──
  void _setupListeners() {
    _player.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      notifyListeners();
    });

    _player.onPlayerComplete.listen((_) {
      _onComplete();
    });

    _player.onDurationChanged.listen((dur) {
      _durationMs = dur.inMilliseconds;
    });

    _player.onPositionChanged.listen((pos) {
      // حدّث الـ Notifier فقط — لا notifyListeners (تجنّب إعادة بناء المصحف)
      if (_durationMs > 0) {
        progressNotifier.value =
            (pos.inMilliseconds / _durationMs).clamp(0.0, 1.0);
      }
    });
  }

  Future<void> _onComplete() async {
    if (_currentIndex < 0) return;
    // سجّل الآية كمقروءة
    final finishedKey = '$currentSurah:$currentAyah';
    _playedKeys.add(finishedKey);

    if (_mode == PlayMode.repeat) {
      _repeatIteration++;
      // متابعة التكرار؟ (لا نهائي أو لم نصل للعدد بعد)
      final keep = _repeatCount == null || _repeatIteration < _repeatCount!;
      if (keep) {
        try {
          await _player.stop();
        } catch (e) {
          debugPrint('Player stop error: $e');
        }
        await _playCurrent();
        notifyListeners(); // لتحديث عدّاد التكرار
        return;
      }
      // وصلنا للعدد → انتقل للتالية (إن وجدت)
      _repeatIteration = 0;
      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
        progressNotifier.value = 0.0;
        notifyListeners();
        await _playCurrent();
        return;
      }
      // نهاية القائمة → توقف
      _currentIndex = -1;
      progressNotifier.value = 0.0;
      notifyListeners();
      return;
    }

    if (_mode == PlayMode.sequential && _currentIndex < _queue.length - 1) {
      _currentIndex++;
      progressNotifier.value = 0.0;
      notifyListeners();
      await _playCurrent();
      return;
    }

    // single mode أو نهاية القائمة → توقف
    _currentIndex = -1;
    progressNotifier.value = 0.0;
    notifyListeners();
  }

  // ── Public API ──

  /// يبدأ تشغيل آية محددة من قائمة معينة.
  /// [queue] قائمة الآيات المتاحة (الصفحة أو السورة).
  /// يفحص الإنترنت أولاً ويُرجع رسالة خطأ إن لا يوجد اتصال.
  Future<String?> playFromQueue({
    required List<Map<String, dynamic>> queue,
    required int startSurah,
    required int startAyah,
  }) async {
    // فحص الإنترنت أولاً
    final connected = await _repository.hasConnection();
    if (!connected) {
      _error = 'no_internet';
      notifyListeners();
      return 'no_internet';
    }

    // ابحث عن فهرس الآية المطلوبة
    final idx = queue.indexWhere(
        (v) => v['surah'] == startSurah && v['ayah'] == startAyah);
    if (idx < 0) {
      _error = 'not_found';
      notifyListeners();
      return 'not_found';
    }

    _queue = queue;
    _currentIndex = idx;
    _error = null;
    progressNotifier.value = 0.0;
    notifyListeners();
    await _playCurrent();
    return null;
  }

  Future<void> _playCurrent() async {
    if (_currentIndex < 0) return;
    final v = _queue[_currentIndex];
    final url = _repository.urlFor(_reciterId, v['surah'] as int, v['ayah'] as int);
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setSourceUrl(url);
      await _player.resume();
    } catch (e) {
      _error = 'فشل تشغيل التلاوة: تحقق من اتصال الإنترنت';
      debugPrint('Audio error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// تشغيل/إيقاف مؤقت
  Future<void> togglePlayPause() async {
    try {
      if (_isPlaying) {
        await _player.pause();
      } else if (_currentIndex >= 0) {
        await _player.resume();
      }
    } catch (e) {
      debugPrint('Player toggle error: $e');
    }
  }

  /// الآية التالية
  Future<void> next() async {
    if (_currentIndex < _queue.length - 1) {
      _playedKeys.add('$currentSurah:$currentAyah');
      _currentIndex++;
      progressNotifier.value = 0.0;
      notifyListeners();
      await _playCurrent();
    }
  }

  /// الآية السابقة
  Future<void> previous() async {
    if (_currentIndex > 0) {
      _currentIndex--;
      progressNotifier.value = 0.0;
      notifyListeners();
      await _playCurrent();
    }
  }

  /// يفعّل وضع الاستماع. يفحص الإنترنت أولاً:
  /// يُرجع null عند النجاح، أو 'no_internet' (ولا يُفعّل) عند انقطاعه.
  Future<String?> enableListening() async {
    final connected = await _repository.hasConnection();
    if (!connected) {
      _error = 'no_internet';
      notifyListeners();
      return 'no_internet';
    }
    _listeningEnabled = true;
    _error = null;
    notifyListeners();
    return null;
  }

  /// يلغي وضع الاستماع ويوقف أي تلاوة جارية.
  void disableListening() {
    _listeningEnabled = false;
    stop();
  }

  /// دورة وضع التشغيل:
  /// sequential → repeat×2 → repeat×3 → repeat×6 → repeat∞ → single → sequential
  void cycleMode() {
    final cur = _modeIndex();
    final next = (cur + 1) % 6;
    _applyModeIndex(next);
    notifyListeners();
  }

  /// فهرس الوضع الحالي (0-5)
  int _modeIndex() {
    if (_mode == PlayMode.sequential) return 0;
    if (_mode == PlayMode.single) return 5;
    // repeat
    final i = _repeatOptions.indexOf(_repeatCount);
    return 1 + (i < 0 ? 0 : i); // 1=×2, 2=×3, 3=×6, 4=∞
  }

  /// يطبّق وضعاً حسب فهرسه
  void _applyModeIndex(int idx) {
    _repeatIteration = 0;
    switch (idx) {
      case 0:
        _mode = PlayMode.sequential;
        break;
      case 5:
        _mode = PlayMode.single;
        break;
      default:
        _mode = PlayMode.repeat;
        _repeatCount = _repeatOptions[idx - 1];
    }
  }

  /// تعيين القارئ الحالي. إن كان هناك تلاوة نشطة، يُعيد التشغيل بالقارئ الجديد.
  /// كما يحفظ الاختيار ليبقى بين الجلسات.
  Future<void> setReciter(String id) async {
    if (id == _reciterId) return;
    _reciterId = id;
    notifyListeners();
    // احفظ الاختيار
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kReciterPref, id);
    } catch (e) {
      debugPrint('Error saving reciter: $e');
    }
    // إن كانت تلاوة نشطة، أعد تشغيل الآية بالقارئ الجديد
    if (_currentIndex >= 0) {
      try {
        await _player.stop();
      } catch (e) {
        debugPrint('Player stop error: $e');
      }
      await _playCurrent();
    }
  }

  /// إيقاف كامل وإخفاء المشغّل
  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('Player stop error: $e');
    }
    _currentIndex = -1;
    _repeatIteration = 0;
    progressNotifier.value = 0.0;
    _isPlaying = false;
    notifyListeners();
  }

  /// القفز لنسبي داخل الآية (0.0 - 1.0)
  Future<void> seek(double fraction) async {
    if (_durationMs > 0) {
      try {
        await _player.seek(Duration(
            milliseconds: (fraction * _durationMs).toInt()));
      } catch (e) {
        debugPrint('Player seek error: $e');
      }
    }
  }

  /// هل الآية الحالية هي الأولى؟
  bool get isFirst => _currentIndex <= 0;
  /// هل الآية الحالية هي الأخيرة؟
  bool get isLast => _currentIndex >= _queue.length - 1;

  @override
  void dispose() {
    _player.dispose();
    progressNotifier.dispose();
    super.dispose();
  }
}