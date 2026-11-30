import { Budget } from './budget.ts';
import { KeyRateLimited, ModelUnavailable, ProviderKeyUnavailable } from './ai_errors.ts';
import {
  normalizeProvider,
  orderKeys,
  parsePreferredKeyIds,
  parseProviderOrder,
  runKeyPool,
} from './pool_runner.ts';

function assertEqual(actual: unknown, expected: unknown, label: string) {
  if (actual !== expected) {
    throw new Error(`${label}: expected ${expected}, got ${actual}`);
  }
}

const rejectedOpenAIKey = {
  id: 'rejected-openai',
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

const diagnosisResult = {
  disease_detected: 'Leaf spot',
  confidence_score: 91,
  common_crop: 'Pechay',
  recommended_actions: ['Spray neem oil'],
};

function key(id: string, provider: string, usage: number) {
  return { id, provider, api_key_encrypted: 'k', current_usage_count: usage, daily_quota_limit: 100 };
}

Deno.test('an unusable key is skipped while the next key still gets tried', async () => {
  const outcome = await runKeyPool([rejectedOpenAIKey, busyGeminiKey], async (key) => {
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
});

Deno.test('a rejected key is still available on the next scan', async () => {
  const diagnose = (): never => {
    throw new ProviderKeyUnavailable('gemini 403');
  };

  const first = await runKeyPool([key('g1', 'Gemini', 0)], diagnose);
  const second = await runKeyPool([key('g1', 'Gemini', 0)], diagnose);

  assertEqual(first.attempts.length, 1, 'first scan attempts');
  assertEqual(second.attempts.length, 1, 'second scan attempts');
});

Deno.test('a successful key is used after an earlier key fails', async () => {
  const outcome = await runKeyPool([rejectedOpenAIKey, busyGeminiKey], async (key) => {
    if (key.provider === 'Gemini') return diagnosisResult;
    throw new ProviderKeyUnavailable('OpenAI account out of credits');
  });

  assertEqual(outcome.result, diagnosisResult, 'result');
  assertEqual(outcome.usedKey?.id, 'busy-gemini', 'used key');
});

Deno.test('Gemini is tried before OpenAI even when OpenAI has been used less', () => {
  const ordered = orderKeys([key('o1', 'OpenAI', 0), key('g1', 'Gemini', 9)]);

  assertEqual(ordered.map((k) => k.id).join(','), 'g1,o1', 'order');
});

Deno.test('within a provider the least used key goes first', () => {
  const ordered = orderKeys([key('g2', 'Gemini', 5), key('g1', 'Gemini', 1)]);

  assertEqual(ordered.map((k) => k.id).join(','), 'g1,g2', 'order');
});

Deno.test('a model found overloaded is not tried again on the next key', async () => {
  const triedWith: string[] = [];

  await runKeyPool([key('g1', 'Gemini', 0), key('g2', 'Gemini', 0)], async (k, context) => {
    triedWith.push(`${k.id}:${[...context.skipModels].join('+')}`);
    throw new ModelUnavailable('gemini 503', 'gemini-3.6-flash');
  });

  assertEqual(triedWith.join(' '), 'g1: g2:gemini-3.6-flash', 'what each key was told to skip');
});

Deno.test('a key that is only rate limited stays available', async () => {
  const outcome = await runKeyPool([key('g1', 'Gemini', 0)], async () => {
    throw new KeyRateLimited('gemini 429');
  });

  assertEqual(outcome.attempts.length, 1, 'attempts');
});

Deno.test('no further key is tried once the time budget is spent', async () => {
  let now = 0;
  const budget = new Budget(30_000, () => now);
  let tried = 0;

  const outcome = await runKeyPool(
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
  const outcome = await runKeyPool([key('g1', 'Gemini', 0), key('o1', 'OpenAI', 0)], async (k) => {
    if (k.id === 'g1') throw new ModelUnavailable('gemini 503', 'gemini-3.6-flash');
    return diagnosisResult;
  });

  assertEqual(outcome.usedKey?.id, 'o1', 'used key');
});

Deno.test('Pl@ntNet is a fallback after Gemini and OpenAI by default', () => {
  const ordered = orderKeys([
    key('p1', 'Pl@ntNet', 0),
    key('o1', 'OpenAI', 9),
    key('g1', 'Gemini', 9),
  ]);

  assertEqual(ordered.map((k) => k.id).join(','), 'g1,o1,p1', 'order');
});

Deno.test('a configured provider order puts Pl@ntNet first when requested', () => {
  const order = parseProviderOrder('Pl@ntNet, Gemini, OpenAI');
  const ordered = orderKeys([key('g1', 'Gemini', 0), key('p1', 'Pl@ntNet', 9)], order);

  assertEqual(normalizeProvider('Pl@ntNet'), 'plantnet', 'normalized provider');
  assertEqual(ordered.map((k) => k.id).join(','), 'p1,g1', 'order');
});

Deno.test('an empty provider order falls back to the default', () => {
  const order = parseProviderOrder('  ');

  assertEqual(order.join(','), 'gemini,google,openai,plantnet', 'order');
});

Deno.test('preferred key ids are tried first in the configured order', () => {
  const preferred = parsePreferredKeyIds(' 3d0022f1-test , aff95e21-test ');
  const ordered = orderKeys(
    [
      key('g1', 'Gemini', 0),
      key('aff95e21-test', 'Pl@ntNet', 0),
      key('3d0022f1-test', 'OpenAI', 9),
    ],
    undefined,
    preferred,
  );

  assertEqual(preferred.join(','), '3d0022f1-test,aff95e21-test', 'parsed ids');
  assertEqual(ordered.map((k) => k.id).join(','), '3d0022f1-test,aff95e21-test,g1', 'order');
});

Deno.test('keys outside the preferred list keep the normal provider order', () => {
  const ordered = orderKeys(
    [key('p1', 'Pl@ntNet', 0), key('g1', 'Gemini', 9), key('o1', 'OpenAI', 0)],
    undefined,
    ['p1'],
  );

  assertEqual(ordered.map((k) => k.id).join(','), 'p1,g1,o1', 'order');
});
