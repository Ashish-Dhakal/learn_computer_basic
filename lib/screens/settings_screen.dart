import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/legal_info.dart';
import '../theme.dart';

/// Settings: legal text and contact details.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _copy(BuildContext context, String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _SectionTitle('Legal'),
          _Card(
            children: [
              _Tile(
                icon: Icons.description_outlined,
                title: 'Terms & Conditions',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const TermsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Contact'),
          _Card(
            children: [
              _Tile(
                icon: Icons.language_rounded,
                title: 'Website',
                subtitle: LegalInfo.website,
                onTap: () => _copy(context, LegalInfo.websiteUrl, 'Website link'),
              ),
              if (LegalInfo.supportEmail.isNotEmpty) ...[
                const Divider(height: 1, color: AppColors.border),
                _Tile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Email',
                  subtitle: LegalInfo.supportEmail,
                  onTap: () => _copy(context, LegalInfo.supportEmail, 'Email'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              '${LegalInfo.appName}\nLast updated ${LegalInfo.lastUpdated}',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Conditions')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Last updated ${LegalInfo.lastUpdated}',
            style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          for (final (title, body) in LegalInfo.termsSections) ...[
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.ink),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  const _Tile({required this.icon, required this.title, this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(
        subtitle == null ? Icons.chevron_right_rounded : Icons.copy_rounded,
        color: AppColors.muted,
        size: 20,
      ),
    );
  }
}
