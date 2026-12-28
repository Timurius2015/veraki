import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/veraki_theme.dart';
import 'brand_mark.dart';
import 'simple_markdown.dart';

Future<void> showMessageInspectionSheet(
  BuildContext context,
  ChatMessage message, {
  int initialTab = 0,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _InspectionSheet(message: message, initialTab: initialTab),
  );
}

class _InspectionSheet extends StatelessWidget {
  final ChatMessage message;
  final int initialTab;
  const _InspectionSheet({required this.message, required this.initialTab});

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.86;
    final runs = [...message.providerRuns]
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
    final proof = message.proofread;

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH, maxWidth: 820),
        margin: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width > 900 ? 32 : 0,
        ),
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
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
              child: Row(
                children: [
                  VeraBrandMark(size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Antwort-Prüfung & Modellvergleich',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: context.vkInk,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (message.selectionReason != null)
                          Text(
                            message.selectionReason!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: context.vkMuted),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            TabBar(
              indicatorColor: context.vkAccent,
              labelColor: context.vkAccent,
              unselectedLabelColor: context.vkMuted,
              dividerColor: context.vkBorder,
              tabs: [
                Tab(text: 'Modellvergleich (${runs.length})'),
                Tab(
                  text:
                      'Prüfprotokoll (${proof?.errorCount ?? 0} ${(proof?.errorCount ?? 0) == 1 ? "Korrektur" : "Korrekturen"})',
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _ModelComparisonList(runs: runs),
                  _ProofreadLogList(proofread: proof),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelComparisonList extends StatelessWidget {
  final List<EvaluatedProviderRun> runs;
  const _ModelComparisonList({required this.runs});

  @override
  Widget build(BuildContext context) {
    if (runs.isEmpty) {
      return Center(
        child: Text(
          'Keine Vergleichsdaten für diese Nachricht gespeichert.',
          style: TextStyle(color: context.vkMuted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: runs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final run = runs[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.vkSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: run.isWinner ? context.vkAccent : context.vkBorder,
              width: run.isWinner ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProviderDot(providerId: run.providerId, size: 10),
                  const SizedBox(width: 8),
                  Text(
                    run.providerName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.vkInk,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.vkSubtle,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      run.mode == 'demo' ? 'Demo' : 'Live',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: context.vkMuted,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (run.isWinner)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: context.vkAccentSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 13, color: context.vkAccent),
                          const SizedBox(width: 4),
                          Text(
                            'Ausgewählt',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: context.vkAccentInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _ScoreStat(label: 'Gesamt', value: '${run.totalScore}/100'),
                  _ScoreStat(label: 'Konsens', value: '${run.agreementScore}%'),
                  _ScoreStat(label: 'Klarheit', value: '${run.clarityScore}%'),
                  _ScoreStat(label: 'Vollständigkeit', value: '${run.completenessScore}%'),
                  _ScoreStat(label: 'Antwortzeit', value: '${run.latencyMs} ms'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                run.rationale,
                style: TextStyle(fontSize: 12.5, color: context.vkMuted),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.vkSubtle,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: run.ok
                    ? SimpleMarkdown(
                        text: run.text,
                        baseStyle: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: context.vkInk,
                        ),
                      )
                    : Text(
                        run.error ?? 'Modell war nicht erreichbar.',
                        style: const TextStyle(color: VeraColors.danger, fontSize: 13),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScoreStat extends StatelessWidget {
  final String label;
  final String value;
  const _ScoreStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(fontSize: 12, color: context.vkMuted),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.vkInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofreadLogList extends StatelessWidget {
  final ProofreadResult? proofread;
  const _ProofreadLogList({required this.proofread});

  @override
  Widget build(BuildContext context) {
    final p = proofread;
    if (p == null) {
      return Center(
        child: Text(
          'Kein Prüfprotokoll vorhanden.',
          style: TextStyle(color: context.vkMuted),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.errorCount > 0 ? context.vkAccentSoft : context.vkSuccessSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                p.checked ? Icons.spellcheck_rounded : Icons.pause_circle_outline_rounded,
                color: p.checked ? context.vkAccent : context.vkMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.summary,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.vkInk,
                      ),
                    ),
                    Text(
                      'Prüfmodul: ${p.engine == "languagetool+internal-de" ? "LanguageTool + VeraKI Deutsch-Regelwerk" : "VeraKI Deutsch-Regelwerk"}',
                      style: TextStyle(fontSize: 12, color: context.vkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (p.corrections.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                const Icon(Icons.verified_outlined, size: 40, color: VeraColors.success),
                const SizedBox(height: 10),
                Text(
                  'Der ausgewählte Entwurf war bereits fehlerfrei.',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: context.vkInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Es wurden Rechtschreibung, Grammatik, Groß-/Kleinschreibung und Zeichensetzung geprüft.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: context.vkMuted),
                ),
              ],
            ),
          )
        else ...[
          for (final item in p.corrections)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.vkSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.vkBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: context.vkDangerSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.original,
                          style: const TextStyle(
                            color: VeraColors.danger,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                      Icon(Icons.arrow_forward_rounded, size: 15, color: context.vkMuted),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: context.vkSuccessSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.corrected,
                          style: const TextStyle(
                            color: VeraColors.success,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: context.vkSubtle,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.category,
                          style: TextStyle(fontSize: 11, color: context.vkMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.reason,
                    style: TextStyle(fontSize: 12.5, color: context.vkMuted),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
