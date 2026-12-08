import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/legal_info.dart';
import '../theme.dart';

/// About us: legal links and contact details.
class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  Future<void> _openLink(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link.')),
      );
    }
  }

  void _copy(BuildContext context, String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label copied')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _SectionTitle('Legal'),
          _Card(
            children: [
              _Tile(
                icon: Icons.description_outlined,
                title: 'Terms & Conditions',
                onTap: () => _openLink(context, LegalInfo.termsUrl),
              ),
              const Divider(height: 1, color: AppColors.border),
              _Tile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => _openLink(context, LegalInfo.privacyUrl),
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
                onTap: () => _openLink(context, LegalInfo.websiteUrl),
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
          const SizedBox(height: 28),
          Center(
            child: Text(
              LegalInfo.appName,
              style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
            ),
          ),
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
        subtitle == null ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
        color: AppColors.muted,
        size: 20,
      ),
    );
  }
}
