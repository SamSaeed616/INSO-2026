import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/locale.dart';
import 'auth_controller.dart';
import 'auth_layout.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.oauthFailed = false});
  final bool oauthFailed;

  @override
  Widget build(BuildContext context) =>
      _AuthForm(_Mode.login, oauthFailed: oauthFailed);
}

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) => const _AuthForm(_Mode.register);
}

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) => const _AuthForm(_Mode.forgot);
}

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key, required this.token});
  final String token;

  @override
  Widget build(BuildContext context) =>
      _AuthForm(_Mode.reset, key: ValueKey(token), token: authLinkToken(token));
}

class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key, required this.token});
  final String token;

  @override
  Widget build(BuildContext context) => _AuthForm(
    _Mode.verify,
    key: ValueKey(token),
    token: authLinkToken(token),
  );
}

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) => const _AuthForm(_Mode.change);
}

enum _Mode { login, register, forgot, reset, verify, change }

class _AuthForm extends ConsumerStatefulWidget {
  const _AuthForm(this.mode, {super.key, this.token, this.oauthFailed = false});
  final _Mode mode;
  final String? token;
  final bool oauthFailed;

  @override
  ConsumerState<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends ConsumerState<_AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _current = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _submitted = false;
  bool _done = false;
  bool _capsLock = false;
  DateTime? _retryUntil;
  Timer? _retryTimer;
  AuthFailure? _failure;

  _Mode get _mode => widget.mode;
  bool get _hasEmail =>
      const {_Mode.login, _Mode.register, _Mode.forgot}.contains(_mode);
  bool get _newPassword =>
      const {_Mode.register, _Mode.reset, _Mode.change}.contains(_mode);
  bool get _needsToken => _mode == _Mode.reset || _mode == _Mode.verify;
  bool get _badLink => _needsToken && widget.token == null;
  int get _retrySeconds =>
      ((_retryUntil?.difference(DateTime.now()).inMilliseconds ?? 0) / 1000)
          .ceil()
          .clamp(0, 1 << 31);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  bool _onKey(KeyEvent event) {
    final enabled = HardwareKeyboard.instance.lockModesEnabled.contains(
      KeyboardLockMode.capsLock,
    );
    if (_capsLock != enabled) setState(() => _capsLock = enabled);
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _retryTimer?.cancel();
    for (final field in [_name, _email, _password, _current, _confirm]) {
      field.dispose();
    }
    super.dispose();
  }

  String _t(String en, String ar) => tr(context, en, ar);

  String get _title => switch (_mode) {
    _Mode.login => _t('Sign in', 'تسجيل الدخول'),
    _Mode.register => _t('Create your account', 'أنشئ حسابك'),
    _Mode.forgot => _t('Recover your account', 'استعد حسابك'),
    _Mode.reset => _t('Reset your password', 'أعِد تعيين كلمة المرور'),
    _Mode.verify => _t('Verify your email', 'أكّد بريدك الإلكتروني'),
    _Mode.change => _t('Change your password', 'غيّر كلمة المرور'),
  };

  String get _intro => switch (_mode) {
    _Mode.login => _t(
      'Welcome back. Your lessons, lab sessions, mistakes, and exam progress are waiting where you left them.',
      'أهلًا بعودتك. دروسك وجلسات مختبرك وأخطاؤك وتقدّمك في الامتحانات بانتظارك حيث تركتها.',
    ),
    _Mode.register => _t(
      'Create your free workspace for lessons, virtual experiments, timed practice, and mistake review.',
      'أنشئ مساحة عملك المجانية للدروس والتجارب الافتراضية والتدريب المؤقّت ومراجعة الأخطاء.',
    ),
    _Mode.forgot => _t(
      'Enter your email to request a recovery link.',
      'أدخل بريدك الإلكتروني لطلب رابط استعادة الحساب.',
    ),
    _Mode.reset => _t(
      'Choose a new password for your account.',
      'اختر كلمة مرور جديدة لحسابك.',
    ),
    _Mode.verify => _t(
      'Confirm that you want to verify your email address.',
      'أكّد رغبتك في التحقق من عنوان بريدك الإلكتروني.',
    ),
    _Mode.change => _t(
      'Replace your temporary password before continuing. You’ll need to sign in again.',
      'استبدل كلمة المرور المؤقتة قبل المتابعة. ستحتاج إلى تسجيل الدخول مجددًا.',
    ),
  };

  String get _action => switch (_mode) {
    _Mode.forgot => _t('Send recovery email', 'أرسل بريد الاستعادة'),
    _Mode.reset ||
    _Mode.change => _t('Save new password', 'احفظ كلمة المرور الجديدة'),
    _ => _title,
  };

  String get _success => switch (_mode) {
    _Mode.register => _t(
      'If your account was created, a verification link is on its way. Check your email before signing in.',
      'إذا أُنشئ حسابك، فسيصلك رابط التحقق. تحقّق من بريدك قبل تسجيل الدخول.',
    ),
    _Mode.forgot => _t(
      'If there’s an account for this address, we’ll send an email with the next step.',
      'إذا كان هناك حساب بهذا العنوان، فسنرسل بريدًا إلكترونيًا يتضمّن الخطوة التالية.',
    ),
    _Mode.verify => _t(
      'Your email is verified. You can sign in now.',
      'تم التحقق من بريدك. يمكنك تسجيل الدخول الآن.',
    ),
    _Mode.reset || _Mode.change => _t(
      'Password changed. Sign in with your new password.',
      'تم تغيير كلمة المرور. سجّل الدخول بكلمة المرور الجديدة.',
    ),
    _Mode.login => _t('Signed in.', 'تم تسجيل الدخول.'),
  };

  String _error(AuthFailure failure) {
    final seconds = _retrySeconds;
    return switch (failure.code) {
      'INVALID_CREDENTIALS' =>
        _mode == _Mode.change
            ? _t(
                'Your current password is incorrect.',
                'كلمة المرور الحالية غير صحيحة.',
              )
            : _t(
                'That email and password didn’t match.',
                'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
              ),
      'EMAIL_VERIFICATION_REQUIRED' => _t(
        'Verify your email first. Use account recovery if you need a new verification link.',
        'تحقّق من بريدك أولًا. استخدم استعادة الحساب لطلب رابط تحقق جديد.',
      ),
      'INVALID_OR_EXPIRED_TOKEN' => _t(
        'This link is invalid or has expired. Request a new one.',
        'هذا الرابط غير صالح أو منتهي الصلاحية. اطلب رابطًا جديدًا.',
      ),
      'PASSWORD_MUST_CHANGE' => _t(
        'Your new password must differ from your current password.',
        'يجب أن تختلف كلمة المرور الجديدة عن الحالية.',
      ),
      'PASSWORD_ALREADY_CHANGED' || 'UNAUTHENTICATED' => _t(
        'Your session is no longer valid. Please sign in again.',
        'جلستك غير صالحة الآن. يُرجى تسجيل الدخول مجددًا.',
      ),
      'REGISTRATION_CLOSED' => _t(
        'Registration is currently closed.',
        'التسجيل مغلق حاليًا.',
      ),
      'RATE_LIMITED' =>
        seconds > 0
            ? _t(
                'Too many attempts. Try again in $seconds s.',
                'محاولات كثيرة. حاول مجددًا بعد $seconds ثانية.',
              )
            : _t('You can try again now.', 'يمكنك المحاولة مرة أخرى الآن.'),
      'SESSION_UNAVAILABLE' => _t(
        'A session could not be opened. On the web, check that cookies are enabled.',
        'تعذّر فتح جلسة. على الويب، تأكّد من تفعيل ملفات تعريف الارتباط.',
      ),
      'SECURE_STORAGE_UNAVAILABLE' => _t(
        'Secure storage is unavailable on this device.',
        'التخزين الآمن غير متاح على هذا الجهاز.',
      ),
      'NETWORK_ERROR' => _t(
        'Unable to reach the server. Check your connection and try again.',
        'تعذّر الوصول إلى الخادم. تحقّق من الاتصال وحاول مجددًا.',
      ),
      'INVALID_INPUT' => _t(
        'Check the entered details and try again.',
        'تحقّق من البيانات المدخلة وحاول مجددًا.',
      ),
      _ => _t(
        'Something went wrong. Please try again.',
        'حدث خطأ. يُرجى المحاولة مجددًا.',
      ),
    };
  }

  Future<void> _submit() async {
    if (_busy ||
        _done ||
        _badLink ||
        _retrySeconds > 0 ||
        !_form.currentState!.validate()) {
      setState(() => _submitted = true);
      return;
    }
    final controller = ref.read(authProvider.notifier);
    final locale = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      switch (_mode) {
        case _Mode.login:
          await controller.login(email: _email.text, password: _password.text);
        case _Mode.register:
          await controller.register(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            locale: locale,
          );
        case _Mode.forgot:
          await controller.forgotPassword(_email.text);
        case _Mode.reset:
          await controller.resetPassword(
            token: widget.token!,
            password: _password.text,
          );
        case _Mode.verify:
          await controller.verifyEmail(widget.token!);
        case _Mode.change:
          await controller.changePassword(
            currentPassword: _current.text,
            password: _password.text,
          );
      }
      if (!mounted) return;
      TextInput.finishAutofillContext(shouldSave: _mode == _Mode.login);
      _password.clear();
      _current.clear();
      _confirm.clear();
      setState(() => _done = true);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        if (failure.retryAfter case final wait?) {
          _retryUntil = DateTime.now().add(wait);
          _retryTimer?.cancel();
          _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
            if (!mounted || _retrySeconds == 0) timer.cancel();
            if (mounted) setState(() {});
          });
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? value) => (value ?? '').isEmpty
      ? _t('This field is required.', 'هذا الحقل مطلوب.')
      : null;

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return _t(
        'Enter a valid email address.',
        'أدخل بريدًا إلكترونيًا صالحًا.',
      );
    }
    return null;
  }

  static final _rules = [RegExp('[a-z]'), RegExp('[A-Z]'), RegExp(r'\d')];
  int _passwordScore(String value) =>
      (value.length >= 10 ? 1 : 0) +
      _rules.where((rule) => rule.hasMatch(value)).length;

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (_required(password) case final error?) return error;
    if (password.length > 128) {
      return _t('Use at most 128 characters.', 'استخدم 128 حرفًا بحد أقصى.');
    }
    if (_newPassword && _passwordScore(password) < 4) return _passwordRules;
    if (_mode == _Mode.change && password == _current.text) {
      return _t('Choose a different password.', 'اختر كلمة مرور مختلفة.');
    }
    return null;
  }

  String get _passwordRules => _t(
    'Use 10+ characters with lowercase and uppercase Latin letters and a number.',
    'استخدم 10 أحرف على الأقل، بينها حروف لاتينية صغيرة وكبيرة ورقم.',
  );

  Widget _link(String path, String en, String ar) => TextButton(
    onPressed: _busy ? null : () => context.go(path),
    child: Text(_t(en, ar)),
  );

  @override
  Widget build(BuildContext context) {
    final session = _mode == _Mode.login || _mode == _Mode.change
        ? ref.watch(authProvider)
        : null;
    final restoring = session?.isLoading ?? false;
    final denied = _mode == _Mode.change && session?.asData?.value == null;
    final oauthError = widget.oauthFailed && _failure == null && !_done;
    return AuthLayout(
      title: _title,
      description: _intro,
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_done) ...[
                AuthNotice(_success),
                if (_mode != _Mode.login)
                  _link('/login', 'Back to sign in', 'العودة إلى تسجيل الدخول'),
              ] else if (_badLink) ...[
                AuthNotice(
                  _error(const AuthFailure('INVALID_OR_EXPIRED_TOKEN')),
                  error: true,
                ),
                _link(
                  '/forgot-password',
                  'Request a new link',
                  'اطلب رابطًا جديدًا',
                ),
              ] else if (restoring) ...[
                const LinearProgressIndicator(),
              ] else if (denied) ...[
                _link('/login', 'Back to sign in', 'العودة إلى تسجيل الدخول'),
              ] else ...[
                if (_mode == _Mode.login || _mode == _Mode.register) ...[
                  SegmentedButton<_Mode>(
                    segments: [
                      ButtonSegment(
                        value: _Mode.login,
                        icon: const Icon(Icons.login_rounded),
                        label: Text(_t('Sign in', 'تسجيل الدخول')),
                      ),
                      ButtonSegment(
                        value: _Mode.register,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: Text(_t('Create account', 'إنشاء حساب')),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: _busy
                        ? null
                        : (selection) => context.go(
                            selection.first == _Mode.login
                                ? '/login'
                                : '/register',
                          ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (_mode == _Mode.register) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.looks_one_outlined, size: 18),
                        label: Text(_t('Create account', 'أنشئ الحساب')),
                      ),
                      Chip(
                        avatar: const Icon(
                          Icons.mark_email_read_outlined,
                          size: 18,
                        ),
                        label: Text(_t('Verify email', 'أكّد البريد')),
                      ),
                      Chip(
                        avatar: const Icon(
                          Icons.rocket_launch_outlined,
                          size: 18,
                        ),
                        label: Text(_t('Start preparing', 'ابدأ التحضير')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
                if (oauthError)
                  AuthNotice(
                    _t(
                      'Google sign-in did not finish. Please try again.',
                      'لم يكتمل تسجيل الدخول عبر Google. حاول مجددًا.',
                    ),
                    error: true,
                  ),
                if (_failure case final failure?) ...[
                  AuthNotice(
                    _error(failure),
                    error: _retrySeconds != 0 || failure.code != 'RATE_LIMITED',
                    live: failure.code != 'RATE_LIMITED' || _retrySeconds == 0,
                  ),
                  if (failure.code == 'INVALID_OR_EXPIRED_TOKEN')
                    _link(
                      '/forgot-password',
                      'Request a new link',
                      'اطلب رابطًا جديدًا',
                    ),
                ],
                if (_mode == _Mode.register)
                  _spacing(
                    TextFormField(
                      controller: _name,
                      enabled: !_busy,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: _t('Full name', 'الاسم الكامل'),
                        hintText: _t(
                          'How should we address you?',
                          'كيف تحب أن نناديك؟',
                        ),
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        final name = value?.trim() ?? '';
                        if (name.length > 100) {
                          return _t(
                            'Use at most 100 characters.',
                            'استخدم 100 حرف بحد أقصى.',
                          );
                        }
                        return _required(name);
                      },
                    ),
                  ),
                if (_hasEmail)
                  _spacing(
                    TextFormField(
                      controller: _email,
                      enabled: !_busy,
                      autofillHints: _mode == _Mode.login
                          ? const [AutofillHints.username, AutofillHints.email]
                          : const [AutofillHints.email],
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      autocorrect: false,
                      textInputAction: _mode == _Mode.forgot
                          ? TextInputAction.done
                          : TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: _t('Email address', 'البريد الإلكتروني'),
                        hintText: 'name@example.com',
                        prefixIcon: const Icon(Icons.alternate_email_rounded),
                      ),
                      validator: _validateEmail,
                      onFieldSubmitted: _mode == _Mode.forgot
                          ? (_) => _submit()
                          : null,
                    ),
                  ),
                if (_mode == _Mode.change)
                  _spacing(
                    _PasswordField(
                      controller: _current,
                      label: _t('Current password', 'كلمة المرور الحالية'),
                      showCaps: _capsLock,
                      enabled: !_busy,
                      validator: _required,
                    ),
                  ),
                if (_mode == _Mode.login || _newPassword)
                  _spacing(
                    _PasswordField(
                      controller: _password,
                      label: _newPassword
                          ? _t('New password', 'كلمة المرور الجديدة')
                          : _t('Password', 'كلمة المرور'),
                      enabled: !_busy,
                      showCaps: _capsLock,
                      validator: _validatePassword,
                      newPassword: _newPassword,
                      submit: _submit,
                    ),
                  ),
                if (_newPassword)
                  _spacing(
                    _PasswordField(
                      controller: _confirm,
                      label: _t(
                        'Confirm new password',
                        'أكّد كلمة المرور الجديدة',
                      ),
                      enabled: !_busy,
                      showCaps: _capsLock,
                      newPassword: true,
                      submit: _submit,
                      validator: (value) {
                        if (_required(value) case final error?) return error;
                        return value == _password.text
                            ? null
                            : _t(
                                'Passwords do not match.',
                                'كلمتا المرور غير متطابقتين.',
                              );
                      },
                    ),
                  ),
                if (_newPassword) _spacing(_passwordMeter(context)),
                FilledButton(
                  onPressed: _busy || _retrySeconds > 0 ? null : _submit,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_action),
                ),
                if (_mode == _Mode.login)
                  Wrap(
                    spacing: 8,
                    children: [
                      _link(
                        '/forgot-password',
                        'Forgot password?',
                        'نسيت كلمة المرور؟',
                      ),
                      _link('/register', 'Create an account', 'أنشئ حسابًا'),
                    ],
                  )
                else if (_mode == _Mode.change)
                  TextButton(
                    onPressed: _busy ? null : _logout,
                    child: Text(_t('Sign out', 'تسجيل الخروج')),
                  )
                else
                  _link('/login', 'Back to sign in', 'العودة إلى تسجيل الدخول'),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    setState(() => _busy = true);
    try {
      await ref.read(authProvider.notifier).logout();
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _spacing(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);

  Widget _passwordMeter(BuildContext context) => ValueListenableBuilder(
    valueListenable: _password,
    builder: (context, value, _) {
      final score = _passwordScore(value.text);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: score / 4,
              semanticsLabel: _t(
                'Password requirements met',
                'متطلبات كلمة المرور المستوفاة',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final (ok, en, ar) in [
                (
                  value.text.length >= 10,
                  '10+ characters',
                  '10 أحرف على الأقل',
                ),
                (
                  _rules[0].hasMatch(value.text),
                  'Lowercase letter',
                  'حرف صغير',
                ),
                (
                  _rules[1].hasMatch(value.text),
                  'Uppercase letter',
                  'حرف كبير',
                ),
                (_rules[2].hasMatch(value.text), 'Number', 'رقم'),
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 5,
                  children: [
                    Icon(
                      ok ? Icons.check_circle_rounded : Icons.circle_outlined,
                      size: 17,
                      color: ok
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                    Text(
                      _t(en, ar),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
            ],
          ),
        ],
      );
    },
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.enabled,
    required this.showCaps,
    required this.validator,
    this.newPassword = false,
    this.submit,
  });
  final TextEditingController controller;
  final String label;
  final bool enabled;
  final bool showCaps;
  final FormFieldValidator<String> validator;
  final bool newPassword;
  final VoidCallback? submit;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    // Password managers fill the controller from outside the widget;
    // repaint so a filled field never still looks empty.
    widget.controller.addListener(_repaint);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_repaint);
    super.dispose();
  }

  void _repaint() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Focus(
    onFocusChange: (focused) => setState(() => _focused = focused),
    child: TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      validator: widget.validator,
      autofillHints: [
        widget.newPassword ? AutofillHints.newPassword : AutofillHints.password,
      ],
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      textDirection: TextDirection.ltr,
      textInputAction: widget.submit == null
          ? TextInputAction.next
          : TextInputAction.done,
      onFieldSubmitted: widget.submit == null ? null : (_) => widget.submit!(),
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(
          widget.controller.text.isEmpty
              ? Icons.lock_outline_rounded
              : Icons.lock_rounded,
        ),
        helperText: _focused && widget.showCaps
            ? tr(context, 'Caps Lock is on.', 'مفتاح Caps Lock مفعّل.')
            : null,
        suffixIcon: IconButton(
          onPressed: widget.enabled
              ? () => setState(() => _hidden = !_hidden)
              : null,
          tooltip: _hidden
              ? tr(context, 'Show password', 'أظهر كلمة المرور')
              : tr(context, 'Hide password', 'أخفِ كلمة المرور'),
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    ),
  );
}
