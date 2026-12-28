class UserProfile {
  final String id;
  final String displayName;
  final String? email;
  final String? phone;
  final String authProvider;
  final String? avatarUrl;
  final List<String> preferredProviders;
  final bool autoProofread;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.phone,
    required this.authProvider,
    this.avatarUrl,
    required this.preferredProviders,
    required this.autoProofread,
    required this.createdAt,
  });

  String get authProviderLabel {
    switch (authProvider) {
      case 'google':
        return 'Google';
      case 'facebook':
        return 'Facebook';
      case 'phone':
        return 'Telefonnummer';
      default:
        return 'E-Mail';
    }
  }

  String get identifier => email ?? phone ?? authProviderLabel;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'VK';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['preferredProviders'];
    final providers = rawProviders is List
        ? rawProviders.map((e) => e.toString()).toList()
        : const ['lovable', 'chatgpt', 'claude', 'deepseek'];

    return UserProfile(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? 'Nutzer',
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      authProvider: json['authProvider']?.toString() ?? 'email',
      avatarUrl: json['avatarUrl']?.toString(),
      preferredProviders: providers,
      autoProofread: json['autoProofread'] != false,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class ProviderInfo {
  final String id;
  final String name;
  final String vendor;
  final String model;
  final bool configured;
  final String description;

  const ProviderInfo({
    required this.id,
    required this.name,
    required this.vendor,
    required this.model,
    required this.configured,
    required this.description,
  });

  factory ProviderInfo.fromJson(Map<String, dynamic> json) => ProviderInfo(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        vendor: json['vendor']?.toString() ?? '',
        model: json['model']?.toString() ?? '',
        configured: json['configured'] == true,
        description: json['description']?.toString() ?? '',
      );
}

class CorrectionItem {
  final String original;
  final String corrected;
  final String category;
  final String reason;

  const CorrectionItem({
    required this.original,
    required this.corrected,
    required this.category,
    required this.reason,
  });

  factory CorrectionItem.fromJson(Map<String, dynamic> json) => CorrectionItem(
        original: json['original']?.toString() ?? '',
        corrected: json['corrected']?.toString() ?? '',
        category: json['category']?.toString() ?? 'Rechtschreibung',
        reason: json['reason']?.toString() ?? '',
      );
}

class ProofreadResult {
  final bool checked;
  final String originalText;
  final String correctedText;
  final List<CorrectionItem> corrections;
  final int errorCount;
  final String engine;
  final String summary;

  const ProofreadResult({
    required this.checked,
    required this.originalText,
    required this.correctedText,
    required this.corrections,
    required this.errorCount,
    required this.engine,
    required this.summary,
  });

  factory ProofreadResult.fromJson(Map<String, dynamic> json) {
    final list = (json['corrections'] as List?)
            ?.map((e) => CorrectionItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        const [];
    return ProofreadResult(
      checked: json['checked'] == true,
      originalText: json['originalText']?.toString() ?? '',
      correctedText: json['correctedText']?.toString() ?? '',
      corrections: list,
      errorCount: (json['errorCount'] as num?)?.toInt() ?? list.length,
      engine: json['engine']?.toString() ?? 'internal-de',
      summary: json['summary']?.toString() ?? '',
    );
  }
}

class EvaluatedProviderRun {
  final String providerId;
  final String providerName;
  final String model;
  final String text;
  final int latencyMs;
  final String mode;
  final bool ok;
  final String? error;
  final int totalScore;
  final int agreementScore;
  final int clarityScore;
  final int completenessScore;
  final num spellingPenalty;
  final bool isWinner;
  final String rationale;

  const EvaluatedProviderRun({
    required this.providerId,
    required this.providerName,
    required this.model,
    required this.text,
    required this.latencyMs,
    required this.mode,
    required this.ok,
    this.error,
    required this.totalScore,
    required this.agreementScore,
    required this.clarityScore,
    required this.completenessScore,
    required this.spellingPenalty,
    required this.isWinner,
    required this.rationale,
  });

  factory EvaluatedProviderRun.fromJson(Map<String, dynamic> json) => EvaluatedProviderRun(
        providerId: json['providerId']?.toString() ?? '',
        providerName: json['providerName']?.toString() ?? '',
        model: json['model']?.toString() ?? '',
        text: json['text']?.toString() ?? '',
        latencyMs: (json['latencyMs'] as num?)?.toInt() ?? 0,
        mode: json['mode']?.toString() ?? 'demo',
        ok: json['ok'] == true,
        error: json['error']?.toString(),
        totalScore: (json['totalScore'] as num?)?.toInt() ?? 0,
        agreementScore: (json['agreementScore'] as num?)?.toInt() ?? 0,
        clarityScore: (json['clarityScore'] as num?)?.toInt() ?? 0,
        completenessScore: (json['completenessScore'] as num?)?.toInt() ?? 0,
        spellingPenalty: (json['spellingPenalty'] as num?) ?? 0,
        isWinner: json['isWinner'] == true,
        rationale: json['rationale']?.toString() ?? '',
      );
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String role;
  final String content;
  final String? rawWinnerContent;
  final String? winnerProviderId;
  final String? winnerProviderName;
  final double? consensusScore;
  final String? selectionReason;
  final ProofreadResult? proofread;
  final List<EvaluatedProviderRun> providerRuns;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.rawWinnerContent,
    this.winnerProviderId,
    this.winnerProviderName,
    this.consensusScore,
    this.selectionReason,
    this.proofread,
    this.providerRuns = const [],
    required this.createdAt,
  });

  bool get isUser => role == 'user';

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final runs = (json['providerRuns'] as List?)
            ?.map((e) => EvaluatedProviderRun.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        const [];
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      role: json['role']?.toString() ?? 'assistant',
      content: json['content']?.toString() ?? '',
      rawWinnerContent: json['rawWinnerContent']?.toString(),
      winnerProviderId: json['winnerProviderId']?.toString(),
      winnerProviderName: json['winnerProviderName']?.toString(),
      consensusScore: (json['consensusScore'] as num?)?.toDouble(),
      selectionReason: json['selectionReason']?.toString(),
      proofread: json['proofread'] is Map
          ? ProofreadResult.fromJson(Map<String, dynamic>.from(json['proofread'] as Map))
          : null,
      providerRuns: runs,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class ConversationItem {
  final String id;
  final String title;
  final DateTime updatedAt;
  final int messageCount;
  final String lastMessagePreview;

  const ConversationItem({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messageCount,
    required this.lastMessagePreview,
  });

  factory ConversationItem.fromJson(Map<String, dynamic> json) => ConversationItem(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? 'Neuer Chat',
        updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
        messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
        lastMessagePreview: json['lastMessagePreview']?.toString() ?? '',
      );
}

class ApiMeta {
  final List<ProviderInfo> providers;
  final Map<String, String> authModes;
  final String proofreaderEngine;

  const ApiMeta({
    required this.providers,
    required this.authModes,
    required this.proofreaderEngine,
  });

  factory ApiMeta.fromJson(Map<String, dynamic> json) {
    final providers = (json['providers'] as List?)
            ?.map((e) => ProviderInfo.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        const [];
    final authMap = <String, String>{};
    if (json['authProviders'] is Map) {
      final raw = json['authProviders'] as Map;
      for (final key in raw.keys) {
        final v = raw[key];
        if (v is Map && v['mode'] != null) {
          authMap[key.toString()] = v['mode'].toString();
        }
      }
    }
    return ApiMeta(
      providers: providers,
      authModes: authMap,
      proofreaderEngine: (json['proofreader'] is Map)
          ? (json['proofreader']['engine']?.toString() ?? 'internal-de')
          : 'internal-de',
    );
  }
}
