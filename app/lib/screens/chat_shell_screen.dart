import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../theme/veraki_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/consensus_pipeline.dart';
import '../widgets/inspection_sheet.dart';
import '../widgets/simple_markdown.dart';
import 'settings_sheet.dart';

class ChatShellScreen extends StatefulWidget {
  final ApiClient api;
  final UserProfile user;
  final List<ProviderInfo> providers;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final ValueChanged<UserProfile> onUserUpdated;
  final Future<void> Function() onLogout;

  const ChatShellScreen({
    super.key,
    required this.api,
    required this.user,
    required this.providers,
    required this.isDark,
    required this.onToggleTheme,
    required this.onUserUpdated,
    required this.onLogout,
  });

  @override
  State<ChatShellScreen> createState() => _ChatShellScreenState();
}

class _ChatShellScreenState extends State<ChatShellScreen> {
  final _promptCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  List<ConversationItem> _conversations = [];
  String? _activeConversationId;
  List<ChatMessage> _messages = [];
  bool _loadingHistory = true;
  bool _loadingMessages = false;
  bool _sending = false;
  String? _pendingPrompt;

  static const _starterPrompts = [
    (
      title: 'App für iPhone & Android 7 planen',
      prompt: 'Wie baue ich eine App für Android 7 und iPhone mit mehreren KI-Modellen?',
    ),
    (
      title: 'Rechtschreibprüfung testen',
      prompt: 'Erkläre mir, wie deine automatische Rechtschreibprüfung Fehler korrigiert.',
    ),
    (
      title: 'Wochenendtrip strukturieren',
      prompt: 'Plane mir einen entspannten 2-Tage-Kurztrip nach Hamburg.',
    ),
    (
      title: 'Schnelles Rezept vorschlagen',
      prompt: 'Gib mir ein einfaches Pasta-Rezept für 2 Personen in 20 Minuten.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    setState(() => _loadingHistory = true);
    try {
      final list = await widget.api.fetchConversations();
      if (!mounted) return;
      setState(() {
        _conversations = list;
        _loadingHistory = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadingHistory = false);
        _showToast(e.toString());
      }
    }
  }

  Future<void> _selectConversation(String id) async {
    setState(() {
      _activeConversationId = id;
      _loadingMessages = true;
      _messages = [];
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
    try {
      final msgs = await widget.api.fetchMessages(id);
      if (!mounted) return;
      setState(() {
        _messages = msgs;
        _loadingMessages = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        setState(() => _loadingMessages = false);
        _showToast(e.toString());
      }
    }
  }

  void _startNewChat() {
    setState(() {
      _activeConversationId = null;
      _messages = [];
      _pendingPrompt = null;
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _deleteConversation(ConversationItem item) async {
    try {
      await widget.api.deleteConversation(item.id);
      if (!mounted) return;
      setState(() {
        _conversations.removeWhere((c) => c.id == item.id);
        if (_activeConversationId == item.id) {
          _activeConversationId = null;
          _messages = [];
        }
      });
    } catch (e) {
      _showToast(e.toString());
    }
  }

  Future<void> _send([String? overrideText]) async {
    final text = (overrideText ?? _promptCtrl.text).trim();
    if (text.isEmpty || _sending) return;

    if (overrideText == null) _promptCtrl.clear();
    setState(() {
      _sending = true;
      _pendingPrompt = text;
    });
    _scrollToBottom();

    try {
      final result = await widget.api.sendMessage(
        conversationId: _activeConversationId,
        content: text,
        providers: widget.user.preferredProviders,
        autoProofread: widget.user.autoProofread,
      );
      if (!mounted) return;
      setState(() {
        _activeConversationId = result.conversation.id;
        _messages = [..._messages, result.userMessage, result.assistantMessage];
        _pendingPrompt = null;
        _sending = false;
      });
      _loadConversations();
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _pendingPrompt = null;
      });
      _showToast(e.toString());
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 180,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openSettings() {
    showSettingsSheet(
      context: context,
      api: widget.api,
      user: widget.user,
      providers: widget.providers,
      isDark: widget.isDark,
      onToggleTheme: widget.onToggleTheme,
      onUserUpdated: widget.onUserUpdated,
      onLogout: widget.onLogout,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: context.vkBg,
      drawer: isWide
          ? null
          : Drawer(
              width: 300,
              backgroundColor: context.vkSidebar,
              child: SafeArea(child: _buildSidebar()),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              SizedBox(
                width: 280,
                child: _buildSidebar(),
              ),
            Expanded(
              child: Column(
                children: [
                  _buildTopBar(isWide),
                  Expanded(
                    child: _loadingMessages
                        ? Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.vkAccent,
                            ),
                          )
                        : (_messages.isEmpty && !_sending)
                            ? _buildEmptyWelcome()
                            : _buildMessageList(),
                  ),
                  _buildComposer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _conversations
        : _conversations.where((c) => c.title.toLowerCase().contains(q)).toList();

    return Container(
      decoration: BoxDecoration(
        color: context.vkSidebar,
        border: Border(right: BorderSide(color: context.vkBorder)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
            child: Row(
              children: [
                const VeraBrandMark(size: 30),
                const SizedBox(width: 10),
                Text(
                  'VeraKI',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: context.vkInk,
                    letterSpacing: -0.35,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Neuer Chat',
                  icon: Icon(Icons.edit_square, size: 19, color: context.vkInk),
                  onPressed: _startNewChat,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _startNewChat,
                style: OutlinedButton.styleFrom(
                  backgroundColor: context.vkSurface,
                  minimumSize: const Size(0, 40),
                  side: BorderSide(color: context.vkBorder),
                ),
                icon: Icon(Icons.add_rounded, size: 18, color: context.vkAccent),
                label: Text(
                  'Neuer Chat',
                  style: TextStyle(color: context.vkInk, fontSize: 13.5),
                ),
              ),
            ),
          ),
          if (_conversations.length >= 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Chats durchsuchen…',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  prefixIcon: Icon(Icons.search_rounded, size: 17, color: context.vkMuted),
                  fillColor: context.vkBg,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: _loadingHistory
                ? Center(
                    child: CircularProgressIndicator(strokeWidth: 2, color: context.vkAccent),
                  )
                : filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          q.isEmpty
                              ? 'Deine gespeicherten Chats erscheinen hier automatisch.'
                              : 'Keine passenden Chats gefunden.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: context.vkMuted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final active = item.id == _activeConversationId;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 3),
                            decoration: BoxDecoration(
                              color: active ? context.vkSurface : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: active ? Border.all(color: context.vkBorder) : null,
                            ),
                            child: ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                  color: context.vkInk,
                                ),
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: context.vkMuted.withValues(alpha: 0.75),
                                ),
                                tooltip: 'Chat löschen',
                                onPressed: () => _deleteConversation(item),
                              ),
                              onTap: () => _selectConversation(item.id),
                            ),
                          );
                        },
                      ),
          ),
          Divider(height: 1, color: context.vkBorder),
          InkWell(
            onTap: _openSettings,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: context.vkAccentSoft,
                    child: Text(
                      widget.user.initials,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: context.vkAccentInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.user.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.vkInk,
                          ),
                        ),
                        Text(
                          widget.user.identifier,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: context.vkMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.settings_outlined, size: 18, color: context.vkMuted),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool isWide) {
    final activeTitle = _conversations
        .where((c) => c.id == _activeConversationId)
        .map((c) => c.title)
        .firstOrNull;

    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.vkBg,
        border: Border(bottom: BorderSide(color: context.vkBorder)),
      ),
      child: Row(
        children: [
          if (!isWide)
            IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          Expanded(
            child: Text(
              activeTitle ?? 'Neue Anfrage',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.vkInk,
                letterSpacing: -0.2,
              ),
            ),
          ),
          // Active models compact indicator
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _openSettings,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.vkSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.vkBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final id in widget.user.preferredProviders) ...[
                    ProviderDot(providerId: id, size: 7),
                    const SizedBox(width: 4),
                  ],
                  const SizedBox(width: 2),
                  Text(
                    '${widget.user.preferredProviders.length} aktiv',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: context.vkInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: widget.isDark ? 'Heller Modus' : 'Dunkler Modus',
            icon: Icon(
              widget.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 19,
              color: context.vkMuted,
            ),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWelcome() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              const VeraBrandMark(size: 52),
              const SizedBox(height: 18),
              Text(
                'Wobei darf VeraKI helfen?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: context.vkInk,
                  letterSpacing: -0.65,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Deine Nachricht geht parallel an Lovable AI, ChatGPT, Claude und DeepSeek. Du erhältst die zuverlässigste Antwort — automatisch geprüft und korrigiert.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.5, height: 1.5, color: context.vkMuted),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final s in _starterPrompts)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _send(s.prompt),
                      child: Container(
                        width: 310,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.vkSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: context.vkBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: context.vkInk,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              s.prompt,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: context.vkMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageList() {
    final itemCount = _messages.length + (_pendingPrompt != null ? 2 : 0);

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        Widget child;
        if (index < _messages.length) {
          child = _buildMessageItem(_messages[index]);
        } else if (index == _messages.length && _pendingPrompt != null) {
          child = _UserBubble(text: _pendingPrompt!);
        } else {
          child = ConsensusPipelineCard(
            activeProviders: widget.user.preferredProviders,
            autoProofread: widget.user.autoProofread,
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildMessageItem(ChatMessage msg) {
    if (msg.isUser) return _UserBubble(text: msg.content);

    final proof = msg.proofread;
    final errorCount = proof?.errorCount ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: VeraBrandMark(size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header verification strip
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'VeraKI',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.vkInk,
                      ),
                    ),
                    if (msg.winnerProviderName != null)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => showMessageInspectionSheet(context, msg, initialTab: 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: context.vkAccentSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ProviderDot(providerId: msg.winnerProviderId ?? 'claude', size: 6.5),
                              const SizedBox(width: 5),
                              Text(
                                'Beste Antwort: ${msg.winnerProviderName}${msg.consensusScore != null ? " · ${msg.consensusScore!.round()}% Konsens" : ""}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.vkAccentInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (proof != null && proof.checked)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => showMessageInspectionSheet(context, msg, initialTab: 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: context.vkSuccessSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.spellcheck_rounded, size: 13, color: VeraColors.success),
                              const SizedBox(width: 4),
                              Text(
                                errorCount == 0
                                    ? 'Geprüft · fehlerfrei'
                                    : errorCount == 1
                                        ? '1 Fehler korrigiert'
                                        : '$errorCount Fehler korrigiert',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: VeraColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.vkSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.vkBorder),
                  ),
                  child: SimpleMarkdown(text: msg.content),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: msg.content));
                        _showToast('Antwort kopiert.');
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: context.vkMuted,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      label: const Text('Kopieren', style: TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(width: 6),
                    TextButton.icon(
                      onPressed: () => showMessageInspectionSheet(context, msg, initialTab: 0),
                      style: TextButton.styleFrom(
                        foregroundColor: context.vkMuted,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.compare_arrows_rounded, size: 15),
                      label: Text(
                        '${msg.providerRuns.length} Antworten vergleichen',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: context.vkBg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  color: context.vkSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.vkBorder),
                  boxShadow: context.isDark
                      ? []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promptCtrl,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Stelle eine Frage an alle aktiven KI-Modelle…',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      style: IconButton.styleFrom(
                        backgroundColor: context.vkAccent,
                        foregroundColor:
                            context.isDark ? const Color(0xFF06211C) : Colors.white,
                        minimumSize: const Size(42, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _sending
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.isDark ? const Color(0xFF06211C) : Colors.white,
                              ),
                            )
                          : const Icon(Icons.arrow_upward_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Antworten werden automatisch verglichen & ${widget.user.autoProofread ? "auf Rechtschreibung geprüft" : "direkt angezeigt"}. Im Konto gespeichert.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.2, color: context.vkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final String text;
  const _UserBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: context.vkAccent,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(5),
          ),
        ),
        child: SelectableText(
          text,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.48,
            color: context.isDark ? const Color(0xFF06211C) : Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
