import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../themes/app_colors.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/app_snackbar.dart';

final _googleSignInReg = GoogleSignIn(
  serverClientId:
      '791895026818-ftj9g9i54fsa6j13jq97bho0kd3famit.apps.googleusercontent.com',
  scopes: ['email', 'profile'],
);

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _loading = false;
  bool _googleLoading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _agreeTerms = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  // ─── إنشاء حساب بالبريد الإلكتروني ─────────────────────────────────────
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      AppSnackbar.error(context, 'يرجى الموافقة على الشروط والأحكام');
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
        data: {'full_name': _nameCtrl.text.trim()},
      );

      if (res.user != null) {
        await Supabase.instance.client.from('users').upsert({
          'id': res.user!.id,
          'email': _emailCtrl.text.trim(),
          'full_name': _nameCtrl.text.trim(),
        });

        if (mounted) {
          // تحقق إذا كان يحتاج تأكيد البريد
          if (res.session == null) {
            _showEmailConfirmationDialog();
          } else {
            context.go('/auth/interests');
          }
        }
      }
    } on AuthException catch (e) {
      if (mounted) AppSnackbar.error(context, _translateAuthError(e.message));
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'حدث خطأ، يرجى المحاولة مجدداً');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── إنشاء حساب بـ Google ─────────────────────────────────────────────
  Future<void> _signUpWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final googleUser = await _googleSignInReg.signIn();
      if (googleUser == null) {
        if (mounted) setState(() => _googleLoading = false);
        return;
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if (idToken == null) throw Exception('فشل في الحصول على رمز الهوية');

      await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      if (mounted) context.go('/home');
    } on AuthException catch (e) {
      if (mounted) AppSnackbar.error(context, _translateAuthError(e.message));
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'تعذّر التسجيل بـ Google. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  String _translateAuthError(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('user already registered') ||
        m.contains('already been registered')) {
      return 'هذا البريد الإلكتروني مسجل بالفعل';
    }
    if (m.contains('password should be at least')) {
      return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
    }
    if (m.contains('invalid email')) return 'صيغة البريد الإلكتروني غير صحيحة';
    if (m.contains('network')) return 'تحقق من اتصال الإنترنت';
    return msg;
  }

  // ─── نافذة تأكيد البريد ────────────────────────────────────────────────
  void _showEmailConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.mark_email_read_outlined,
                    color: AppColors.primary, size: 34),
              ),
              const SizedBox(height: 16),
              const Text(
                'تحقق من بريدك!',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'تم إرسال رابط التأكيد إلى بريدك الإلكتروني.\nافتح رابط التأكيد ثم سجّل دخولك.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    minimumSize: const Size(0, 46),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    context.go('/auth/login');
                  },
                  child: const Text(
                    'تسجيل الدخول',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => context.go('/auth/login'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),

              const Text(
                'إنشاء حساب جديد ✨',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'ابدأ رحلة التعلم اليوم مجاناً',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 28),

              // ─── زر Google ─────────────────────────────────────
              _GoogleRegisterButton(
                onPressed: _googleLoading ? null : _signUpWithGoogle,
                isLoading: _googleLoading,
              ),

              const SizedBox(height: 20),

              // ─── فاصل ──────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                      child:
                          Divider(color: Colors.grey.shade200, thickness: 1.5)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'أو أنشئ حساباً بالبريد',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                  Expanded(
                      child:
                          Divider(color: Colors.grey.shade200, thickness: 1.5)),
                ],
              ),

              const SizedBox(height: 20),

              // ─── Form ─────────────────────────────────────────
              Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // الاسم الكامل
                    CustomTextField(
                      controller: _nameCtrl,
                      label: 'الاسم الكامل',
                      hint: 'محمد أحمد',
                      prefixIcon: Icons.person_outline,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'يرجى إدخال الاسم الكامل';
                        }
                        if (v.trim().length < 3) return 'الاسم قصير جداً';
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // البريد الإلكتروني
                    CustomTextField(
                      controller: _emailCtrl,
                      label: 'البريد الإلكتروني',
                      hint: 'example@email.com',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email_outlined,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'يرجى إدخال البريد الإلكتروني';
                        }
                        if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$')
                            .hasMatch(v.trim())) {
                          return 'صيغة البريد الإلكتروني غير صحيحة';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // كلمة المرور
                    CustomTextField(
                      controller: _passCtrl,
                      label: 'كلمة المرور',
                      hint: '8 أحرف على الأقل',
                      obscureText: _obscurePass,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textHint,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePass = !_obscurePass),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'يرجى إدخال كلمة المرور';
                        }
                        if (v.length < 8) {
                          return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // تأكيد كلمة المرور
                    CustomTextField(
                      controller: _confirmPassCtrl,
                      label: 'تأكيد كلمة المرور',
                      hint: 'أعد إدخال كلمة المرور',
                      obscureText: _obscureConfirm,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textHint,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'يرجى تأكيد كلمة المرور';
                        }
                        if (v != _passCtrl.text) {
                          return 'كلمتا المرور غير متطابقتين';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // ─── موافقة الشروط والأحكام ─────────────────
                    _TermsCheckbox(
                      value: _agreeTerms,
                      onChanged: (v) =>
                          setState(() => _agreeTerms = v ?? false),
                      onTermsTap: () => _showLegalSheet(context, isTerms: true),
                      onPrivacyTap: () =>
                          _showLegalSheet(context, isTerms: false),
                    ),

                    const SizedBox(height: 24),

                    // زر إنشاء الحساب
                    CustomButton(
                      text: 'إنشاء الحساب',
                      onPressed: _register,
                      isLoading: _loading,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'لديك حساب بالفعل؟ ',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/auth/login'),
                      child: const Text(
                        'تسجيل الدخول',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Bottom Sheet الشروط والأحكام / سياسة الخصوصية ─────────────────────
  void _showLegalSheet(BuildContext context, {required bool isTerms}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isTerms
                          ? Icons.description_outlined
                          : Icons.privacy_tip_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isTerms ? 'الشروط والأحكام' : 'سياسة الخصوصية',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textHint),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Text(
                  isTerms ? _termsContent : _privacyContent,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.8,
                  ),
                ),
              ),
            ),
            // زر الموافقة
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    setState(() => _agreeTerms = true);
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'موافق وأقبل',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Widget موافقة الشروط ─────────────────────────────────────────────────
class _TermsCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  const _TermsCheckbox({
    required this.value,
    required this.onChanged,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: value ? const Color(0xFFF0FBF4) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value ? AppColors.primaryLight : Colors.grey.shade200,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Checkbox مخصص
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: value ? AppColors.primary : Colors.grey.shade300,
                  width: 1.5,
                ),
              ),
              child: value
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'أوافق على ',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                  children: [
                    TextSpan(
                      text: 'الشروط والأحكام',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                      recognizer: TapGestureRecognizer()..onTap = onTermsTap,
                    ),
                    const TextSpan(text: ' و'),
                    TextSpan(
                      text: ' سياسة الخصوصية',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                      recognizer: TapGestureRecognizer()..onTap = onPrivacyTap,
                    ),
                  ],
                ),
                textDirection: TextDirection.rtl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── زر Google للتسجيل ───────────────────────────────────────────────────────
class _GoogleRegisterButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const _GoogleRegisterButton({this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isLoading
            ? const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2.5,
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/icons/google.png',
                    width: 22,
                    height: 22,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.g_mobiledata,
                      color: Colors.red,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'التسجيل بحساب Google',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFF3C4043),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─── محتوى الشروط والأحكام ────────────────────────────────────────────────
const _termsContent = '''
آخر تحديث: أبريل 2026

مرحباً بك في تعلّمو! باستخدامك لهذا التطبيق، فأنت توافق على الشروط والأحكام التالية:

1. استخدام التطبيق
يُمنح لك بموجب هذه الشروط ترخيصاً محدوداً وغير حصري لاستخدام تطبيق تعلّمو للأغراض الشخصية غير التجارية فقط.

2. الحساب والمسؤولية
أنت مسؤول عن الحفاظ على سرية بيانات حسابك، وعن جميع الأنشطة التي تجري باستخدام حسابك. يجب أن تكون بالغاً أو تحت إشراف ولي أمر.

3. المحتوى التعليمي
محتوى التطبيق مقدم لأغراض تعليمية فقط. يعتمد التطبيق على محتوى يوتيوب المتاح للعموم ولا يدّعي ملكيته.

4. القيود
لا يجوز لك نسخ أو توزيع أو تعديل أو استخدام محتوى التطبيق تجارياً دون إذن كتابي مسبق.

5. إنهاء الخدمة
نحتفظ بالحق في إيقاف أو إنهاء خدمتك في أي وقت في حال انتهاك هذه الشروط.

6. التعديلات
قد نقوم بتحديث هذه الشروط من وقت لآخر. سيتم إخطارك بأي تغييرات جوهرية عبر التطبيق.

للتواصل: support@taalamo.app
''';

const _privacyContent = '''
آخر تحديث: أبريل 2026

تعلّمو تحترم خصوصيتك وتلتزم بحماية بياناتك الشخصية.

1. البيانات التي نجمعها
• معلومات الحساب: الاسم، البريد الإلكتروني، كلمة المرور (مشفرة).
• بيانات الاستخدام: الكورسات التي شاهدتها، التقدم في التعلم، الاختبارات.
• بيانات الجهاز: نوع الجهاز ونظام التشغيل لتحسين التجربة.

2. كيف نستخدم البيانات
• تقديم وتحسين خدمات التطبيق.
• تخصيص تجربتك التعليمية.
• إرسال إشعارات تعليمية (يمكن تعطيلها).

3. مشاركة البيانات
لا نبيع بياناتك أو نشاركها مع أطراف ثالثة إلا:
• عند الضرورة لتقديم الخدمة (Supabase للبيانات، Firebase للإشعارات).
• بموجب متطلبات قانونية.

4. حماية البيانات
نستخدم تشفير SSL/TLS لحماية بياناتك أثناء النقل، وتشفير البيانات في الخوادم.

5. حقوقك
يحق لك طلب حذف حسابك وبياناتك في أي وقت عبر التواصل معنا.

6. ملفات تعريف الارتباط
نستخدم تقنيات مشابهة لتحسين تجربتك وقياس الأداء بشكل مجهول.

للتواصل: privacy@taalamo.app
''';
