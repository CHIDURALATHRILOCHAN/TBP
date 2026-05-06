class LocalizationService {
  static String currentLanguage = 'en';

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'greet': 'Good Morning,',
      'test_avail': 'Available Tests',
      'start_test': 'START TEST',
      'situp_title': 'Sit-up Test',
      'situp_desc': 'Core Strength',
      'jump_title': 'Vertical Jump',
      'jump_desc': 'Explosive Power',
      'shuttle_title': 'Shuttle Run',
      'shuttle_desc': 'Agility & Speed',
      'talent_index': 'Talent Index',
      'how_perform': 'How to Perform',
      'camera_guide': 'Camera Positioning',
    },
    'hi': {
      'greet': 'नमस्ते,',
      'test_avail': 'उपलब्ध परीक्षण',
      'start_test': 'परीक्षण शुरू करें',
      'situp_title': 'सिट-अप टेस्ट',
      'situp_desc': 'कोर स्ट्रेंथ',
      'jump_title': 'वर्टिकल जंप',
      'jump_desc': 'विस्फोटक शक्ति',
      'shuttle_title': 'शटल रन',
      'shuttle_desc': 'गतिशीलता और चाल',
      'talent_index': 'टैलेंट इंडेक्स',
      'how_perform': 'कैसे करें',
      'camera_guide': 'कैमरा पोजीशन',
    }
  };

  static String t(String key) {
    return _localizedValues[currentLanguage]?[key] ?? key;
  }

  static void setLanguage(String lang) {
    currentLanguage = lang;
  }
}
