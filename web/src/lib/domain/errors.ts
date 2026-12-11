export class AppError extends Error {
  constructor(
    public readonly statusCode: number,
    message: string,
  ) {
    super(message);
    this.name = 'AppError';
  }
}

export function toErrorResponse(err: unknown): { status: number; message: string } {
  if (err instanceof AppError) {
    return { status: err.statusCode, message: err.message };
  }
  if (err instanceof Error) {
    return { status: 500, message: 'เกิดข้อผิดพลาดภายในเซิร์ฟเวอร์' };
  }
  return { status: 500, message: 'เกิดข้อผิดพลาดที่ไม่ทราบสาเหตุ' };
}
