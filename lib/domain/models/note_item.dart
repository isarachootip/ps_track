import 'package:flutter/foundation.dart';

@immutable
class NoteItem {
  const NoteItem({
    required this.id,
    required this.title,
    required this.content,
    this.isPinned = false,
    this.colorIndex = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String content;
  final bool isPinned;
  final int colorIndex;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  String? validate() {
    if (title.trim().isEmpty && content.trim().isEmpty) {
      return 'กรุณากรอกหัวข้อหรือเนื้อหาโน้ต';
    }
    return null;
  }

  NoteItem copyWith({
    String? id,
    String? title,
    String? content,
    bool? isPinned,
    int? colorIndex,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return NoteItem(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      isPinned: isPinned ?? this.isPinned,
      colorIndex: colorIndex ?? this.colorIndex,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NoteItem &&
        other.id == id &&
        other.title == title &&
        other.content == content &&
        other.isPinned == isPinned &&
        other.colorIndex == colorIndex &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.deletedAt == deletedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        content,
        isPinned,
        colorIndex,
        createdAt,
        updatedAt,
        deletedAt,
      );
}
