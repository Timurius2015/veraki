import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/veraki_theme.dart';
import 'brand_mark.dart';

class ConsensusPipelineCard extends StatefulWidget {
  final List<String> activeProviders;
  final bool autoProofread;

  const ConsensusPipelineCard({
    super.key,
    required this.activeProviders,
    required this.autoProofread,
  });

  @override
  State<ConsensusPipelineCard> createState() => _ConsensusPipelineCardState();
}

class _ConsensusPipelineCardState extends State<ConsensusPipelineCard> {
  int _stage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 520), (t) {
      if (!mounted) return;
      if (_stage < 2) {
        setState(() => _stage++);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _nameFor(String id) {
    switch (id) {
      case 'lovable':
        return 'Lovable AI';
      case 'chatgpt':
        return 'ChatGPT';
      case 'claude':
        return 'Claude';
      case 'deepseek':
        return 'DeepSeek';
      default:
        return id;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.vkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.vkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.vkAccent,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _stage == 0
                    ? 'Alle aktiven KI-Modelle arbeiten parallel…'
                    : _stage == 1
                        ? 'Antworten werden verglichen & bewertet…'
                        : widget.autoProofread
                            ? 'Rechtschreib- & Grammatikprüfung läuft…'
                            : 'Beste Antwort wird aufbereitet…',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.vkInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in widget.activeProviders)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _stage >= 1 ? context.vkSuccessSoft : context.vkSubtle,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ProviderDot(providerId: id, size: 7),
                      const SizedBox(width: 6),
                      Text(
                        _nameFor(id),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: _stage >= 1 ? VeraColors.success : context.vkMuted,
                        ),
                      ),
                      if (_stage >= 1) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.check_rounded, size: 13, color: VeraColors.success),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StageStep(label: '1. Sammeln', active: _stage == 0, done: _stage > 0),
              const SizedBox(width: 12),
              _StageStep(label: '2. Vergleichen', active: _stage == 1, done: _stage > 1),
              const SizedBox(width: 12),
              _StageStep(
                label: widget.autoProofread ? '3. Korrigieren' : '3. Fertig',
                active: _stage == 2,
                done: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StageStep extends StatelessWidget {
  final String label;
  final bool active;
  final bool done;
  const _StageStep({required this.label, required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    final color = done
        ? VeraColors.success
        : active
            ? context.vkAccent
            : context.vkMuted.withValues(alpha: 0.65);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active || done ? FontWeight.w600 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}
