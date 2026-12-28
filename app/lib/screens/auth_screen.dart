import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../theme/veraki_theme.dart';
import '../widgets/brand_mark.dart';

class AuthScreen extends StatefulWidget {
  final ApiClient api;
  final ApiMeta? meta;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final ValueChanged<UserProfile> onAuthenticated;

  const AuthScreen({
    super.key,
    required this.api,
    required this.meta,
    required this.isDark,
    required this.onToggleTheme,
    required this.onAuthenticated,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // 0 = E-Mail, 1 = Telefonnummer
  int _methodTab = 0;
  bool _isRegister = false;
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;
  String? _infoBanner;

  // Email controllers
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  // Phone OTP controllers
  final _phoneCtrl = TextEditingController(text: '+49 ');
  final _otpCtrl = TextEditingController();
  final _phoneNameCtrl = TextEditingController();
  bool _otpSent = false;
  String? _demoOtpCode;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _phoneNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;
    final name = _nameCtrl.text.trim();

    if (_isRegister && name.length < 2) {
      setState(() => _error = 'Bitte gib deinen Namen ein (mindestens 2 Zeichen).');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _error = 'Bitte gib eine gültige E-Mail-Adresse ein.');
      return;
    }
    if (_isRegister && pass.length < 8) {
      setState(() => _error = 'Das Passwort muss mindestens 8 Zeichen lang sein.');
      return;
    }
    if (pass.isEmpty) {
      setState(() => _error = 'Bitte gib dein Passwort ein.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _infoBanner = null;
    });

    try {
      final user = _isRegister
          ? await widget.api.registerWithEmail(
              displayName: name,
              email: email,
              password: pass,
            )
          : await widget.api.loginWithEmail(email: email, password: pass);
      if (mounted) widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 8) {
      setState(() => _error = 'Bitte gib eine gültige Telefonnummer ein.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _infoBanner = null;
    });
    try {
      final res = await widget.api.requestPhoneOtp(phone);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _demoOtpCode = res.demoCode;
        _infoBanner = res.deliveryMode == 'demo' && res.demoCode != null
            ? 'Demo-SMS-Code (kein SMS-Dienst konfiguriert): ${res.demoCode}'
            : 'Bestätigungscode wurde per SMS an ${res.phone} gesendet.';
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Bitte gib den 6-stelligen SMS-Code ein.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await widget.api.verifyPhoneOtp(
        phone: _phoneCtrl.text.trim(),
        code: code,
        displayName: _phoneNameCtrl.text.trim(),
      );
      if (mounted) widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSocial(String provider) async {
    setState(() {
      _busy = true;
      _error = null;
      _infoBanner = null;
    });
    try {
      final user = provider == 'google'
          ? await widget.api.loginWithGoogle()
          : await widget.api.loginWithFacebook();
      if (mounted) widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 920;

    return Scaffold(
      backgroundColor: context.vkBg,
      body: SafeArea(
        child: isWide
            ? Row(
                children: [
                  Expanded(flex: 5, child: _BrandOverviewPane(isDark: widget.isDark)),
                  Expanded(
                    flex: 6,
                    child: Stack(
                      children: [
                        Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: _buildAuthCard(),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 16,
                          right: 16,
                          child: IconButton(
                            tooltip: widget.isDark ? 'Heller Modus' : 'Dunkler Modus',
                            icon: Icon(
                              widget.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                              color: context.vkMuted,
                            ),
                            onPressed: widget.onToggleTheme,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const VeraBrandMark(size: 38),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'VeraKI',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: context.vkInk,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      Text(
                                        'Vier KIs. Eine geprüfte Antwort.',
                                        style: TextStyle(fontSize: 12.5, color: context.vkMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    widget.isDark
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                    color: context.vkMuted,
                                  ),
                                  onPressed: widget.onToggleTheme,
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            _buildAuthCard(),
                            const SizedBox(height: 18),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 6,
                              children: const [
                                _MiniModelPill(id: 'lovable', name: 'Lovable AI'),
                                _MiniModelPill(id: 'chatgpt', name: 'ChatGPT'),
                                _MiniModelPill(id: 'claude', name: 'Claude'),
                                _MiniModelPill(id: 'deepseek', name: 'DeepSeek'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildAuthCard() {
    final googleMode = widget.meta?.authModes['google'] ?? 'demo';
    final fbMode = widget.meta?.authModes['facebook'] ?? 'demo';

    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: context.vkSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.vkBorder),
        boxShadow: context.isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isRegister ? 'Konto erstellen' : 'Bei VeraKI anmelden',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: context.vkInk,
              letterSpacing: -0.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Melde dich an, damit deine Chats und geprüften Antworten auf iPhone, Android und Computer immer sicher gespeichert sind.',
            style: TextStyle(fontSize: 13.5, height: 1.45, color: context.vkMuted),
          ),
          const SizedBox(height: 20),

          // Social Sign-In buttons (Google & Facebook)
          OutlinedButton(
            onPressed: _busy ? null : () => _handleSocial('google'),
            style: OutlinedButton.styleFrom(
              backgroundColor: context.vkSurface,
              side: BorderSide(color: context.vkBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SocialMark(provider: 'google', size: 19),
                const SizedBox(width: 10),
                Text(
                  'Mit Google fortfahren${googleMode == "demo" ? " (Demo)" : ""}',
                  style: TextStyle(color: context.vkInk, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _busy ? null : () => _handleSocial('facebook'),
            style: OutlinedButton.styleFrom(
              backgroundColor: context.vkSurface,
              side: BorderSide(color: context.vkBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SocialMark(provider: 'facebook', size: 19),
                const SizedBox(width: 10),
                Text(
                  'Mit Facebook fortfahren${fbMode == "demo" ? " (Demo)" : ""}',
                  style: TextStyle(color: context.vkInk, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: Divider(color: context.vkBorder)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'oder direkt mit',
                  style: TextStyle(fontSize: 12, color: context.vkMuted),
                ),
              ),
              Expanded(child: Divider(color: context.vkBorder)),
            ],
          ),
          const SizedBox(height: 16),

          // Method switcher: E-Mail | Telefonnummer
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.vkSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    label: 'E-Mail',
                    icon: Icons.mail_outline_rounded,
                    selected: _methodTab == 0,
                    onTap: () => setState(() {
                      _methodTab = 0;
                      _error = null;
                      _infoBanner = null;
                    }),
                  ),
                ),
                Expanded(
                  child: _SegmentButton(
                    label: 'Telefonnummer',
                    icon: Icons.phone_android_rounded,
                    selected: _methodTab == 1,
                    onTap: () => setState(() {
                      _methodTab = 1;
                      _error = null;
                      _infoBanner = null;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.vkDangerSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, size: 17, color: VeraColors.danger),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(fontSize: 12.5, color: VeraColors.danger),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (_infoBanner != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.vkAccentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.sms_outlined, size: 17, color: context.vkAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _infoBanner!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: context.vkAccentInk,
                      ),
                    ),
                  ),
                  if (_demoOtpCode != null)
                    TextButton(
                      onPressed: () => setState(() => _otpCtrl.text = _demoOtpCode!),
                      child: const Text('Übernehmen'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (_methodTab == 0) _buildEmailForm() else _buildPhoneForm(),
        ],
      ),
    );
  }

  Widget _buildEmailForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isRegister) ...[
          TextField(
            controller: _nameCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Vollständiger Name',
              hintText: 'z. B. Lukas Weber',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'E-Mail-Adresse',
            hintText: 'name@beispiel.de',
            prefixIcon: Icon(Icons.alternate_email_rounded, size: 19),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwordCtrl,
          obscureText: _obscurePassword,
          onSubmitted: (_) => _submitEmail(),
          decoration: InputDecoration(
            labelText: 'Passwort',
            hintText: _isRegister ? 'Mindestens 8 Zeichen' : 'Dein Passwort',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 19,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _submitEmail,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(_isRegister ? 'Kostenlos registrieren' : 'Anmelden'),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _isRegister ? 'Schon ein Konto?' : 'Noch kein Konto?',
              style: TextStyle(fontSize: 13, color: context.vkMuted),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _isRegister = !_isRegister;
                        _error = null;
                      }),
              child: Text(_isRegister ? 'Anmelden' : 'Registrieren'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPhoneForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          enabled: !_otpSent,
          decoration: const InputDecoration(
            labelText: 'Telefonnummer',
            hintText: '+49 170 1234567',
            prefixIcon: Icon(Icons.phone_outlined, size: 19),
          ),
        ),
        if (_otpSent) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _otpCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            onSubmitted: (_) => _verifyOtp(),
            decoration: const InputDecoration(
              labelText: '6-stelliger SMS-Code',
              hintText: '123456',
              counterText: '',
              prefixIcon: Icon(Icons.pin_outlined, size: 19),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Name (optional für neue Konten)',
              hintText: 'z. B. Maria Becker',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : (_otpSent ? _verifyOtp : _requestOtp),
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(_otpSent ? 'Code bestätigen & starten' : 'SMS-Code anfordern'),
        ),
        if (_otpSent) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _otpSent = false;
                      _otpCtrl.clear();
                      _demoOtpCode = null;
                      _infoBanner = null;
                    }),
            child: const Text('Andere Telefonnummer verwenden'),
          ),
        ],
      ],
    );
  }
}

class _BrandOverviewPane extends StatelessWidget {
  final bool isDark;
  const _BrandOverviewPane({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 52, vertical: 44),
      decoration: BoxDecoration(
        color: context.vkSidebar,
        border: Border(right: BorderSide(color: context.vkBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const VeraBrandMark(size: 38),
              const SizedBox(width: 12),
              Text(
                'VeraKI',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: context.vkInk,
                  letterSpacing: -0.45,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            'Eine Frage.\nVier KI-Modelle.\nEine geprüfte Antwort.',
            style: TextStyle(
              fontSize: 40,
              height: 1.09,
              fontWeight: FontWeight.w800,
              color: context.vkInk,
              letterSpacing: -1.1,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'VeraKI fragt Lovable AI, ChatGPT, Claude und DeepSeek gleichzeitig an, wählt die zuverlässigste Antwort aus und korrigiert Rechtschreib- sowie Grammatikfehler automatisch vor der Ausgabe.',
            style: TextStyle(fontSize: 15.5, height: 1.55, color: context.vkMuted),
          ),
          const SizedBox(height: 30),
          const _FeatureRow(
            number: '01',
            title: 'Parallele KI-Abfrage',
            subtitle: 'Lovable AI, ChatGPT, Claude & DeepSeek arbeiten gleichzeitig an deiner Frage.',
          ),
          const SizedBox(height: 16),
          const _FeatureRow(
            number: '02',
            title: 'Konsens-Auswahl',
            subtitle: 'Alle Antworten werden auf Übereinstimmung, Klarheit und Vollständigkeit verglichen.',
          ),
          const SizedBox(height: 16),
          const _FeatureRow(
            number: '03',
            title: 'Rechtschreib- & Grammatikprüfung',
            subtitle: 'Gefundene Fehler werden automatisch behoben und im Prüfprotokoll dokumentiert.',
          ),
          const Spacer(),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: const [
              _MiniModelPill(id: 'lovable', name: 'Lovable AI'),
              _MiniModelPill(id: 'chatgpt', name: 'ChatGPT'),
              _MiniModelPill(id: 'claude', name: 'Claude'),
              _MiniModelPill(id: 'deepseek', name: 'DeepSeek'),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Verfügbar für iPhone, Android (ab Android 7.0) und Computer · Alle Chats synchronisiert.',
            style: TextStyle(fontSize: 12.5, color: context.vkMuted),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  const _FeatureRow({required this.number, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.vkAccentSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: context.vkAccentInk,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: context.vkInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, height: 1.4, color: context.vkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? context.vkSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected && !context.isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: selected ? context.vkInk : context.vkMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? context.vkInk : context.vkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniModelPill extends StatelessWidget {
  final String id;
  final String name;
  const _MiniModelPill({required this.id, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.vkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.vkBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProviderDot(providerId: id, size: 7),
          const SizedBox(width: 6),
          Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.vkInk,
            ),
          ),
        ],
      ),
    );
  }
}
