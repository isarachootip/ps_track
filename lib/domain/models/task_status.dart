enum TaskStatus {
  open('open', 'เปิดงาน'),
  inProgress('in_progress', 'กำลังทำ'),
  completed('completed', 'เสร็จแล้ว'),
  cancelled('cancelled', 'ยกเลิก');

  const TaskStatus(this.storageKey, this.label);

  final String storageKey;
  final String label;

  bool get isClosed => this == TaskStatus.completed || this == TaskStatus.cancelled;

  static TaskStatus fromStorageKey(
    String? raw, {
    bool legacyIsCompleted = false,
  }) {
    for (final value in TaskStatus.values) {
      if (value.storageKey == raw) return value;
    }
    return legacyIsCompleted ? TaskStatus.completed : TaskStatus.open;
  }
}
