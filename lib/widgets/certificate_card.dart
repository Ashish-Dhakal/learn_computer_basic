import 'package:flutter/material.dart';

import '../services/certificate_service.dart';
import '../theme.dart';

/// The certificate design, shown in the app. The PDF uses the same layout.
/// Pass a blank [name] for a placeholder, and [preview] to mark the card as a sample.
class CertificateCard extends StatelessWidget {
  final String name;
  final DateTime date;
  final String id;
  final bool preview;

  const CertificateCard({
    super.key,
    required this.name,
    required this.date,
    required this.id,
    this.preview = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasName = name.trim().isNotEmpty;
    return AspectRatio(
      aspectRatio: 1.414,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primary, width: 4),
          boxShadow: AppColors.softShadow,
        ),
        padding: const EdgeInsets.all(8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1.2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 480,
              height: 330,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(30, 22, 30, 18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 15),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'LEARN COMPUTER BASICS',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Certificate of Completion',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 26,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(width: 90, height: 3, color: AppColors.primary),
                    const SizedBox(height: 14),
                    const Text(
                      'This certifies that',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.only(bottom: 4),
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: AppColors.border, width: 1.5)),
                      ),
                      constraints: const BoxConstraints(minWidth: 300),
                      child: Text(
                        hasName ? name.trim() : 'Your name',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasName ? AppColors.ink : AppColors.locked,
                          fontWeight: FontWeight.w800,
                          fontSize: hasName ? 30 : 26,
                          fontStyle: hasName ? FontStyle.normal : FontStyle.italic,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'has completed every chapter and passed the final test.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.ink, fontSize: 13, height: 1.4),
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: _Meta(
                            label: 'Date issued',
                            value: CertificateService.formatDate(date),
                            alignEnd: false,
                          ),
                        ),
                        _Seal(),
                        Expanded(
                          child: _Meta(label: 'Certificate ID', value: id, alignEnd: true),
                        ),
                      ],
                    ),
                    if (preview) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'PREVIEW',
                        style: TextStyle(
                          color: AppColors.locked,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;
  const _Meta({required this.label, required this.value, required this.alignEnd});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _Seal extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.heroGradient,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 22),
          Text(
            'CERTIFIED',
            style: TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }
}
