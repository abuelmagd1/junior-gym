import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../../services/whatsapp_service.dart';

/// [WhatsAppService.openChat] returns `false` when it can't actually open a
/// chat - WhatsApp isn't installed, or the number is malformed - and every
/// call site used to be fire-and-forget: the person tapped the button and,
/// on failure, nothing visibly happened at all. This is the one place a
/// launch is attempted from, so failure always produces a clear message.
Future<void> launchWhatsAppChat(
  BuildContext context,
  WhatsAppService service,
  String phoneNumber,
) async {
  var success = false;
  try {
    success = await service.openChat(phoneNumber);
  } catch (_) {
    // A platform error is the same outcome for the person: it didn't open.
    success = false;
  }
  if (success || !context.mounted) return;
  final strings = AppStrings.of(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(strings.whatsAppLaunchError),
      backgroundColor: AppColors.statusExpired,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
