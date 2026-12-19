import { z } from 'zod';

const isoDateString = z.string().datetime({ offset: true });

export const wirePersonalTemplateItemSchema = z.object({
  id: z.string().min(1).max(128),
  sortOrder: z.number().int().min(0),
  name: z.string().min(1).max(200),
  defaultQty: z.number().min(0).max(1000000),
  unit: z.string().min(1).max(50),
  step: z.number().positive().max(10000).default(1),
});
export type WirePersonalTemplateItem = z.infer<typeof wirePersonalTemplateItemSchema>;

export const wirePersonalTemplateSchema = z.object({
  id: z.string().min(1).max(128),
  code: z.string().min(1).max(64),
  name: z.string().min(1).max(200),
  category: z.string().max(100).default('สั่งวัตถุดิบ'),
  description: z.string().max(1000).nullable().optional(),
  updatedAt: isoDateString,
  items: z.array(wirePersonalTemplateItemSchema),
});
export type WirePersonalTemplate = z.infer<typeof wirePersonalTemplateSchema>;

export interface AdminPersonalTemplate extends WirePersonalTemplate {
  isActive: boolean;
  assignedEmails: string[];
  createdAt: string;
}

const templateItemInputSchema = z.object({
  id: z.string().min(1).max(128).optional(),
  name: z.string().trim().min(1, 'กรุณากรอกชื่อรายการ').max(200),
  defaultQty: z.coerce.number().min(0, 'จำนวนต้องไม่ติดลบ').max(1000000),
  unit: z.string().trim().min(1, 'กรุณากรอกหน่วย').max(50),
  step: z.coerce.number().positive('ขั้นปรับต้องมากกว่า 0').max(10000).default(1),
});
export type TemplateItemInput = z.infer<typeof templateItemInputSchema>;

const normalizedEmailsSchema = z
  .array(z.string().trim().email('รูปแบบอีเมลไม่ถูกต้อง').max(255))
  .max(200)
  .default([])
  .transform((list) => Array.from(new Set(list.map((e) => e.toLowerCase()))));

export const createTemplateSchema = z.object({
  code: z
    .string()
    .trim()
    .min(1, 'กรุณากรอกรหัส Template (เช่น Raw1)')
    .max(64),
  name: z.string().trim().min(1, 'กรุณากรอกชื่อ Template').max(200),
  category: z.string().trim().max(100).default('สั่งวัตถุดิบ'),
  description: z.string().trim().max(1000).nullable().optional(),
  isActive: z.boolean().default(true),
  items: z
    .array(templateItemInputSchema)
    .min(1, 'ต้องมีรายการอย่างน้อย 1 รายการ')
    .max(200),
  assignedEmails: normalizedEmailsSchema,
});
export type CreateTemplateInput = z.infer<typeof createTemplateSchema>;

export const updateTemplateSchema = createTemplateSchema.partial();
export type UpdateTemplateInput = z.infer<typeof updateTemplateSchema>;
