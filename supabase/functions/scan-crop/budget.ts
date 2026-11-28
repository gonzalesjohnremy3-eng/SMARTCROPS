/** How long a scan may spend on AI providers before the function must answer. */
export class Budget {
  // Below this there is no point starting another provider call.
  static readonly MIN_USEFUL_MS = 3_000;

  private readonly startedAt: number;

  constructor(
    private readonly totalMs: number,
    private readonly now: () => number = Date.now,
  ) {
    this.startedAt = now();
  }

  remainingMs(): number {
    return Math.max(0, this.totalMs - (this.now() - this.startedAt));
  }

  get exhausted(): boolean {
    return this.remainingMs() < Budget.MIN_USEFUL_MS;
  }

  /** The time one provider call may take: its own limit, or what is left. */
  attemptMs(limitMs: number): number {
    return Math.min(limitMs, this.remainingMs());
  }
}
