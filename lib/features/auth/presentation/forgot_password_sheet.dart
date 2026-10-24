import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';

Future<void> showForgotPasswordSheet(
  BuildContext context, {
  String initialEmail = '',
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => _ForgotPasswordSheet(initialEmail: initialEmail),
    );

class _ForgotPasswordSheet extends ConsumerStatefulWidget {
  const _ForgotPasswordSheet({required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<_ForgotPasswordSheet> createState() =>
      _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends ConsumerState<_ForgotPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();
  var _codeSent = false;
  var _loading = false;
  var _obscure = true;
  var _obscureConfirmation = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        4,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              _codeSent
                  ? Icons.lock_reset_rounded
                  : Icons.mark_email_read_outlined,
              size: 42,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              content.text(
                _codeSent ? 'auth.reset.title' : 'auth.forgot.title',
              ),
              textAlign: TextAlign.center,
              style: AppTypography.screenTitle,
            ),
            const SizedBox(height: 7),
            Text(
              content.text(
                _codeSent ? 'auth.reset.subtitle' : 'auth.forgot.subtitle',
              ),
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _email,
              readOnly: _codeSent,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: content.text('auth.email.label'),
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
              validator: (value) => !(value?.contains('@') ?? false)
                  ? content.text('auth.validation.email')
                  : null,
            ),
            if (_codeSent) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _code,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  labelText: content.text('auth.reset.code'),
                  prefixIcon: const Icon(Icons.password_rounded),
                ),
                validator: (value) => value?.length == 6
                    ? null
                    : content.text('auth.reset.codeValidation'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: content.text('auth.reset.newPassword'),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => _passwordError(value ?? '', content),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordConfirmation,
                obscureText: _obscureConfirmation,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(content),
                decoration: InputDecoration(
                  labelText: content.text('auth.password.confirmLabel'),
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(
                      () => _obscureConfirmation = !_obscureConfirmation,
                    ),
                    icon: Icon(
                      _obscureConfirmation
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => value != _password.text
                    ? content.text('auth.validation.passwordMismatch')
                    : null,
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
              onPressed: _loading ? null : () => _submit(content),
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      content.text(
                        _codeSent
                            ? 'auth.reset.action'
                            : 'auth.forgot.sendCode',
                      ),
                    ),
            ),
            if (_codeSent)
              TextButton(
                onPressed: _loading ? null : () => _requestCode(content),
                child: Text(content.text('auth.reset.resend')),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(AppContent content) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_codeSent) return _requestCode(content);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).resetPassword(
            email: _email.text,
            code: _code.text,
            password: _password.text,
          );
      if (!mounted) return;
      // The notice lives in the root overlay, so it outlives this sheet.
      showAppNotice(
        context,
        content.text('auth.reset.success'),
        tone: AppNoticeTone.success,
      );
      Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = content.text('auth.reset.error'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestCode(AppContent content) async {
    if (!_email.text.contains('@')) {
      _formKey.currentState?.validate();
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestPasswordReset(_email.text);
      if (!mounted) return;
      setState(() => _codeSent = true);
    } catch (_) {
      if (mounted) setState(() => _error = content.text('auth.forgot.error'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _passwordError(String value, AppContent content) {
    if (value.length < 8 ||
        !RegExp('[A-Z]').hasMatch(value) ||
        !RegExp('[a-z]').hasMatch(value) ||
        !RegExp('[0-9]').hasMatch(value)) {
      return content.text('auth.reset.passwordValidation');
    }
    return null;
  }
}
