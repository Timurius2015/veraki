import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../theme/veraki_theme.dart';
import '../widgets/brand_mark.dart';

Future<void> showSettingsSheet({
  required BuildContext context,
  required ApiClient api,
  required UserProfile user,
  required List<ProviderInfo> providers,
  required bool isDark,
  required VoidCallback onToggleTheme,
  required ValueChanged<UserProfile> onUserUpdated,
  required Future<void> Function() onLogout,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SettingsSheet(
      api: api,
      user: user,
      providers: providers,
      isDark: isDark,
      onToggleTheme: onToggleTheme,
      onUserUpdated: onUserUpdated,
      onLogout: onLogout,
    ),
  );
}

class _SettingsSheet extends StatefulWidget {
  final ApiClient api;
  final UserProfile user;
  final List<ProviderInfo> providers;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final ValueChanged<UserProfile> onUserUpdated;
  final Future<void> Function() onLogout;

  const _SettingsSheet({
    required this.api,
    required this.user,
    required this.providers,
    required this.isDark,
    required this.onToggleTheme,
    required this.onUserUpdated,
    required this.onLogout,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late Set<String> _selectedProviders;
  late bool _autoProofread;
  late TextEditingController _serverCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedProviders = widget.user.preferredProviders.toSet();
    _autoProofread = widget.user.autoProofread;
    _serverCtrl = TextEditingController(text: widget.api.baseUrl);
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selectedProviders.isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.api.setBaseUrl(_serverCtrl.text);
      final updated = await widget.api.updatePreferences(
        preferredProviders: _selectedProviders.toList(),
        autoProofread: _autoProofread,
      );
      widget.onUserUpdated(updated);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Einstellungen gespeichert.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.88;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH, maxWidth: 620),
      decoration: BoxDecoration(
        color: context.vkBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: context.vkBorder),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: context.vkBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Text(
                  'Konto & KI-Einstellungen',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.vkInk,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.vkBorder),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Account card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.vkSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.vkBorder),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: context.vkAccentSoft,
                        child: Text(
                          widget.user.initials,
                          style: TextStyle(
                            color: context.vkAccentInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.user.displayName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: context.vkInk,
                              ),
                            ),
                            Text(
                              '${widget.user.identifier} · via ${widget.user.authProviderLabel}',
                              style: TextStyle(fontSize: 12.5, color: context.vkMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  'Aktive KI-Modelle',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.vkInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Alle aktivierten Modelle antworten gleichzeitig auf jede Nachricht.',
                  style: TextStyle(fontSize: 12.5, color: context.vkMuted),
                ),
                const SizedBox(height: 10),
                for (final p in widget.providers)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: context.vkSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.vkBorder),
                    ),
                    child: CheckboxListTile(
                      value: _selectedProviders.contains(p.id),
                      activeColor: context.vkAccent,
                      title: Row(
                        children: [
                          ProviderDot(providerId: p.id, size: 9),
                          const SizedBox(width: 8),
                          Text(
                            p.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: context.vkInk,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: p.configured ? context.vkSuccessSoft : context.vkSubtle,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              p.configured ? 'Live' : 'Demo',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: p.configured ? VeraColors.success : context.vkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        p.description,
                        style: TextStyle(fontSize: 12, color: context.vkMuted),
                      ),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedProviders.add(p.id);
                          } else if (_selectedProviders.length > 1) {
                            _selectedProviders.remove(p.id);
                          }
                        });
                      },
                    ),
                  ),

                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: context.vkSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.vkBorder),
                  ),
                  child: SwitchListTile(
                    value: _autoProofread,
                    activeThumbColor: context.vkAccent,
                    title: Text(
                      'Automatische Rechtschreibprüfung',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.vkInk,
                      ),
                    ),
                    subtitle: Text(
                      'Prüft jede KI-Antwort vor der Ausgabe auf Rechtschreibung, Grammatik und Zeichensetzung.',
                      style: TextStyle(fontSize: 12, color: context.vkMuted),
                    ),
                    onChanged: (v) => setState(() => _autoProofread = v),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: context.vkSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.vkBorder),
                  ),
                  child: SwitchListTile(
                    value: widget.isDark,
                    activeThumbColor: context.vkAccent,
                    title: Text(
                      'Dunkler Modus',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.vkInk,
                      ),
                    ),
                    onChanged: (_) => widget.onToggleTheme(),
                  ),
                ),

                const SizedBox(height: 18),
                Text(
                  'Backend-Server (optional)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.vkInk,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _serverCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Leer lassen für gleiche Domain oder z. B. http://192.168.1.10:3001',
                    prefixIcon: Icon(Icons.dns_outlined, size: 18),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Android-Mindestanforderung: Android 7.0 (Nougat, API 24) · iOS & Web synchronisiert.',
                  style: TextStyle(fontSize: 11.5, color: context.vkMuted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.vkBorder)),
            ),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await widget.onLogout();
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18, color: VeraColors.danger),
                  label: const Text('Abmelden', style: TextStyle(color: VeraColors.danger)),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Speichern'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
