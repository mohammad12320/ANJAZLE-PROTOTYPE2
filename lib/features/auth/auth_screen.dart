import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/ui/app_colors.dart';
import '../../core/ui/motion.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/friendly_error.dart';
import '../legal/legal_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _agreed = false;
  bool _loading = false;
  String? _verificationId;
  static const String _termsVersion = '1.0';

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _recordConsent(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final existing = await ref.get();
    final consent = existing.data()?['consent'];
    final sameVersion = consent is Map && consent['termsVersion'] == _termsVersion;
    await ref.set({
      // Keep the original acceptance date when the same terms version was accepted.
      if (!sameVersion)
        'consent': {
          'termsVersion': _termsVersion,
          'acceptedAt': FieldValue.serverTimestamp(),
        },
      'lastLoginAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _signInGoogle() async {
    if (!_agreed) {
      _showMsg('يرجى الموافقة على شروط الاستخدام أولاً');
      return;
    }
    setState(() => _loading = true);
    try {
      final gUser = await GoogleSignIn().signIn();
      if (gUser == null) return;
      final gAuth = await gUser.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(cred);
      final user = result.user;
      if (user != null) await _recordConsent(user);
      await NotificationService.instance.syncToken();
    } catch (e) {
      _showMsg('تعذّر تسجيل الدخول عبر Google. ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendPhoneCode() async {
    if (!_agreed) {
      _showMsg('يرجى الموافقة على شروط الاستخدام أولاً');
      return;
    }
    final phone = _phoneCtrl.text.trim();
    if (!phone.startsWith('+') || phone.length < 8) {
      _showMsg('أدخل الرقم بالصيغة الدولية، مثال: +9627XXXXXXXX');
      return;
    }
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (cred) async {
          try {
            final result = await FirebaseAuth.instance.signInWithCredential(cred);
            if (result.user != null) await _recordConsent(result.user!);
            await NotificationService.instance.syncToken();
          } catch (e) {
            _showMsg(friendlyError(e));
          } finally {
            if (mounted) setState(() => _loading = false);
          }
        },
        verificationFailed: (e) {
          if (mounted) setState(() => _loading = false);
          _showMsg(friendlyError(e));
        },
        codeSent: (vId, _) {
          if (mounted) {
            setState(() {
              _verificationId = vId;
              _loading = false;
            });
          }
        },
        codeAutoRetrievalTimeout: (vId) {
          _verificationId = vId;
          if (mounted) setState(() => _loading = false);
        },
      );
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      _showMsg(friendlyError(e));
    }
  }

  Future<void> _verifyCode() async {
    if (_verificationId == null) return;
    setState(() => _loading = true);
    try {
      final cred = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _codeCtrl.text.trim(),
      );
      final result = await FirebaseAuth.instance.signInWithCredential(cred);
      if (result.user != null) await _recordConsent(result.user!);
      await NotificationService.instance.syncToken();
    } catch (e) {
      _showMsg('رمز التحقق غير صحيح');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMsg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Stack(children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
              children: [
                FadeSlideIn(child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                  decoration: BoxDecoration(
                    gradient: AppColors.brand,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [BoxShadow(color: AppColors.teal.withValues(alpha: .35), blurRadius: 26, offset: const Offset(0, 12))],
                  ),
                  child: Column(children: [
                    Floaty(child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(23),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Icon(Icons.home_repair_service_rounded, size: 42, color: Colors.white),
                    )),
                    const SizedBox(height: 14),
                    const Text('أنجز لي', style: TextStyle(color: Colors.white, fontSize: 31, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 5),
                    const Text('خدمتك أقرب مما تتخيّل', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 18),
                    const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _Benefit(icon: Icons.verified_user_outlined, label: 'خدمات موثوقة'),
                      SizedBox(width: 16),
                      _Benefit(icon: Icons.bolt_rounded, label: 'طلب سريع'),
                    ]),
                  ]),
                )),
                const SizedBox(height: 25),
                const Text('أهلاً فيك من جديد', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5),
                Text('سجّل دخولك واطلب الخدمة اللي تحتاجها بكل سهولة',
                  style: TextStyle(color: colors.onSurfaceVariant, height: 1.5)),
                const SizedBox(height: 18),
                FadeSlideIn.staggered(index: 2, child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Icon(Icons.login_rounded, color: colors.primary),
                        const SizedBox(width: 8),
                        const Text('تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      ]),
                      const SizedBox(height: 14),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: _agreed,
                        onChanged: _loading ? null : (v) => setState(() => _agreed = v ?? false),
                        title: const Text('أوافق على شروط الاستخدام وسياسة الخصوصية', style: TextStyle(fontSize: 12, height: 1.4)),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      Wrap(
                        spacing: 4,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LegalScreen.terms())),
                            child: const Text('شروط الاستخدام', style: TextStyle(fontSize: 12)),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LegalScreen.privacy())),
                            child: const Text('سياسة الخصوصية', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: _loading ? null : _signInGoogle,
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 27),
                        label: const Text('المتابعة باستخدام Google', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      if (AppConfig.phoneLogin) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 15),
                        child: Row(children: [Expanded(child: Divider()), Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12), child: Text('أو برقم الهاتف'),
                        ), Expanded(child: Divider())]),
                      ),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف مع رمز الدولة',
                          hintText: '+962 7X XXX XXXX',
                          prefixIcon: Icon(Icons.phone_iphone_rounded),
                        ),
                      ),
                      if (_verificationId != null) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _codeCtrl,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'رمز التحقق المرسل برسالة SMS',
                            prefixIcon: Icon(Icons.password_rounded),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        onPressed: _loading ? null : _verificationId == null ? _sendPhoneCode : _verifyCode,
                        icon: Icon(_verificationId == null ? Icons.sms_outlined : Icons.check_circle_outline),
                        label: Text(_verificationId == null ? 'إرسال رمز التحقق' : 'تأكيد الرمز'),
                      ),
                      ],
                    ]),
                  ),
                )),
                const SizedBox(height: 14),
                const SizedBox(height: 12),
                Text('بمتابعتك، نساعدك في الوصول إلى مقدم الخدمة المناسب.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant)),
              ],
            ),
            if (_loading)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: .10),
                  child: const Center(child: Card(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('لحظات من فضلك…'),
                    ]),
                  ))),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Benefit({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 16, color: Colors.white),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
  ]);
}
