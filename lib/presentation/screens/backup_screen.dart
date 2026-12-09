import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:ps_track/presentation/providers/backup_controller.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('สำรองและกู้คืนข้อมูล')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Export สำรองข้อมูล (JSON)'),
              subtitle: const Text('บันทึกหรือแชร์ข้อมูล Tasks และ Notes ทั้งหมด'),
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
    );
  }

  Future<void> _handleExport() async {
    setState(() => _busy = true);
    try {
      await ref.read(backupControllerProvider).exportBackup();
      if (!mounted) return;
      _showMessage('ส่งออกไฟล์สำรองข้อมูลเรียบร้อยแล้ว');
    } catch (e) {
      if (!mounted) return;
      _showMessage('ส่งออกข้อมูลไม่สำเร็จ: $e');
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
      if (!mounted) return;
      _showMessage(
        'นำเข้า ${payload.tasks.length} งาน และ ${payload.notes.length} โน้ต เรียบร้อยแล้ว',
      );
    } on BackupValidationException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
    } catch (e) {
      if (!mounted) return;
      _showMessage('นำเข้าข้อมูลไม่สำเร็จ: $e');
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
