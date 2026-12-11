import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/services/update_service.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/auth_notifier.dart';
import 'package:ps_track/presentation/providers/backup_controller.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/widgets/brand_version_card.dart';
import 'package:url_launcher/url_launcher.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  bool _checkingUpdate = false;

  @override
  Widget build(BuildContext context) {
    final versionAsync = ref.watch(appVersionProvider);
    final authState = ref.watch(authProvider);
    final syncState = ref.watch(syncProvider);
    final versionLabel = versionAsync.maybeWhen(
      data: (v) => v.displayLabel,
      orElse: () => 'v1.1.0 (2)',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งค่า & สำรองข้อมูล')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LayoutBreakpoints.maxTaskListWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                BrandVersionCard(versionLabel: versionLabel),
                if (authState.isAuthenticated) ...[
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.account_circle_outlined),
                      title: Text(authState.email ?? ''),
                      subtitle: Text(
                        syncState.status == SyncStatus.offline
                            ? 'สถานะ: ออฟไลน์ (จะซิงค์เมื่อมีเน็ต)'
                            : 'ซิงค์กับเซิร์ฟเวอร์แล้ว',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          await ref.read(authProvider.notifier).logout();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Text('ออกจากระบบ'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.system_update_outlined),
                    title: const Text('ตรวจสอบเวอร์ชันใหม่'),
                    subtitle: const Text('เช็กอัปเดตล่าสุดจาก GitHub Releases'),
                    trailing: _checkingUpdate
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: _checkingUpdate ? null : _handleCheckUpdate,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.upload_file_outlined),
                    title: const Text('Export สำรองข้อมูล (JSON)'),
                    subtitle:
                        const Text('บันทึกหรือแชร์ข้อมูล Tasks และ Notes ทั้งหมด'),
                    trailing: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: _busy ? null : _handleExport,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.download_outlined),
                    title: const Text('Import กู้คืนข้อมูล (JSON)'),
                    subtitle: const Text(
                      'เลือกโหมดรวมข้อมูล (Merge) หรือแทนที่ทั้งหมด (Replace)',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy ? null : _handleImport,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleCheckUpdate() async {
    setState(() => _checkingUpdate = true);
    try {
      final result = await ref.read(updateServiceProvider).checkForUpdate();
      if (!mounted) return;
      if (!result.hasUpdate) {
        _showMessage('คุณใช้งานเวอร์ชันล่าสุดแล้ว (v${result.currentVersion})');
        return;
      }
      await _showUpdateDialog(result);
    } on UpdateCheckException catch (e) {
      if (mounted) _showMessage(e.message);
    } catch (e) {
      if (mounted) _showMessage('ตรวจสอบอัปเดตไม่สำเร็จ: $e');
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _showUpdateDialog(UpdateCheckResult result) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('พบเวอร์ชันใหม่ v${result.latestVersion}'),
        content: SingleChildScrollView(
          child: Text(
            (result.releaseNotes?.trim().isNotEmpty ?? false)
                ? result.releaseNotes!.trim()
                : 'มีอัปเดตเวอร์ชันใหม่พร้อมให้ดาวน์โหลดแล้ว',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('ไว้ทีหลัง'),
          ),
          if (result.downloadUrl != null)
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await launchUrl(
                  Uri.parse(result.downloadUrl!),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: const Text('ดาวน์โหลดอัปเดต'),
            ),
        ],
      ),
    );
  }

  Future<void> _handleExport() async {
    setState(() => _busy = true);
    try {
      await ref.read(backupControllerProvider).exportBackup();
      if (mounted) _showMessage('ส่งออกไฟล์สำรองข้อมูลเรียบร้อยแล้ว');
    } catch (e) {
      if (mounted) _showMessage('ส่งออกข้อมูลไม่สำเร็จ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleImport() async {
    setState(() => _busy = true);
    try {
      final payload =
          await ref.read(backupControllerProvider).pickAndParseBackup();
      if (payload == null || !mounted) return;
      final mode = await _askImportMode(payload);
      if (mode == null || !mounted) return;

      await ref.read(backupControllerProvider).applyImport(payload, mode);
      if (mounted) {
        _showMessage(
          'นำเข้า ${payload.tasks.length} งาน และ ${payload.notes.length} โน้ต เรียบร้อยแล้ว',
        );
      }
    } on BackupValidationException catch (e) {
      if (mounted) _showMessage(e.message);
    } catch (e) {
      if (mounted) _showMessage('นำเข้าข้อมูลไม่สำเร็จ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ImportMode?> _askImportMode(BackupPayload payload) {
    return showDialog<ImportMode>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('เลือกรูปแบบการนำเข้า'),
        content: Text(
          'พบข้อมูลในไฟล์: ${payload.tasks.length} งาน, ${payload.notes.length} โน้ต\n'
          'ต้องการรวมกับข้อมูลเดิม หรือแทนที่ทั้งหมด?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('ยกเลิก'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(ImportMode.replace),
            child: const Text('แทนที่ทั้งหมด'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ImportMode.merge),
            child: const Text('รวมข้อมูล (Merge)'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}
