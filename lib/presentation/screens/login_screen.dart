import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/services/auth_api_service.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/auth_notifier.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _busy = false;
  String? _error;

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
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            'assets/icon/app_icon.png',
                            width: 64,
                            height: 64,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'เข้าสู่ระบบ Put & Track',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'เข้าสู่ระบบด้วยบัญชี Google (เฉพาะ Whitelist)',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _busy ? null : _signInWithGoogle,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login_rounded),
                        label: const Text('เข้าสู่ระบบด้วย Google'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'อนุญาตเฉพาะบัญชี Gmail ที่ได้รับสิทธิ์เท่านั้น',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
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

  Future<void> _signInWithGoogle() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final authApi = ref.read(authApiServiceProvider);
      final callbackUrl = await FlutterWebAuth2.authenticate(
        url: authApi.googleMobileStartUrl,
        callbackUrlScheme: AuthApiService.mobileCallbackScheme,
      );
      final code = authApi.parseGoogleCallbackCode(callbackUrl);
      final hasLocal =
          await ref.read(authProvider.notifier).loginWithGoogleCode(code);

      if (hasLocal && mounted) {
        final keepLocal = await _askLocalMigration();
        if (keepLocal == false) {
          await ref.read(authProvider.notifier).clearLocalDataBeforeSync();
        }
      }
      await ref.read(syncProvider.notifier).syncNow(silent: true);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.code == 'CANCELED'
            ? 'ยกเลิกการเข้าสู่ระบบด้วย Google แล้ว'
            : 'ไม่สามารถเปิดหน้าเข้าสู่ระบบ Google ได้ (${e.code})';
      });
    } on AuthApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้');
      }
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
