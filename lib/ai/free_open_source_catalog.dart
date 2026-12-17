/// Curated free/open-source AI options for future integration.
/// Listing an option does not mean it is installed, downloaded, or active.
class FreeOpenSourceAiOption {
  const FreeOpenSourceAiOption({
    required this.id,
    required this.name,
    required this.kind,
    required this.license,
    required this.description,
    required this.status,
    this.modelSize,
  });

  final String id;
  final String name;
  final String kind;
  final String license;
  final String description;
  final String status;
  final String? modelSize;
}

class FreeOpenSourceAiCatalog {
  FreeOpenSourceAiCatalog._();

  static const List<FreeOpenSourceAiOption> options = [
    FreeOpenSourceAiOption(
      id: 'gemini-current',
      name: 'Gemini (मौजूदा कनेक्शन)',
      kind: 'Cloud AI · वर्तमान',
      license: 'सेवा proprietary; केवल शून्य-खर्च उपयोग की शर्त पर',
      description: 'वर्तमान Gemini integration चालू रखने के लिए। कोई paid plan, billing या paid quota इस्तेमाल नहीं होगा।',
      status: 'वर्तमान कनेक्शन; free-only नीति के अधीन',
    ),
    FreeOpenSourceAiOption(
      id: 'llama-cpp',
      name: 'llama.cpp',
      kind: 'Offline inference engine',
      license: 'MIT',
      description: 'फोन पर GGUF मॉडल चलाने का हल्का ओपन-सोर्स इंजन। Android native integration और device performance जाँचना बाकी है।',
      status: 'भविष्य का विकल्प · अभी integrate नहीं',
    ),
    FreeOpenSourceAiOption(
      id: 'qwen25-05b',
      name: 'Qwen2.5-0.5B-Instruct',
      kind: 'Offline language model',
      license: 'Apache 2.0',
      modelSize: '0.5B parameters',
      description: 'कम संसाधन वाले फोन पर शुरुआती offline परीक्षण के लिए छोटा मॉडल। वास्तविक गति/RAM परीक्षण जरूरी।',
      status: 'भविष्य का विकल्प · मॉडल डाउनलोड/इंटीग्रेशन बाकी',
    ),
    FreeOpenSourceAiOption(
      id: 'qwen25-15b',
      name: 'Qwen2.5-1.5B-Instruct',
      kind: 'Offline language model',
      license: 'Apache 2.0',
      modelSize: '1.5B parameters',
      description: 'छोटे फोन पर offline सहायक के लिए अगला परीक्षण विकल्प। वास्तविक गति/RAM परीक्षण जरूरी।',
      status: 'भविष्य का विकल्प · मॉडल डाउनलोड/इंटीग्रेशन बाकी',
    ),
    FreeOpenSourceAiOption(
      id: 'whisper-cpp',
      name: 'whisper.cpp',
      kind: 'Offline speech-to-text tool',
      license: 'MIT',
      description: 'ऑडियो को डिवाइस पर टेक्स्ट में बदलने के लिए; मॉडल फाइल और Android integration अलग से चाहिए।',
      status: 'भविष्य का टूल · अभी integrate नहीं',
    ),
    FreeOpenSourceAiOption(
      id: 'vosk',
      name: 'Vosk',
      kind: 'Offline speech recognition toolkit',
      license: 'Apache 2.0',
      description: 'हल्की offline speech recognition के लिए विकल्प; Hindi model की गुणवत्ता और आकार जाँचना बाकी।',
      status: 'भविष्य का टूल · अभी integrate नहीं',
    ),
  ];

  static FreeOpenSourceAiOption? byId(String id) {
    for (final option in options) {
      if (option.id == id) return option;
    }
    return null;
  }
}
