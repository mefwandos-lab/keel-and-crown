import 'package:material_ui/material_ui.dart';

/// DRAFT privacy policy text shown in-app. Have it reviewed before launch;
/// the stores also need it at a public URL.
const String privacyPolicyDraft = '''
Keel & Crown Privacy Policy (draft, December 2026)

What we collect
• Your email address, to sign you in.
• Your confirmation that you are of legal drinking age.
• The bottles you add: details you type, photos you take, notes and scores.

How we use it
• To run the app: show your collection and scores back to you.
• Community Score: your own score for a bottle is added, without your name or email, to that bottle's community average. You can turn this off in Profile, which withdraws your scores.
• If you turn on "Help Shape Future Batches", your ratings and tasting tags may be used, in aggregate, to guide future products. It is off by default and you can turn it off any time.
• We do not sell your personal information.

Where it is stored
Your data is stored with Google Firebase (Authentication, Cloud Firestore and Cloud Storage).

Deleting your data
Profile > Delete account removes your account, bottles, photos and scores permanently.

Age
Keel & Crown is only for people of legal drinking age (21+ in the US).

Contact
Questions: [contact email to be added].
''';

void showPrivacyPolicy(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Privacy Policy')),
        body: const SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: SelectableText(privacyPolicyDraft),
        ),
      ),
    ),
  );
}
