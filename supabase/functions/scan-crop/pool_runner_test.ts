import { ProviderKeyUnavailable } from './ai_errors.ts';
import { runKeyPool } from './pool_runner.ts';

function assertEqual(actual: unknown, expected: unknown, label: string) {
  if (actual !== expected) {
    throw new Error(`${label}: expected ${expected}, got ${actual}`);
  }
}

function fakePoolClient() {
  const calls: { table: string; values: Record<string, unknown>; id: unknown }[] = [];
  const client = {
    from(table: string) {
      let values: Record<string, unknown> = {};
      return {
        update(next: Record<string, unknown>) {
          values = next;
          return this;
        },
        eq(_column: string, value: unknown) {
          calls.push({ table, values, id: value });
          return Promise.resolve({ error: null });
        },
      };
    },
  };
  return { client, calls };
}

const deadOpenAIKey = {
  id: 'dead-openai',
  provider: 'OpenAI',
  api_key_encrypted: 'sk-test',
  current_usage_count: 1,
  daily_quota_limit: 100,
};

const busyGeminiKey = {
  id: 'busy-gemini',
  provider: 'Gemini',
  api_key_encrypted: 'aq-test',
  current_usage_count: 0,
  daily_quota_limit: 250,
};

Deno.test('out-of-credits key is deactivated while transient failures are not', async () => {
  const { client, calls } = fakePoolClient();

  const outcome = await runKeyPool(client, [deadOpenAIKey, busyGeminiKey], async (key) => {
    if (key.provider === 'OpenAI') {
      throw new ProviderKeyUnavailable('OpenAI account out of credits');
    }
    throw new Error('gemini 503: high demand');
  });

  assertEqual(outcome.result, null, 'result');
  assertEqual(outcome.usedKey, null, 'usedKey');
  assertEqual(outcome.attempts.length, 2, 'attempt count');
  assertEqual(outcome.attempts[0], 'OpenAI: OpenAI account out of credits', 'first attempt');
  assertEqual(outcome.attempts[1], 'Gemini: gemini 503: high demand', 'second attempt');
  assertEqual(calls.length, 1, 'deactivation count');
  assertEqual(calls[0].table, 'ai_keys_pool', 'table');
  assertEqual(calls[0].values.is_active, false, 'is_active');
  assertEqual(calls[0].id, 'dead-openai', 'deactivated key id');
});

Deno.test('a successful key is used and no key is deactivated', async () => {
  const { client, calls } = fakePoolClient();
  const diagnosis = {
    disease_detected: 'Leaf spot',
    confidence_score: 91,
    common_crop: 'Pechay',
    recommended_actions: ['Spray neem oil'],
  };

  const outcome = await runKeyPool(client, [deadOpenAIKey, busyGeminiKey], async (key) => {
    if (key.provider === 'Gemini') return diagnosis;
    throw new ProviderKeyUnavailable('OpenAI account out of credits');
  });

  assertEqual(outcome.result, diagnosis, 'result');
  assertEqual(outcome.usedKey?.id, 'busy-gemini', 'used key');
  assertEqual(calls.length, 1, 'deactivation count');
  assertEqual(calls[0].id, 'dead-openai', 'deactivated key id');
});

import { Budget } from './budget.ts';
import { KeyRateLimited, ModelUnavailable } from './ai_errors.ts';
import { orderKeys } from './pool_runner.ts';

const diagnosisResult = {
  disease_detected: 'Leaf spot',
  confidence_score: 91,
  common_crop: 'Pechay',
  recommended_actions: ['Spray neem oil'],
};

function key(id: string, provider: string, usage: number) {
  return { id, provider, api_key_encrypted: 'k', current_usage_count: usage, daily_quota_limit: 100 };
}

Deno.test('Gemini is tried before OpenAI even when OpenAI has been used less', () => {
  const ordered = orderKeys([key('o1', 'OpenAI', 0), key('g1', 'Gemini', 9)]);

  assertEqual(ordered.map((k) => k.id).join(','), 'g1,o1', 'order');
});

Deno.test('within a provider the least used key goes first', () => {
  const ordered = orderKeys([key('g2', 'Gemini', 5), key('g1', 'Gemini', 1)]);

  assertEqual(ordered.map((k) => k.id).join(','), 'g1,g2', 'order');
});

Deno.test('a model found overloaded is not tried again on the next key', async () => {
  const { client } = fakePoolClient();
  const triedWith: string[] = [];

  await runKeyPool(client, [key('g1', 'Gemini', 0), key('g2', 'Gemini', 0)], async (k, context) => {
    triedWith.push(`${k.id}:${[...context.skipModels].join('+')}`);
    throw new ModelUnavailable('gemini 503', 'gemini-3.6-flash');
  });

  assertEqual(triedWith.join(' '), 'g1: g2:gemini-3.6-flash', 'what each key was told to skip');
});

Deno.test('a key that is only rate limited stays active', async () => {
  const { client, calls } = fakePoolClient();

  await runKeyPool(client, [key('g1', 'Gemini', 0)], async () => {
    throw new KeyRateLimited('gemini 429');
  });

  assertEqual(calls.length, 0, 'deactivations');
});

Deno.test('a key the provider rejects is deactivated', async () => {
  const { client, calls } = fakePoolClient();

  await runKeyPool(client, [key('g1', 'Gemini', 0)], async () => {
    throw new ProviderKeyUnavailable('gemini 403');
  });

  assertEqual(calls[0].id, 'g1', 'deactivated key');
});

Deno.test('no further key is tried once the time budget is spent', async () => {
  const { client } = fakePoolClient();
  let now = 0;
  const budget = new Budget(30_000, () => now);
  let tried = 0;

  const outcome = await runKeyPool(
    client,
    [key('g1', 'Gemini', 0), key('g2', 'Gemini', 0), key('o1', 'OpenAI', 0)],
    async () => {
      tried++;
      now = 29_000;
      throw new Error('too slow');
    },
    { budget },
  );

  assertEqual(tried, 1, 'keys tried');
  assertEqual(outcome.attempts.at(-1), 'time budget spent', 'last note');
});

Deno.test('a later key can still win after an earlier one fails', async () => {
  const { client } = fakePoolClient();

  const outcome = await runKeyPool(client, [key('g1', 'Gemini', 0), key('o1', 'OpenAI', 0)], async (k) => {
    if (k.id === 'g1') throw new ModelUnavailable('gemini 503', 'gemini-3.6-flash');
    return diagnosisResult;
  });

  assertEqual(outcome.usedKey?.id, 'o1', 'used key');
});
