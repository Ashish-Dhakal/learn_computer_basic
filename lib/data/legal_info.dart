/// Terms, contact details and other legal text shown on the Settings page.
/// Edit this file to update what users see. Replace the draft terms with your final wording.
class LegalInfo {
  LegalInfo._();

  static const appName = 'Learn Computer Basics';
  static const website = 'padandas.com';
  static const websiteUrl = 'https://padandas.com/';

  /// Leave empty to hide the email row until you have a support address.
  static const supportEmail = '';

  static const lastUpdated = 'December 2026';

  static const termsSections = <(String, String)>[
    (
      'Acceptance of these terms',
      'By using Learn Computer Basics you agree to these terms. If you do not agree, please stop using the app.',
    ),
    (
      'Use of the app',
      'The app is provided for personal, non-commercial learning. You may not copy, resell, or redistribute the course content, or use the app in a way that harms other users or the service.',
    ),
    (
      'Course content',
      'The lessons, quizzes and other material are provided for general education. They are not professional advice. We try to keep the content accurate and up to date, but we do not guarantee that it is complete or error-free.',
    ),
    (
      'Advertisements',
      'The app shows third-party advertisements, provided by Google AdMob. We are not responsible for the content of advertisements or the sites they link to.',
    ),
    (
      'Your data',
      'Your progress is stored on your device. We do not sell your personal information. Please see the privacy policy on our website for details.',
    ),
    (
      'Changes',
      'We may update the app and these terms from time to time. Continued use of the app after a change means you accept the updated terms.',
    ),
    (
      'Limitation of liability',
      'The app is provided "as is". To the fullest extent allowed by law, we are not liable for any loss arising from your use of the app.',
    ),
    (
      'Contact',
      'If you have questions about these terms, contact us using the details on the Settings page.',
    ),
  ];
}
