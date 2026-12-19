import type {
  PersonalTemplate,
  PersonalTemplateAssignment,
  PersonalTemplateItem,
  Prisma,
} from '@prisma/client';
import { prisma } from '@/lib/data/prisma';
import { AppError } from '@/lib/domain/errors';
import type {
  AdminPersonalTemplate,
  CreateTemplateInput,
  UpdateTemplateInput,
  WirePersonalTemplate,
} from '@/lib/domain/personal-template-schemas';

type TemplateWithItems = PersonalTemplate & {
  items: PersonalTemplateItem[];
};

type TemplateWithRelations = TemplateWithItems & {
  assignments: PersonalTemplateAssignment[];
};

function toWireTemplate(row: TemplateWithItems): WirePersonalTemplate {
  return {
    id: row.id,
    code: row.code,
    name: row.name,
    category: row.category,
    description: row.description,
    updatedAt: row.updatedAt.toISOString(),
    items: [...row.items]
      .sort((a, b) => a.sortOrder - b.sortOrder)
      .map((item) => ({
        id: item.id,
        sortOrder: item.sortOrder,
        name: item.name,
        defaultQty: item.defaultQty,
        unit: item.unit,
        step: item.step,
      })),
  };
}

function toAdminTemplate(row: TemplateWithRelations): AdminPersonalTemplate {
  return {
    ...toWireTemplate(row),
    isActive: row.isActive,
    createdAt: row.createdAt.toISOString(),
    assignedEmails: row.assignments.map((a) => a.userEmail).sort(),
  };
}

export async function listAssignedTemplatesForEmail(
  email: string,
): Promise<WirePersonalTemplate[]> {
  const normalized = email.trim().toLowerCase();
  const rows = await prisma.personalTemplate.findMany({
    where: {
      isActive: true,
      assignments: { some: { userEmail: normalized } },
    },
    include: { items: { orderBy: { sortOrder: 'asc' } } },
    orderBy: [{ code: 'asc' }, { name: 'asc' }],
  });
  return rows.map(toWireTemplate);
}

export async function listAllAdminTemplates(): Promise<AdminPersonalTemplate[]> {
  const rows = await prisma.personalTemplate.findMany({
    include: {
      items: { orderBy: { sortOrder: 'asc' } },
      assignments: { orderBy: { userEmail: 'asc' } },
    },
    orderBy: [{ code: 'asc' }, { updatedAt: 'desc' }],
  });
  return rows.map(toAdminTemplate);
}

function mapPrismaUniqueError(err: unknown): never {
  if (
    typeof err === 'object' &&
    err !== null &&
    'code' in err &&
    (err as { code?: string }).code === 'P2002'
  ) {
    throw new AppError(409, 'รหัส Template นี้มีอยู่ในระบบแล้ว');
  }
  throw err;
}

export async function createAdminTemplate(
  input: CreateTemplateInput,
): Promise<AdminPersonalTemplate> {
  try {
    const created = await prisma.personalTemplate.create({
      data: {
        code: input.code,
        name: input.name,
        category: input.category,
        description: input.description ?? null,
        isActive: input.isActive,
        items: {
          create: input.items.map((item, idx) => ({
            sortOrder: idx,
            name: item.name,
            defaultQty: item.defaultQty,
            unit: item.unit,
            step: item.step,
          })),
        },
        assignments: {
          create: input.assignedEmails.map((userEmail) => ({ userEmail })),
        },
      },
      include: {
        items: { orderBy: { sortOrder: 'asc' } },
        assignments: { orderBy: { userEmail: 'asc' } },
      },
    });
    return toAdminTemplate(created);
  } catch (err) {
    mapPrismaUniqueError(err);
  }
}

export async function updateAdminTemplate(
  id: string,
  input: UpdateTemplateInput,
): Promise<AdminPersonalTemplate> {
  const existing = await prisma.personalTemplate.findUnique({ where: { id } });
  if (!existing) {
    throw new AppError(404, 'ไม่พบ Template ที่ต้องการแก้ไข');
  }

  try {
    const updated = await prisma.$transaction(async (tx: Prisma.TransactionClient) => {
      if (input.items !== undefined) {
        await tx.personalTemplateItem.deleteMany({ where: { templateId: id } });
      }
      if (input.assignedEmails !== undefined) {
        await tx.personalTemplateAssignment.deleteMany({ where: { templateId: id } });
      }

      return tx.personalTemplate.update({
        where: { id },
        data: {
          ...(input.code !== undefined ? { code: input.code } : {}),
          ...(input.name !== undefined ? { name: input.name } : {}),
          ...(input.category !== undefined ? { category: input.category } : {}),
          ...(input.description !== undefined ? { description: input.description } : {}),
          ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
          ...(input.items !== undefined
            ? {
                items: {
                  create: input.items.map((item, idx) => ({
                    ...(item.id ? { id: item.id } : {}),
                    sortOrder: idx,
                    name: item.name,
                    defaultQty: item.defaultQty,
                    unit: item.unit,
                    step: item.step,
                  })),
                },
              }
            : {}),
          ...(input.assignedEmails !== undefined
            ? {
                assignments: {
                  create: input.assignedEmails.map((userEmail) => ({ userEmail })),
                },
              }
            : {}),
        },
        include: {
          items: { orderBy: { sortOrder: 'asc' } },
          assignments: { orderBy: { userEmail: 'asc' } },
        },
      });
    });
    return toAdminTemplate(updated);
  } catch (err) {
    mapPrismaUniqueError(err);
  }
}

export async function deleteAdminTemplate(id: string): Promise<void> {
  const existing = await prisma.personalTemplate.findUnique({ where: { id } });
  if (!existing) {
    throw new AppError(404, 'ไม่พบ Template ที่ต้องการลบ');
  }
  await prisma.personalTemplate.delete({ where: { id } });
}
