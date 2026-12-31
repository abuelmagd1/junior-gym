import 'package:url_launcher/url_launcher.dart';

/// Thin abstraction so screens never construct WhatsApp URLs themselves.
/// Swap the implementation later (e.g. Business API) without touching UI.
abstract class WhatsAppService {
  Future<bool> openChat(String phoneNumber, {String? message});
}

class UrlLauncherWhatsAppService implements WhatsAppService {
  @override
  Future<bool> openChat(String phoneNumber, {String? message}) async {
    // wa.me requires digits only - country code followed by the number, no
    // leading '+', no spaces, no dashes. Every stored number starts with '+'
    // (enforced by Add Member's validator and a database check), so that
    // character must be stripped here.
    final digitsOnly = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 8) return false;

    final text = message;
    final uri = Uri.https(
      'wa.me',
      '/$digitsOnly',
      (text != null && text.isNotEmpty) ? {'text': text} : null,
    );

    // Deliberately NO canLaunchUrl(): on Android 11+ it answers `false` for
    // every https URL unless the manifest declares a matching <queries>
    // entry, which made the button report "failed" even with WhatsApp
    // installed. launchUrl itself reports whether the launch worked.
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
