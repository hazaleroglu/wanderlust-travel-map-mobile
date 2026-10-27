import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/countries/countries.dart';
import 'package:wanderlust_mobile/core/countries/country_picker.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/auth/presentation/email_verification_sheet.dart';
import 'package:wanderlust_mobile/features/auth/presentation/forgot_password_sheet.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({this.initialRegister = false, super.key});

  final bool initialRegister;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _passwordConfirmationFocus = FocusNode();
  late bool _register = widget.initialRegister;
  var _obscurePassword = true;
  var _obscurePasswordConfirmation = true;
  var _marketingConsent = true;
  var _submitting = false;
  Uint8List? _avatarBytes;
  String? _avatarFilename;

  /// Starts from the device's region; the user confirms or changes it.
  Country? _homeCountry = countryByCode(
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(_refreshFieldLabels);
    _emailFocus.addListener(_refreshFieldLabels);
    _passwordFocus.addListener(_refreshFieldLabels);
    _passwordConfirmationFocus.addListener(_refreshFieldLabels);
  }

  void _refreshFieldLabels() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _passwordConfirmationFocus.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final busy = _submitting || auth.isLoading;
    final content = ref.watch(appContentProvider).valueOrFallback;
    ref.listen(authControllerProvider, (_, next) {
      next.whenOrNull(
        error: (error, _) => showAppNotice(
          context,
          localizedAuthError(error, content),
          tone: AppNoticeTone.error,
        ),
      );
    });
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  fit: StackFit.expand,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                ),
                child: SizedBox.expand(
                  key: ValueKey(_register),
                  child: Image.asset(
                    _register
                        ? 'assets/onboarding/auth-cappadocia-v1.jpg'
                        : 'assets/onboarding/auth-ephesus-v1.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x44061525),
                      Color(0x22061525),
                      Color(0xFF061525),
                    ],
                    stops: [0, .32, .67],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(22, 18, 22, 24 + bottomInset),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.sizeOf(context).height -
                        MediaQuery.paddingOf(context).vertical -
                        42,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (_register)
                            _CircleButton(
                              icon: Icons.arrow_back_rounded,
                              onPressed: () => _setRegister(false),
                            )
                          else
                            const SizedBox(width: 44),
                          const Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  WanderlustMark(size: 68),
                                  SizedBox(width: 12),
                                  WanderlustWordmark(height: 50),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                      SizedBox(height: _register ? 190 : 230),
                      Container(
                        padding: const EdgeInsets.fromLTRB(22, 25, 22, 22),
                        decoration: BoxDecoration(
                          color: AppColors.background.withValues(alpha: .96),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: AppColors.border),
                          boxShadow: const [
                            BoxShadow(color: Colors.black54, blurRadius: 30),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _register
                                    ? content.text('auth.register.title')
                                    : content.text('auth.login.title'),
                                style: AppTypography.display.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                _register
                                    ? content.text('auth.register.subtitle')
                                    : content.text('auth.login.subtitle'),
                                style: AppTypography.bodyLarge.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 23),
                              if (_register) ...[
                                Center(
                                  child: InkWell(
                                    onTap: _pickAvatar,
                                    customBorder: const CircleBorder(),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        ClipOval(
                                          child: SizedBox.square(
                                            dimension: 82,
                                            child: _avatarBytes == null
                                                ? const ColoredBox(
                                                    color: AppColors.card,
                                                    child: Icon(
                                                      Icons.person_rounded,
                                                      size: 42,
                                                      color:
                                                          AppColors.textMuted,
                                                    ),
                                                  )
                                                : Image.memory(
                                                    _avatarBytes!,
                                                    fit: BoxFit.cover,
                                                  ),
                                          ),
                                        ),
                                        Positioned(
                                          right: -3,
                                          bottom: -3,
                                          child: Container(
                                            width: 30,
                                            height: 30,
                                            decoration: const BoxDecoration(
                                              color: AppColors.cyan,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.add_a_photo_rounded,
                                              size: 16,
                                              color: AppColors.background,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                TextButton(
                                  onPressed: _pickAvatar,
                                  child: Text(
                                    _avatarBytes == null
                                        ? content.text('auth.avatar.add')
                                        : content.text('auth.avatar.change'),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _name,
                                  focusNode: _nameFocus,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    label: _AuthFieldLabel(
                                      text: content.text('auth.name.label'),
                                      floated: _nameFocus.hasFocus ||
                                          _name.text.isNotEmpty,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.person_outline_rounded,
                                    ),
                                  ),
                                  validator: (value) =>
                                      (value?.trim().length ?? 0) < 2
                                          ? content.text(
                                              'auth.validation.name',
                                            )
                                          : null,
                                ),
                                const SizedBox(height: 13),
                                FormField<Country>(
                                  initialValue: _homeCountry,
                                  validator: (_) => _homeCountry == null
                                      ? content.text('auth.validation.country')
                                      : null,
                                  builder: (field) => InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () async {
                                      final picked = await showCountryPicker(
                                        context,
                                        content: content,
                                        selectedCode: _homeCountry?.code,
                                      );
                                      if (picked == null || !mounted) return;
                                      setState(() => _homeCountry = picked);
                                      field.didChange(picked);
                                    },
                                    child: InputDecorator(
                                      isEmpty: _homeCountry == null,
                                      decoration: InputDecoration(
                                        labelText:
                                            content.text('auth.country.label'),
                                        errorText: field.errorText,
                                        prefixIcon: _homeCountry == null
                                            ? const Icon(Icons.public_rounded)
                                            : Padding(
                                                padding: const EdgeInsets.all(
                                                  12,
                                                ),
                                                child: Text(
                                                  _homeCountry!.flag,
                                                  style:
                                                      AppTypography.emojiSmall,
                                                ),
                                              ),
                                        suffixIcon: const Icon(
                                          Icons.expand_more_rounded,
                                        ),
                                      ),
                                      child: Text(
                                        _homeCountry?.name(content.locale) ??
                                            '',
                                        style: AppTypography.body,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 13),
                              ],
                              TextFormField(
                                controller: _email,
                                focusNode: _emailFocus,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  label: _AuthFieldLabel(
                                    text: content.text('auth.email.label'),
                                    floated: _emailFocus.hasFocus ||
                                        _email.text.isNotEmpty,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.mail_outline_rounded,
                                  ),
                                ),
                                validator: (value) =>
                                    !(value?.contains('@') ?? false)
                                        ? content.text(
                                            'auth.validation.email',
                                          )
                                        : null,
                              ),
                              const SizedBox(height: 13),
                              TextFormField(
                                controller: _password,
                                focusNode: _passwordFocus,
                                obscureText: _obscurePassword,
                                textInputAction: _register
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onChanged: (_) => setState(() {}),
                                onFieldSubmitted:
                                    _register ? null : (_) => _submit(),
                                decoration: InputDecoration(
                                  label: _AuthFieldLabel(
                                    text: _register
                                        ? content.text(
                                            'auth.password.createLabel',
                                          )
                                        : content.text('auth.password.label'),
                                    floated: _passwordFocus.hasFocus ||
                                        _password.text.isNotEmpty,
                                  ),
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: _validatePassword,
                              ),
                              if (_register) ...[
                                const SizedBox(height: 13),
                                TextFormField(
                                  controller: _passwordConfirmation,
                                  focusNode: _passwordConfirmationFocus,
                                  obscureText: _obscurePasswordConfirmation,
                                  textInputAction: TextInputAction.done,
                                  onChanged: (_) => setState(() {}),
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    label: _AuthFieldLabel(
                                      text: content.text(
                                        'auth.password.confirmLabel',
                                      ),
                                      floated: _passwordConfirmationFocus
                                              .hasFocus ||
                                          _passwordConfirmation.text.isNotEmpty,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.lock_reset_rounded,
                                    ),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(
                                        () => _obscurePasswordConfirmation =
                                            !_obscurePasswordConfirmation,
                                      ),
                                      icon: Icon(
                                        _obscurePasswordConfirmation
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                  validator: (value) => value != _password.text
                                      ? content.text(
                                          'auth.validation.passwordMismatch',
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                _PasswordStrength(
                                  password: _password.text,
                                  strongLabel: content.text(
                                    'auth.passwordStrong',
                                  ),
                                  hintLabel: content.text('auth.passwordHint'),
                                ),
                                const SizedBox(height: 10),
                                CheckboxListTile(
                                  value: _marketingConsent,
                                  onChanged: (value) => setState(
                                    () => _marketingConsent = value ?? false,
                                  ),
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  activeColor: AppColors.cyan,
                                  title: Text(
                                    content.text('auth.marketingConsent'),
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ] else
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => showForgotPasswordSheet(
                                      context,
                                      initialEmail: _email.text,
                                    ),
                                    child: Text(
                                      content.text('auth.forgotPassword'),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: busy ? null : _submit,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(54),
                                  shape: const StadiumBorder(),
                                ),
                                child: busy
                                    ? const SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        _register
                                            ? content.text(
                                                'auth.register.action',
                                              )
                                            : content.text('auth.login.action'),
                                      ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: busy
                                    ? null
                                    : () => _setRegister(!_register),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  minimumSize: const Size.fromHeight(52),
                                  shape: const StadiumBorder(),
                                  side: const BorderSide(color: AppColors.cyan),
                                ),
                                child: Text(
                                  _register
                                      ? content.text('auth.switchToLogin')
                                      : content.text('auth.register.action'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setRegister(bool value) {
    FocusScope.of(context).unfocus();
    setState(() {
      _register = value;
      _passwordConfirmation.clear();
      _obscurePasswordConfirmation = true;
    });
  }

  String? _validatePassword(String? value) {
    final content = ref.read(appContentProvider).valueOrFallback;
    final password = value ?? '';
    if (!_register) {
      return password.isEmpty
          ? content.text('auth.validation.passwordRequired')
          : null;
    }
    if (password.length < 8) {
      return content.text('auth.validation.passwordLength');
    }
    if (!RegExp('[A-Z]').hasMatch(password)) {
      return content.text('auth.validation.passwordUppercase');
    }
    if (!RegExp('[a-z]').hasMatch(password)) {
      return content.text('auth.validation.passwordLowercase');
    }
    if (!RegExp('[0-9]').hasMatch(password)) {
      return content.text('auth.validation.passwordNumber');
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final controller = ref.read(authControllerProvider.notifier);
    try {
      if (_register) {
        final challenge = await controller.requestRegistration(
          email: _email.text,
          password: _password.text,
          displayName: _name.text,
          homeCountry: _homeCountry!.code,
        );
        if (!mounted) return;
        await showEmailVerificationSheet(
          context,
          challenge: challenge,
          avatarBytes: _avatarBytes,
          avatarFilename: _avatarFilename,
        );
      } else {
        await controller.login(email: _email.text, password: _password.text);
      }
    } catch (error) {
      if (!mounted) return;
      final content = ref.read(appContentProvider).valueOrFallback;
      showAppNotice(
        context,
        _registrationError(error, content),
        tone: AppNoticeTone.error,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _registrationError(Object error, AppContent content) {
    if (error is ApiException) {
      if (error.statusCode == 409) {
        return content.text('auth.register.emailExists');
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

  Future<void> _pickAvatar() async {
    XFile? image;
    try {
      image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
    } on PlatformException {
      if (!mounted) return;
      showAppNotice(
        context,
        ref
            .read(appContentProvider)
            .valueOrFallback
            .text('auth.photoPickerError'),
        tone: AppNoticeTone.error,
      );
      return;
    }
    if (image == null) return;
    final selectedImage = image;
    final bytes = await selectedImage.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 5 * 1024 * 1024) {
      showAppNotice(
        context,
        ref.read(appContentProvider).valueOrFallback.text('auth.photoTooLarge'),
        tone: AppNoticeTone.warning,
      );
      return;
    }
    setState(() {
      _avatarBytes = bytes;
      _avatarFilename = selectedImage.name;
    });
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xCC061525),
          shape: BoxShape.circle,
        ),
        child: IconButton(onPressed: onPressed, icon: Icon(icon)),
      );
}

class _AuthFieldLabel extends StatelessWidget {
  const _AuthFieldLabel({required this.text, required this.floated});

  final String text;
  final bool floated;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: floated
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 4)
            : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: floated ? AppColors.background : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: (floated ? AppTypography.cardTitle : AppTypography.bodyLarge)
              .copyWith(
            color: floated ? Colors.white : AppColors.textMuted,
          ),
        ),
      );
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({
    required this.password,
    required this.strongLabel,
    required this.hintLabel,
  });

  final String password;
  final String strongLabel;
  final String hintLabel;

  @override
  Widget build(BuildContext context) {
    final checks = [
      password.length >= 8,
      RegExp('[A-Z]').hasMatch(password) && RegExp('[a-z]').hasMatch(password),
      RegExp('[0-9]').hasMatch(password),
    ];
    final strength = checks.where((item) => item).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(
            checks.length,
            (index) => Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: index == 2 ? 0 : 6),
                decoration: BoxDecoration(
                  color: index < strength ? AppColors.green : AppColors.card,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          strength == 3 ? strongLabel : hintLabel,
          style: AppTypography.caption.copyWith(
            color: strength == 3 ? AppColors.green : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
