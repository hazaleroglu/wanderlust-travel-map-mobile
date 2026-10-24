import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';

Future<void> showEmailVerificationSheet(
  BuildContext context, {
  required RegistrationChallenge challenge,
  Uint8List? avatarBytes,
  String? avatarFilename,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => _EmailVerificationSheet(
        challenge: challenge,
        avatarBytes: avatarBytes,
        avatarFilename: avatarFilename,
      ),
    );

class _EmailVerificationSheet extends ConsumerStatefulWidget {
  const _EmailVerificationSheet({
    required this.challenge,
    this.avatarBytes,
    this.avatarFilename,
  });

  final RegistrationChallenge challenge;
  final Uint8List? avatarBytes;
  final String? avatarFilename;

  @override
  ConsumerState<_EmailVerificationSheet> createState() =>
      _EmailVerificationSheetState();
}

class _EmailVerificationSheetState
    extends ConsumerState<_EmailVerificationSheet> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  var _loading = false;
  String? _error;
  String? _devCode;

  @override
  void initState() {
    super.initState();
    _devCode = widget.challenge.devCode;
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        18,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: _loading ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const Spacer(),
                const Icon(
                  Icons.mark_email_read_outlined,
                  size: 44,
                  color: AppColors.cyan,
                ),
                const Spacer(),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content.text('auth.verifyRegistration.title'),
              textAlign: TextAlign.center,
              style: AppTypography.screenTitle,
            ),
            const SizedBox(height: 8),
            Text(
              content.format(
                'auth.verifyRegistration.subtitle',
                {'email': widget.challenge.email},
              ),
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onFieldSubmitted: (_) => _verify(content),
              decoration: InputDecoration(
                labelText: content.text('auth.verifyRegistration.code'),
                prefixIcon: const Icon(Icons.password_rounded),
              ),
              validator: (value) => value?.length == 6
                  ? null
                  : content.text('auth.verifyRegistration.codeValidation'),
            ),
            if (_devCode != null) ...[
              const SizedBox(height: 10),
              Text(
                content.format(
                  'auth.verifyRegistration.devCode',
                  {'code': _devCode!},
                ),
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(color: AppColors.cyan),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _loading ? null : () => _verify(content),
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(content.text('auth.verifyRegistration.action')),
            ),
            TextButton(
              onPressed: _loading ? null : () => _resend(content),
              child: Text(content.text('auth.verifyRegistration.resend')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _verify(AppContent content) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).verifyRegistration(
            email: widget.challenge.email,
            code: _code.text,
            avatarBytes: widget.avatarBytes,
            avatarFilename: widget.avatarFilename,
          );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = _verificationError(error, content));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend(AppContent content) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final challenge = await ref
          .read(authControllerProvider.notifier)
          .resendRegistrationCode(widget.challenge.email);
      if (!mounted) return;
      setState(() {
        _devCode = challenge.devCode;
        _code.clear();
      });
      showAppNotice(
        context,
        content.text('auth.verifyRegistration.sent'),
        tone: AppNoticeTone.success,
      );
    } catch (error) {
      if (mounted) setState(() => _error = _verificationError(error, content));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _verificationError(Object error, AppContent content) {
    if (error is ApiException) {
      if (error.statusCode == 400) {
        return content.text('auth.verifyRegistration.error');
      }
      if (error.statusCode == 429) {
        return content.text('auth.register.rateLimit');
      }
      if (error.statusCode == 503) {
        return content.text('auth.verifyRegistration.deliveryError');
      }
    }
    return localizedError(error, content);
  }
}
