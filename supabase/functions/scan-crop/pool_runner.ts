import { Budget } from './budget.ts';
import { ModelUnavailable } from './ai_errors.ts';

export interface DiagnosisResult {
  disease_detected: string;
  confidence_score: number;
  common_crop: string;
  recommended_actions: string[];
}

export interface PoolKey {
  id: string;
  provider: string;
  api_key_encrypted: string;
  current_usage_count: number;
  daily_quota_limit: number;
}

export interface PoolOutcome {
  result: DiagnosisResult | null;
  usedKey: PoolKey | null;
  attempts: string[];
}

/** What one scan has learned so far, shared by every key it tries. */
export interface AttemptContext {
  /** Models already seen overloaded or timing out during this scan. */
  skipModels: Set<string>;
  budget?: Budget;
}

export const DEFAULT_PROVIDER_ORDER = ['gemini', 'google', 'openai', 'plantnet'];

export function normalizeProvider(provider: string): string {
  const value = (provider ?? '').toLowerCase().replace(/[^a-z0-9]/g, '');
  return value === 'plntnet' ? 'plantnet' : value;
}

export function parseProviderOrder(raw: string | undefined): string[] {
  const order = (raw ?? '')
    .split(',')
    .map((value) => normalizeProvider(value))
    .filter((value) => value.length > 0);
  return order.length > 0 ? order : DEFAULT_PROVIDER_ORDER;
}

export function parsePreferredKeyIds(raw: string | undefined): string[] {
  return (raw ?? '')
    .split(',')
    .map((value) => value.trim())
    .filter((value) => value.length > 0);
}

function providerRank(provider: string, order: readonly string[]): number {
  const rank = order.indexOf(normalizeProvider(provider));
  return rank === -1 ? order.length : rank;
}

/** Preferred key ids first, then primary provider and the least used key. */
export function orderKeys(
  keys: PoolKey[],
  order: readonly string[] = DEFAULT_PROVIDER_ORDER,
  preferredIds: readonly string[] = [],
): PoolKey[] {
  const preferredRank = new Map(preferredIds.map((id, index) => [id, index]));
  return [...keys].sort((a, b) => {
    const aPreferred = preferredRank.get(a.id);
    const bPreferred = preferredRank.get(b.id);
    if (aPreferred !== undefined || bPreferred !== undefined) {
      if (aPreferred === undefined) return 1;
      if (bPreferred === undefined) return -1;
      return aPreferred - bPreferred;
    }
    return providerRank(a.provider, order) - providerRank(b.provider, order) ||
      a.current_usage_count - b.current_usage_count;
  });
}

export async function runKeyPool(
  keys: PoolKey[],
  diagnose: (key: PoolKey, context: AttemptContext) => Promise<DiagnosisResult>,
  options: { budget?: Budget } = {},
): Promise<PoolOutcome> {
  const attempts: string[] = [];
  const context: AttemptContext = { skipModels: new Set(), budget: options.budget };

  for (const key of keys) {
    if (options.budget?.exhausted) {
      attempts.push('time budget spent');
      break;
    }
    try {
      const result = await diagnose(key, context);
      return { result, usedKey: key, attempts };
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      attempts.push(`${key.provider}: ${message}`);
      if (err instanceof ModelUnavailable) context.skipModels.add(err.model);
    }
  }
  return { result: null, usedKey: null, attempts };
}
