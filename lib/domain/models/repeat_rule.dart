enum RepeatRule {
  none('none', 'ไม่ทำซ้ำ'),
  daily('daily', 'ทุกวัน'),
  weekly('weekly', 'ทุกสัปดาห์'),
  weeklyDays('weekly_days', 'ระบุวันในสัปดาห์'),
  monthly('monthly', 'ทุกเดือน'),
  customDates('custom_dates', 'เลือกวันที่เอง');

  const RepeatRule(this.storageKey, this.label);

  final String storageKey;
  final String label;

  bool get requiresEndDate =>
      this == RepeatRule.daily ||
      this == RepeatRule.weekly ||
      this == RepeatRule.weeklyDays ||
      this == RepeatRule.monthly;

  static RepeatRule fromStorageKey(String? raw) {
    return RepeatRule.values.firstWhere(
      (rule) => rule.storageKey == raw,
      orElse: () => RepeatRule.none,
    );
  }
}

enum RecurrenceEditScope {
  singleOnly('เฉพาะรายการวันนี้'),
  thisAndFollowing('รายการนี้และวันถัดไปทั้งหมด');

  const RecurrenceEditScope(this.label);
  final String label;
}

enum TaskFilter {
  today('วันนี้'),
  upcoming('กำลังจะมาถึง'),
  all('ทั้งหมด');

  const TaskFilter(this.label);
  final String label;
}
