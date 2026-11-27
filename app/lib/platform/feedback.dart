import 'package:flutter/services.dart';

/// Where the Send feedback button writes: the public developer address (task 3.9).
const feedbackEmail = 'missal.primarily580@passmail.net';

const _channel = MethodChannel('missal/platform');

/// Opens an email to [feedbackEmail]; false without an email app or on a desktop.
Future<bool> sendFeedbackEmail(String subject, String body) async {
  try {
    return await _channel.invokeMethod<bool>('sendEmail', {
          'to': feedbackEmail,
          'subject': subject,
          'body': body,
        }) ??
        false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

/// The app's build number (CI's run number), or 'dev' off Android.
Future<String> buildNumber() async {
  try {
    return await _channel.invokeMethod<String>('build') ?? 'dev';
  } on MissingPluginException {
    return 'dev';
  } on PlatformException {
    return 'dev';
  }
}

/// The feedback message: the tester's words, then where they were in the app.
String feedbackBody({required String build, String? where}) => [
  '(Write here what looked wrong or confusing, or what you liked.)',
  '',
  '',
  '--',
  'Missal build $build',
  ?where,
].join('\n');
