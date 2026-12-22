import 'package:flutter/material.dart';

const privacy = '''Open Bot stores your name, email, sign-up time and terms acceptance time in Google Firebase. Firebase Authentication handles your password; we never see or store it.

Chat messages are saved only on your device. They are not sent to our database. The AI model runs on your computer.

When web search is on, your question is sent to DuckDuckGo or Wikipedia.

The app contacts Google for sign-in, GitHub for updates and Hugging Face for model downloads. These services receive normal connection data such as your IP address.

You can delete your account and profile in Settings. Clearing chats removes them from this device.''';

const terms = '''Open Bot is early software provided as is, without warranty.

AI answers can be wrong. Check important information before relying on it.

Do not use the app for unlawful or harmful activity. You are responsible for your use of it and for keeping your account secure.

Models and third-party services have their own licences and terms.''';

class LegalPage extends StatelessWidget {
  const LegalPage(this.title, this.body, {super.key});
  final String title, body;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(20), child: Text(body)),
      );
}
