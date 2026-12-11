import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/services/auth_api_service.dart';
import 'package:ps_track/presentation/providers/auth_notifier.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: LayoutBreakpoints.maxTaskListWidth,
              ),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 44,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'เข้าสู่ระบบ Put & Track',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ใช้บัญชี @gmail.com เพื่อรับรหัสผ่านแบบใช้ครั้งเดียว (OTP)',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _emailCtrl,
                        enabled: !_otpSent && !_busy,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Gmail Address',
                          hintText: 'yourname@gmail.com',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      if (_otpSent) ...[
                        const SizedBox(height: 14),
                        TextField(
                          controller: _otpCtrl,
                          enabled: !_busy,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'รหัส OTP 6 หลัก',
                            hintText: '000000',
                            prefixIcon: Icon(Icons.pin_outlined),
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed:
                            _busy ? null : (_otpSent ? _verifyOtp : _requestOtp),
                        child: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                _otpSent
                                    ? 'ยืนยันรหัส OTP'
                                    : 'ส่งรหัส OTP ทาง Gmail',
                              ),
                      ),
                      if (_otpSent) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _otpSent = false;
                                    _otpCtrl.clear();
                                    _error = null;
                                  }),
                          child: const Text('เปลี่ยนอีเมล / ขอรหัสใหม่'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _requestOtp() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    if (!email.endsWith('@gmail.com')) {
      setState(() => _error = 'กรุณาใช้อีเมล @gmail.com เท่านั้น');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).requestOtp(email);
      if (mounted) setState(() => _otpSent = true);
    } on AuthApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'กรุณากรอกรหัส OTP 6 หลัก');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hasLocal = await ref
          .read(authProvider.notifier)
          .verifyOtp(_emailCtrl.text.trim(), code);
      if (hasLocal && mounted) {
        final keepLocal = await _askLocalMigration();
        if (keepLocal == false) {
          await ref.read(authProvider.notifier).clearLocalDataBeforeSync();
        }
      }
      await ref.read(syncProvider.notifier).syncNow(silent: true);
    } on AuthApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'ยืนยันรหัส OTP ไม่สำเร็จ');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _askLocalMigration() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('พบข้อมูลเดิมในเครื่อง'),
        content: const Text(
          'พบงานและโน้ตที่บันทึกไว้ก่อนเข้าสู่ระบบ ต้องการนำเข้าบัญชีนี้และซิงค์ขึ้นเซิร์ฟเวอร์หรือไม่?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('ไม่นำเข้า (ใช้ข้อมูลบนเซิร์ฟเวอร์)'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('นำเข้าบัญชีนี้'),
          ),
        ],
      ),
    );
  }
}
