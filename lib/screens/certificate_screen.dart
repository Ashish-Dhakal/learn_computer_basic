import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../data/progress_store.dart';
import '../models/content.dart';
import '../services/certificate_service.dart';
import '../theme.dart';

/// Certificate: locked until every chapter quiz and the final test are passed.
/// It can be generated once. After that it can only be viewed and shared.
class CertificateScreen extends StatefulWidget {
  final List<Chapter> chapters;
  final String finalTestTitle;
  const CertificateScreen({super.key, required this.chapters, required this.finalTestTitle});

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  bool _loading = true;
  Set<String> _done = {};
  bool _finalPassed = false;
  IssuedCertificate? _cert;
  bool _busy = false;

  final _nameController = TextEditingController();
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final done = await ProgressStore.completedChapters();
    final finalPassed = await ProgressStore.finalTestPassed();
    final cert = await ProgressStore.certificate();
    if (!mounted) return;
    setState(() {
      _done = done;
      _finalPassed = finalPassed;
      _cert = cert;
      _loading = false;
    });
  }

  bool get _allChaptersDone => widget.chapters.every((c) => _done.contains(c.id));
  bool get _eligible => _allChaptersDone && _finalPassed;

  Future<void> _generate() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter your name.');
      return;
    }
    if (name.length > 60) {
      setState(() => _nameError = 'Please use 60 characters or fewer.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create your certificate?'),
        content: Text(
          'The name "$name" will appear on your certificate. '
          'You can only generate one certificate, so the name cannot be changed later.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    );
    if (confirmed != true) return;

    final now = DateTime.now();
    final cert = await ProgressStore.issueCertificate(
      IssuedCertificate(
        name: name,
        issuedAt: now,
        id: CertificateService.newCertificateId(now),
      ),
    );
    if (!mounted) return;
    setState(() => _cert = cert);
  }

  Future<void> _share() async {
    final cert = _cert;
    if (cert == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await CertificateService.buildPdf(cert);
      await Printing.sharePdf(bytes: bytes, filename: 'certificate-${cert.id}.pdf');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Certificate')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: _cert != null
                    ? _issuedView(_cert!)
                    : _eligible
                        ? _generateView()
                        : _lockedView(),
              ),
      ),
    );
  }

  List<Widget> _lockedView() {
    final doneCount = widget.chapters.where((c) => _done.contains(c.id)).length;
    final total = widget.chapters.length + 1;
    final finished = doneCount + (_finalPassed ? 1 : 0);
    return [
      _Hero(
        icon: Icons.lock_outline_rounded,
        title: 'Not unlocked yet',
        subtitle: 'Pass every chapter quiz and the final test to get your certificate.',
        progress: total == 0 ? 0 : finished / total,
        progressLabel: '$finished of $total complete',
      ),
      const SizedBox(height: 24),
      const _SectionLabel('Requirements'),
      const SizedBox(height: 10),
      for (final c in widget.chapters)
        _Requirement(
          label: c.shortTitle,
          done: _done.contains(c.id),
        ),
      _Requirement(label: widget.finalTestTitle, done: _finalPassed),
    ];
  }

  List<Widget> _generateView() {
    return [
      const _Hero(
        icon: Icons.workspace_premium_rounded,
        title: 'Your certificate is ready',
        subtitle: 'Enter the name you want printed on your certificate.',
      ),
      const SizedBox(height: 24),
      const _SectionLabel('Name on certificate'),
      const SizedBox(height: 10),
      TextField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        maxLength: 60,
        decoration: InputDecoration(
          hintText: 'Full name',
          errorText: _nameError,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
        onChanged: (_) {
          if (_nameError != null) setState(() => _nameError = null);
        },
      ),
      const SizedBox(height: 8),
      const Text(
        'You can generate only one certificate. Check the spelling before you continue.',
        style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
      ),
      const SizedBox(height: 24),
      FilledButton.icon(
        onPressed: _generate,
        icon: const Icon(Icons.workspace_premium_outlined),
        label: const Text('Generate certificate'),
      ),
    ];
  }

  List<Widget> _issuedView(IssuedCertificate cert) {
    return [
      _CertificatePreview(cert: cert),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _busy ? null : _share,
        icon: const Icon(Icons.ios_share_rounded),
        label: Text(_busy ? 'Preparing...' : 'Save or share PDF'),
      ),
      const SizedBox(height: 12),
      const Text(
        'This certificate was issued once and is stored only on this device. '
        'It cannot be generated again.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
      ),
    ];
  }
}

class _Hero extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double? progress;
  final String? progressLabel;

  const _Hero({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.progress,
    this.progressLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.primary, size: 28),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
          ),
          if (progress != null) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: Colors.white,
                backgroundColor: Colors.white30,
              ),
            ),
            if (progressLabel != null) ...[
              const SizedBox(height: 8),
              Text(
                progressLabel!,
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppColors.muted,
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _Requirement extends StatelessWidget {
  final String label;
  final bool done;
  const _Requirement({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? AppColors.success : AppColors.locked,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            done ? 'Passed' : 'To do',
            style: TextStyle(
              color: done ? AppColors.success : AppColors.muted,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _CertificatePreview extends StatelessWidget {
  final IssuedCertificate cert;
  const _CertificatePreview({required this.cert});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.414,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary, width: 4),
          boxShadow: AppColors.softShadow,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 480,
            height: 340,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Learn Computer Basics',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 10),
                const Text(
                  'CERTIFICATE OF COMPLETION',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
                ),
                const SizedBox(height: 14),
                const Text('This certifies that', style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 6),
                Text(
                  cert.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 30),
                ),
                const SizedBox(height: 10),
                const Text(
                  'has completed every chapter and passed the final test.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      CertificateService.formatDate(cert.issuedAt),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    Text(
                      cert.id,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
