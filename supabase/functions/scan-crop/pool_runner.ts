import { Budget } from './budget.ts';
import { KeyRateLimited, ModelUnavailable, ProviderKeyUnavailable } from './ai_errors.ts';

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

interface PoolClient {
  from(table: string): any;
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

// Gemini is the primary provider and OpenAI the fallback, whatever their usage.
const PROVIDER_ORDER = ['gemini', 'google', 'openai'];

function providerRank(provider: string): number {
  const rank = PROVIDER_ORDER.indexOf((provider ?? '').toLowerCase());
  return rank === -1 ? PROVIDER_ORDER.length : rank;
}

/** Primary provider first, then the least used key within each provider. */
export function orderKeys(keys: PoolKey[]): PoolKey[] {
  return [...keys].sort((a, b) =>
    providerRank(a.provider) - providerRank(b.provider) ||
    a.current_usage_count - b.current_usage_count
  );
}

export async function runKeyPool(
  client: PoolClient,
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
      // Throttled keys are fine; only a key the provider rejects is turned off.
      if (err instanceof KeyRateLimited) continue;
      if (err instanceof ProviderKeyUnavailable) {
        const { error } = await client
          .from('ai_keys_pool')
          .update({ is_active: false, updated_at: new Date().toISOString() })
          .eq('id', key.id);
        if (error) {
          attempts.push(`${key.provider}: could not disable key ${key.id}: ${error.message}`);
        }
      }
    }
  }
  return { result: null, usedKey: null, attempts };
}
