import { z } from 'zod';

export const taskStatusSchema = z.enum([
  'open',
  'in_progress',
  'completed',
  'cancelled',
]);
export type TaskStatusValue = z.infer<typeof taskStatusSchema>;

export const repeatRuleSchema = z.enum([
  'none',
  'daily',
  'weekly',
  'weekly_days',
  'monthly',
  'custom_dates',
]);
export type RepeatRuleValue = z.infer<typeof repeatRuleSchema>;

export const recurrenceEditScopeSchema = z.enum(['single_only', 'this_and_following']);
export type RecurrenceEditScopeValue = z.infer<typeof recurrenceEditScopeSchema>;

const isoDateString = z.string().datetime({ offset: true });
const dateOnlyString = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);

export const wireTaskSchema = z.object({
  id: z.string().min(1).max(128),
  title: z.string().min(1).max(500),
  description: z.string().max(10000).nullable().optional(),
  scheduledDate: dateOnlyString.nullable().optional(),
  startMinutes: z.number().int().min(0).max(1439).nullable().optional(),
  endMinutes: z.number().int().min(0).max(1439).nullable().optional(),
  repeatRule: repeatRuleSchema.default('none'),
  repeatEndDate: dateOnlyString.nullable().optional(),
  repeatWeekdays: z.string().max(64).nullable().optional(),
  recurrenceGroupId: z.string().max(128).nullable().optional(),
  personalTemplateId: z.string().min(1).max(128).nullable().optional(),
  reminderOffsetMinutes: z.number().int().min(0).max(10080).nullable().optional(),
  notificationId: z.number().int().default(0),
  status: taskStatusSchema.default('open'),
  isCompleted: z.boolean().default(false),
  completedAt: isoDateString.nullable().optional(),
  createdAt: isoDateString,
  updatedAt: isoDateString,
  deletedAt: isoDateString.nullable().optional(),
});
export type WireTask = z.infer<typeof wireTaskSchema>;

export const wireNoteSchema = z.object({
  id: z.string().min(1).max(128),
  title: z.string().max(500).default(''),
  content: z.string().max(50000).default(''),
  isPinned: z.boolean().default(false),
  colorIndex: z.number().int().min(0).max(20).default(0),
  createdAt: isoDateString,
  updatedAt: isoDateString,
  deletedAt: isoDateString.nullable().optional(),
});
export type WireNote = z.infer<typeof wireNoteSchema>;

export const syncRequestSchema = z.object({
  lastSyncedAt: isoDateString.nullable().optional(),
  tasks: z.array(wireTaskSchema).max(2000).default([]),
  notes: z.array(wireNoteSchema).max(2000).default([]),
});
export type SyncRequestPayload = z.infer<typeof syncRequestSchema>;

export const createTaskWebSchema = z.object({
  title: z.string().trim().min(1, 'กรุณากรอกชื่องาน').max(500),
  description: z.string().max(10000).nullable().optional(),
  scheduledDate: dateOnlyString.nullable().optional(),
  startMinutes: z.number().int().min(0).max(1439).nullable().optional(),
  endMinutes: z.number().int().min(0).max(1439).nullable().optional(),
  repeatRule: repeatRuleSchema.default('none'),
  repeatEndDate: dateOnlyString.nullable().optional(),
  repeatWeekdays: z.array(z.number().int().min(1).max(7)).max(7).default([]),
  customDates: z.array(dateOnlyString).max(365).default([]),
  reminderOffsetMinutes: z.number().int().min(0).max(10080).nullable().optional(),
  personalTemplateId: z.string().min(1).max(128).nullable().optional(),
  status: taskStatusSchema.default('open'),
});
export type CreateTaskWebInput = z.infer<typeof createTaskWebSchema>;

export const updateTaskWebSchema = createTaskWebSchema.partial().extend({
  editScope: recurrenceEditScopeSchema.default('single_only'),
});
export type UpdateTaskWebInput = z.infer<typeof updateTaskWebSchema>;

export const createNoteWebSchema = z.object({
  title: z.string().trim().max(500).default(''),
  content: z.string().max(50000).default(''),
  isPinned: z.boolean().default(false),
  colorIndex: z.number().int().min(0).max(5).default(0),
});

export const updateNoteWebSchema = createNoteWebSchema.partial();
