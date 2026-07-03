import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { english, sinhala, tamil }

extension LanguageCode on AppLanguage {
  String get code {
    return switch (this) {
      AppLanguage.english => 'en',
      AppLanguage.sinhala => 'si',
      AppLanguage.tamil => 'ta',
    };
  }

  String get name {
    return switch (this) {
      AppLanguage.english => 'English',
      AppLanguage.sinhala => 'සිංහල',
      AppLanguage.tamil => 'தமிழ்',
    };
  }
}

/// Manages app language preferences
class LocalizationService {
  static const String _languageKey = 'app_language';
  static AppLanguage _currentLanguage = AppLanguage.english;
  static final ValueNotifier<AppLanguage> languageNotifier = ValueNotifier(_currentLanguage);

  static AppLanguage get currentLanguage => _currentLanguage;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_languageKey);
    if (savedLang != null) {
      _currentLanguage = AppLanguage.values.firstWhere(
        (lang) => lang.code == savedLang,
        orElse: () => AppLanguage.english,
      );
      languageNotifier.value = _currentLanguage;
    }
  }

  static Future<void> setLanguage(AppLanguage language) async {
    _currentLanguage = language;
    languageNotifier.value = language;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language.code);
  }
}

/// Localized strings for all languages
class Strings {
  static String get appTitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'CocoDetect',
      AppLanguage.sinhala => 'කොකෝ අනාවරණ',
      AppLanguage.tamil => 'கோகோ கண்டறிதல்',
    };
  }

  // ── Navigation ────────────────────────────────────────────────────────────
  static String get navHome {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Home',
      AppLanguage.sinhala => 'මුල් පිටුව',
      AppLanguage.tamil => 'முகப்பு',
    };
  }

  static String get navDetect {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Detect',
      AppLanguage.sinhala => 'සනාක්තය කරන්න',
      AppLanguage.tamil => 'கண்டறிதல்',
    };
  }

  static String get navChat {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Chat',
      AppLanguage.sinhala => 'කතා සටහන',
      AppLanguage.tamil => 'உரையாடல்',
    };
  }

  static String get navHistory {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'History',
      AppLanguage.sinhala => 'ඉතිහාසය',
      AppLanguage.tamil => 'வரலாறு',
    };
  }

  // ── Home Screen ───────────────────────────────────────────────────────────
  static String get homeWelcome {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Welcome to CocoDetect',
      AppLanguage.sinhala => 'කොකෝ අනාවරණයට සාදරයෙන් පිළිබඳ ගිණුම්',
      AppLanguage.tamil => 'கோகோ சனாக்த செய்திற்கு வரவேற்கிறோம்',
    };
  }

  static String get homeSubtitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Identify coconut palm diseases and get expert guidance',
      AppLanguage.sinhala => 'කොකෝ ගස රෝග හඳුනා ගෙන විශේෂඥ උපදෙස් ලබා ගන්න',
      AppLanguage.tamil => 'தென்னை மரம் நோய்களைக் கண்டறிந்து நிபுணர் வழிகாட்டலைப் பெறவும்',
    };
  }

  static String get homeQuestion {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'What would you like to do?',
      AppLanguage.sinhala => 'ඔබට වැළඳෙන්න කැමති දේ කුමක්ද?',
      AppLanguage.tamil => 'நீங்கள் என்ன செய்ய விரும்புகிறீர்கள்?',
    };
  }

  static String get scanLeaf {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Scan Leaf',
      AppLanguage.sinhala => 'පත්‍රය ස්කෑන් කරන්න',
      AppLanguage.tamil => 'இலை ஸ்கேன் செய்யவும்',
    };
  }

  static String get scanLeafSubtitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Take a photo or use gallery to detect coconut diseases instantly',
      AppLanguage.sinhala => 'කෝකෝ රෝග හඳුනා ගැනීමට ඡායාරූපයක් ගන්න හෝ ගැලරිය භාවිතා කරන්න',
      AppLanguage.tamil => 'கோக்கோ நோய்களை உடனடியாக கண்டறிய படத்தை எடுக்கவும் அல்லது கேலரியை பயன்படுத்தவும்',
    };
  }

  static String get askCocoBotSubtitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Chat with our AI assistant for treatment advice and farming tips',
      AppLanguage.sinhala => 'ප්‍රතිකාර උපදෙස් සහ ගොවිපොළ උපදේශන සඳහා අපගේ AI සහකරු සමඟ කතා කරන්න',
      AppLanguage.tamil => 'சிகிச்சை ஆலோசனை மற்றும் வேளாண்மை குறிப்புகளுக்காக எங்கள் AI உதவியாளரைச் சந்திக்கவும்',
    };
  }

  static String get viewHistory {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'View History',
      AppLanguage.sinhala => 'ඉතිහාසය බලන්න',
      AppLanguage.tamil => 'வரலாறைக் காண்க',
    };
  }

  static String get viewHistorySubtitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Review past detections and diagnosis reports',
      AppLanguage.sinhala => 'කැඳවීම් හා විශ්ලේෂණ වාර්තා නැවත බලන්න',
      AppLanguage.tamil => 'முந்தைய கண்டறிதல்கள் மற்றும் நோய் அறிக்கைகளை மீட்டுரையாக்கவும்',
    };
  }

  static String get diseaseClasses {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Disease Classes',
      AppLanguage.sinhala => 'රෝග වර්ග',
      AppLanguage.tamil => 'நோய் வகைகள்',
    };
  }

  static String get infoCardText {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Point your camera at a coconut leaf for instant AI-powered disease detection — works offline!',
      AppLanguage.sinhala => 'ඉක්මණින් AI-ඵළදායි රෝග හඳුනා ගැනීම සඳහා ඔබගේ කැමරාව කොකෝ පත්‍රයට දෙන්න — හෝඩුබදු නොවී වැඩිදුරටත් ක්‍රියාත්මක වේ!',
      AppLanguage.tamil => 'உடனடி AI மூலம் நோய் கண்டறிதலுக்காக உங்கள் கேமராவை தென்னை இலை நோக்குங்கள் — ஆன்அப்லைனில் செயல்படுகிறது!',
    };
  }

  static String get modelReadyStatus {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Model Ready\nOffline Detection Active',
      AppLanguage.sinhala => 'මොකඩ් සූදානම්\nඔෆ්ලයින් අනාවරණ ක්‍රියාත්මකයි',
      AppLanguage.tamil => 'மாதிரி தயார்\nஆஃப்லைன் கண்டறிதல் செயல்பாட்டில் உள்ளது',
    };
  }

  // ── Detection Screen ──────────────────────────────────────────────────────
  static String get detectionTitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Leaf Analysis',
      AppLanguage.sinhala => 'පත්‍ර විශ්ලේෂණ',
      AppLanguage.tamil => 'இலை பகுப்பாய்வு',
    };
  }

  static String get uploadImage {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Upload Image',
      AppLanguage.sinhala => 'රූපය උඩුගත කරන්න',
      AppLanguage.tamil => 'படத்தை பதிவேற்றவும்',
    };
  }

  static String get takePhoto {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Take Photo',
      AppLanguage.sinhala => 'ඡායාරූපය ගන්න',
      AppLanguage.tamil => 'புகைப்படம் எடுங்கள்',
    };
  }

  static String get chooseFromGallery {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Choose from Gallery',
      AppLanguage.sinhala => 'ගැලරිය වෙතින් තෝරාගන්න',
      AppLanguage.tamil => 'கேலரியிலிருந்து தேர்ந்தெடுக்கவும்',
    };
  }

  static String get analyzing {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Analyzing leaf...',
      AppLanguage.sinhala => 'පත්‍ර විශ්ලේෂණය කරමින්...',
      AppLanguage.tamil => 'இலை பகுப்பாய்வு செய்யப்படுகிறது...',
    };
  }

  // ── Chat Screen ───────────────────────────────────────────────────────────
  static String get chatTitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'CocoBot Assistant',
      AppLanguage.sinhala => 'කොකෝබට සහාය',
      AppLanguage.tamil => 'கோகோபாட் உதவியாளர்',
    };
  }

  static String get chatDetectedPrefix {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Hello! I\'ve received the detection result:',
      AppLanguage.sinhala => 'ආයුබෝවන්! මට ලැබුණු අනාවරණ ප්‍රතිඵලය:',
      AppLanguage.tamil => 'வணக்கம்! கண்டறிதல் முடிவை நான் பெற்றுள்ளேன்:',
    };
  }

  static String get chatDetectedHelpText {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'I can help you with:\n• Treatment and medicine recommendations\n• Prevention tips\n• General coconut farming advice\n\nWhat would you like to know?',
      AppLanguage.sinhala => 'මම ඔබට උදව් කළ හැක්කේ:\n• ප්‍රතිකාර හා ඖෂධ යෝජනා\n• ප්‍රතික්ෂේප උපදෙස්\n• පොදු කොකෝ කෘෂිකර්ම උපදෙස්\n\nඔබට දැනගැනීමට අවශ්‍යද?',
      AppLanguage.tamil => 'நான் உங்களுக்கு உதவ முடியும்:\n• சிகிச்சை மற்றும் மருந்து பரிந்துரைகள்\n• தடுப்பு குறிப்புகள்\n• பொது தேன்னை விவசாய ஆலோசனைகள்\n\nநீங்கள் எதை அறிய விரும்புகிறீர்கள்?',
    };
  }

  static String get symptoms {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Symptoms',
      AppLanguage.sinhala => 'රෝග ලක්ෂණ',
      AppLanguage.tamil => 'அறிகுறிகள்',
    };
  }

  static String get typeMessage {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Type a message...',
      AppLanguage.sinhala => 'පණිවුඩ ටයිප් කරන්න...',
      AppLanguage.tamil => 'செய்தி உள்ளிடவும்...',
    };
  }

  static String get send {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Send',
      AppLanguage.sinhala => 'යවන්න',
      AppLanguage.tamil => 'அனுப்பவும்',
    };
  }

  static String get chatGreeting {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Hello! I\'m **CocoBot** 🌿 — your coconut farming assistant.',
      AppLanguage.sinhala => 'ආයුබෝවන්! මම **කොකෝබට** 🌿 — ඔබේ කොකෝ ගොවිතැනේ සහාය ලබන්න.',
      AppLanguage.tamil => 'வணக்கம்! நான் **கோகோபாட்** 🌿 — உங்கள் தென்னை விவசாய உதவியாளர்.',
    };
  }

  static String get selectLanguage {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Select Language',
      AppLanguage.sinhala => 'භාෂාව තෝරාගන්න',
      AppLanguage.tamil => 'மொழி தேர்ந்தெடுக்கவும்',
    };
  }

  static String get settings {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Settings',
      AppLanguage.sinhala => 'සැකසුම්',
      AppLanguage.tamil => 'அமைப்புகள்',
    };
  }

  // ── Result Screen ─────────────────────────────────────────────────────────
  static String get disease {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Disease',
      AppLanguage.sinhala => 'රෝගය',
      AppLanguage.tamil => 'நோய்',
    };
  }

  static String get confidence {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Confidence',
      AppLanguage.sinhala => 'විශ්වාසය',
      AppLanguage.tamil => 'நம்பிக்கை',
    };
  }

  static String get treatment {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Treatment',
      AppLanguage.sinhala => 'ප්‍රතිකාරය',
      AppLanguage.tamil => 'சிகிச்சை',
    };
  }

  static String get recommendedTreatment {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Recommended Treatment',
      AppLanguage.sinhala => 'භාවිතා කිරීමට සුදුසු ප්‍රතිකාර',
      AppLanguage.tamil => 'சூழலுக்குப் பொருத்தமான சிகிச்சை',
    };
  }

  static String get prevention {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Prevention',
      AppLanguage.sinhala => 'প্রতিরোধ',
      AppLanguage.tamil => 'தடுப்பு',
    };
  }

  static String get preventionTips {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Prevention Tips',
      AppLanguage.sinhala => 'ප්‍රවේශන උපදෙස්',
      AppLanguage.tamil => 'தடுப்பு குறிப்புகள்',
    };
  }

  // Localized disease display names (keys come from model labels)
  static String diseaseName(String key) {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => switch (key) {
        'Black Weevil' => 'Black Weevil',
        'Black Veevil' => 'Black Weevil',
        'Caterpillar' => 'Caterpillar',
        'Red Weevil' => 'Red Weevil',
        'Red Veevil' => 'Red Weevil',
        'White Fly' => 'White Fly',
        'Good Leaves' => 'Healthy',
        'Healthy' => 'Healthy',
        'Unrelated Image' => 'Unrelated Image',
        'Others' => 'Others',
        _ => key,
      },
      AppLanguage.sinhala => switch (key) {
        'Black Weevil' => 'කලු පිරිමිය',
        'Black Veevil' => 'කලු පිරිමිය',
        'Caterpillar' => 'පැටවුල',
        'Red Weevil' => 'රුමැද පිරිමිය',
        'Red Veevil' => 'රුමැද පිරිමිය',
        'White Fly' => 'සුදු පුච්චිය',
        'Good Leaves' => 'සෞඛ්‍යය',
        'Healthy' => 'සෞඛ්‍යය',
        'Unrelated Image' => 'නොගැලපෙන රූපය',
        'Others' => 'වෙනත්',
        _ => key,
      },
      AppLanguage.tamil => switch (key) {
        'Black Weevil' => 'கருப்பு ஈ',
        'Black Veevil' => 'கருப்பு ஈ',
        'Caterpillar' => 'துந்துபடிப்பு',
        'Red Weevil' => 'சிகப்பு ஈ',
        'Red Veevil' => 'சிகப்பு ஈ',
        'White Fly' => 'வெள்ளை ஈ',
        'Good Leaves' => 'ஆரோக்கியம்',
        'Healthy' => 'ஆரோக்கியம்',
        'Unrelated Image' => 'தொடர்பற்ற படம்',
        'Others' => 'மற்றவை',
        _ => key,
      },
    };
  }

  static String get selectLeafImage {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Select a Coconut Leaf Image',
      AppLanguage.sinhala => 'කොකෝ පත්‍ර රූපයක් තෝරන්න',
      AppLanguage.tamil => 'தென்னை இலை படத்தைத் தேர்ந்தெடுக்கவும்',
    };
  }

  static String get selectLeafSubtitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Use camera or gallery below',
      AppLanguage.sinhala => 'පහලින් කැමරාව හෝ ගැලරිය භාවිත කරන්න',
      AppLanguage.tamil => 'கீழேயுள்ள கேமரா அல்லது கேலரியை பயன்படுத்தவும்',
    };
  }

  static String get tipsTitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Tips for Best Results',
      AppLanguage.sinhala => 'හොඳ ප්‍රතිඵල සඳහා උපදෙස්',
      AppLanguage.tamil => 'சிறந்த முடிவுகளுக்கான குறிப்புகள்',
    };
  }

  static List<String> get tipsList {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => [
        'Photograph a single coconut leaf clearly',
        'Ensure good lighting — avoid shadows',
        'Capture the affected area close up',
        'Use a plain background if possible',
      ],
      AppLanguage.sinhala => [
        'එක පමණක් කොකෝ පත්‍රයක් පැහැදිලිව ඡායාරූපගත කරන්න',
        'හොඳ ආලෝකය සහතික කරන්න — සිනාපත් වලින් වැළකී සිටින්න',
        'අමත්කරණ ප්‍රදේශය සුළු දුරෙන් හසුරවන්න',
        'හැකි නම් සමහර පසුබැසි භාවිත කරන්න',
      ],
      AppLanguage.tamil => [
        'ஒரு தென்னை இலையை தெளிவாக புகைப்படம் எடுக்கவும்',
        'நன்கு ஒளிகளைக் காக்கவும் — நிழல்களை தவிர்க்கவும்',
        'பாதிக்கப்பட்ட பகுதியை நெருக்கமாக பிடிக்கவும்',
        'சாத்தியமானால் ஒரு சுத்தமான பின்னணி பயன்படுத்தவும்',
      ],
    };
  }

  static String get askCocoBot {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Ask CocoBot for more advice',
      AppLanguage.sinhala => 'වැඩි උපදෙස් සඳහා කොකෝබට්ට අසන්න',
      AppLanguage.tamil => 'மேலும் ஆலோசனைக்கு கோகோபாட்டிடம் கேளுங்கள்',
    };
  }

  static String get historyTitle {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Detection History',
      AppLanguage.sinhala => 'අනාවරණ ඉතිහාසය',
      AppLanguage.tamil => 'கண்டறிதல் வரலாறு',
    };
  }

  static String get clearHistoryConfirmation {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Delete all detection history?',
      AppLanguage.sinhala => 'සියලුම අනාවරණ ඉතිහාසය මකා දමන්නද?',
      AppLanguage.tamil => 'அனைத்து கண்டறிதல் வரலாற்றையும் நீக்கவா?',
    };
  }

  static String get deleteAllHistory {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Delete All',
      AppLanguage.sinhala => 'සියල්ල මකන්න',
      AppLanguage.tamil => 'அனைத்தையும் நீக்கவும்',
    };
  }

  static String get noDetectionsYet {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'No detections yet',
      AppLanguage.sinhala => 'තවම අනාවරණයක් නැත',
      AppLanguage.tamil => 'இன்னும் கண்டறிதல்கள் இல்லை',
    };
  }

  static String get scanLeafPrompt {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Scan a coconut leaf to get started',
      AppLanguage.sinhala => 'ඉදිරියට යාමේ කොට කෝකෝ පත්‍රය ස්කෑන් කරන්න',
      AppLanguage.tamil => 'தொடங்க ஒரு தென்னை இலை ஸ்கேன் செய்யவும்',
    };
  }

  static String get askCocoBotHelp {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Ask CocoBot for more help',
      AppLanguage.sinhala => 'වැඩි උදව් සඳහා කොකෝබට අසන්න',
      AppLanguage.tamil => 'மேலும் உதவிக்கு கோகோபாட்டிடம் கேளுங்கள்',
    };
  }

  static String get scanAnotherLeaf {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Scan Another Leaf',
      AppLanguage.sinhala => 'තවත් පතක් ස්කෑන් කරන්න',
      AppLanguage.tamil => 'மற்ற இலை ஒன்றை ஸ்கேன் செய்யவும்',
    };
  }

  static String get clearAllHistoryTooltip {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Clear all history',
      AppLanguage.sinhala => 'සියලුම ඉතිහාසය මකන්න',
      AppLanguage.tamil => 'அனைத்து வரலாற்றையும் நீக்கு',
    };
  }

  // ── History Screen ────────────────────────────────────────────────────────
  static String get noHistory {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'No detection history yet',
      AppLanguage.sinhala => 'තවම අනාවරණ ඉතිහාසයක් නැත',
      AppLanguage.tamil => 'இன்னும் கண்டறிதல் வரலாறு இல்லை',
    };
  }

  static String get clearHistory {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Clear History',
      AppLanguage.sinhala => 'ඉතිහාසය මකා දමන්න',
      AppLanguage.tamil => 'வரலாற்றை நீக்கவும்',
    };
  }

  static String get deleteConfirmation {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Delete all detection history?',
      AppLanguage.sinhala => 'සියලුම අනාවරණ ඉතිහාසය මකා දමන්නද?',
      AppLanguage.tamil => 'அனைத்து கண்டறிதல் வரலாற்றையும் நீக்கவும்?',
    };
  }

  static String get cancel {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Cancel',
      AppLanguage.sinhala => 'අවලංගු කරන්න',
      AppLanguage.tamil => 'ரத்துசெய்யவும்',
    };
  }

  static String get delete {
    return switch (LocalizationService.currentLanguage) {
      AppLanguage.english => 'Delete',
      AppLanguage.sinhala => 'මකා දමන්න',
      AppLanguage.tamil => 'நீக்கவும்',
    };
  }
}
