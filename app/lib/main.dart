import 'package:flutter/material.dart';
import 'models/models.dart';
import 'screens/auth_screen.dart';
import 'screens/chat_shell_screen.dart';
import 'services/api_client.dart';
import 'theme/veraki_theme.dart';
import 'widgets/brand_mark.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VeraKiApp());
}

class VeraKiApp extends StatefulWidget {
  const VeraKiApp({super.key});

  @override
  State<VeraKiApp> createState() => _VeraKiAppState();
}

class _VeraKiAppState extends State<VeraKiApp> {
  final ApiClient _api = ApiClient();

  bool _initializing = true;
  bool _isDark = false;
  ApiMeta? _meta;
  UserProfile? _user;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _api.init();

    // Load provider & auth modes metadata (non-blocking)
    try {
      final meta = await _api.fetchMeta();
      _meta = meta;
    } catch (_) {}

    // Restore authenticated session strictly from backend validation
    if (_api.hasToken) {
      try {
        final user = await _api.fetchMe();
        _user = user;
      } catch (_) {
        await _api.setToken(null);
        _user = null;
      }
    }

    if (mounted) setState(() => _initializing = false);
  }

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
  }

  Future<void> _logout() async {
    await _api.logout();
    if (mounted) setState(() => _user = null);
  }

  List<ProviderInfo> get _providers {
    if (_meta != null && _meta!.providers.isNotEmpty) return _meta!.providers;
    return const [
      ProviderInfo(
        id: 'lovable',
        name: 'Lovable AI',
        vendor: 'Lovable Gateway',
        model: 'google/gemini-2.5-flash',
        configured: false,
        description: 'Schnelle, strukturierte Antworten für Alltag, Planung und Code.',
      ),
      ProviderInfo(
        id: 'chatgpt',
        name: 'ChatGPT',
        vendor: 'OpenAI',
        model: 'gpt-4o-mini',
        configured: false,
        description: 'Ausgewogene Erklärungen und starkes Allgemeinwissen.',
      ),
      ProviderInfo(
        id: 'claude',
        name: 'Claude',
        vendor: 'Anthropic',
        model: 'claude-3-5-sonnet-latest',
        configured: false,
        description: 'Präzise Formulierungen, logische Tiefe und hohe Verlässlichkeit.',
      ),
      ProviderInfo(
        id: 'deepseek',
        name: 'DeepSeek',
        vendor: 'DeepSeek',
        model: 'deepseek-chat',
        configured: false,
        description: 'Stark bei Analysen, Mathematik und technischer Detailtiefe.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VeraKI — Verlässliche Multi-KI',
      debugShowCheckedModeBanner: false,
      theme: VeraTheme.light(),
      darkTheme: VeraTheme.dark(),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: _initializing
          ? Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VeraBrandMark(size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'VeraKI',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: _isDark ? VeraColors.darkInk : VeraColors.lightInk,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ),
              ),
            )
          : _user == null
              ? AuthScreen(
                  api: _api,
                  meta: _meta,
                  isDark: _isDark,
                  onToggleTheme: _toggleTheme,
                  onAuthenticated: (user) => setState(() => _user = user),
                )
              : ChatShellScreen(
                  api: _api,
                  user: _user!,
                  providers: _providers,
                  isDark: _isDark,
                  onToggleTheme: _toggleTheme,
                  onUserUpdated: (user) => setState(() => _user = user),
                  onLogout: _logout,
                ),
    );
  }
}
