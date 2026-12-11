/**
 * Last-Write-Wins conflict check for offline-first delta sync.
 * Accepts incoming record if none exists yet or if incoming is newer/equal.
 */
export function shouldAcceptIncoming(
  existingUpdatedAt: Date | null | undefined,
  incomingUpdatedAt: Date,
): boolean {
  if (!existingUpdatedAt) return true;
  return incomingUpdatedAt.getTime() >= existingUpdatedAt.getTime();
}

export function isClosedStatus(status: string): boolean {
  return status === 'completed' || status === 'cancelled';
}
