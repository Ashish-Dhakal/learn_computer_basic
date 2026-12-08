import 'dart:io' show Platform;

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../data/progress_store.dart';
import '../models/content.dart';
import '../services/certificate_service.dart';
import '../theme.dart';
import '../widgets/certificate_card.dart';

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

  /// Saves the certificate PDF as a real file.
  /// Android: into the Downloads folder. iOS: the Files save dialog.
  Future<void> _download() async {
    final cert = _cert;
    if (cert == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await CertificateService.buildPdf(cert);
      final name = 'certificate-${cert.id}';
      if (Platform.isAndroid) {
        await FileSaver.instance.saveToDownloads(
          name: name,
          bytes: bytes,
          fileExtension: 'pdf',
          mimeType: MimeType.pdf,
        );
        _showMessage('Saved to Downloads as $name.pdf');
      } else {
        final saved = await FileSaver.instance.saveAs(
          name: name,
          bytes: bytes,
          fileExtension: 'pdf',
          mimeType: MimeType.pdf,
          dialogTitle: 'Save certificate',
        );
        if (saved != null) _showMessage('Certificate saved.');
      }
    } catch (e, st) {
      debugPrint('Certificate download failed: $e\n$st');
      _showMessage('Could not download the certificate. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _nameController,
        builder: (_, value, _) => CertificateCard(
          name: value.text,
          date: DateTime.now(),
          id: 'LCB-XXXXXXXX-XXXXXX',
          preview: true,
        ),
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
      const _SectionLabel('Your certificate'),
      const SizedBox(height: 12),
      CertificateCard(name: cert.name, date: cert.issuedAt, id: cert.id),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _busy ? null : _download,
        icon: const Icon(Icons.download_rounded),
        label: Text(_busy ? 'Preparing...' : 'Download PDF'),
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
