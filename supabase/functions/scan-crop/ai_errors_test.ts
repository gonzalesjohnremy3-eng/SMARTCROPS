import { classifyOpenAIError } from './ai_errors.ts';

function assertEqual(actual: unknown, expected: unknown, label: string) {
  if (actual !== expected) {
    throw new Error(`${label}: expected ${expected}, got ${actual}`);
  }
}

Deno.test('insufficient quota marks the key dead with a clean message', () => {
  const body = JSON.stringify({
    error: {
      message: 'You have no credits remaining. Add credits to continue using the API.',
      type: 'insufficient_quota',
    },
  });

  const failure = classifyOpenAIError(429, body);

  assertEqual(failure.shouldDeactivate, true, 'shouldDeactivate');
  assertEqual(failure.message, 'OpenAI account out of credits', 'message');
});

Deno.test('transient rate limit does not deactivate the key', () => {
  const body = JSON.stringify({
    error: { message: 'Rate limit reached', type: 'rate_limit_exceeded' },
  });

  const failure = classifyOpenAIError(429, body);

  assertEqual(failure.shouldDeactivate, false, 'shouldDeactivate');
  assertEqual(failure.message, 'openai 429: Rate limit reached', 'message');
});

Deno.test('non-JSON error body stays visible and does not deactivate', () => {
  const failure = classifyOpenAIError(500, 'upstream exploded');

  assertEqual(failure.shouldDeactivate, false, 'shouldDeactivate');
  assertEqual(failure.message, 'openai 500: upstream exploded', 'message');
});

import {
  classifyGeminiError,
  KeyRateLimited,
  ModelUnavailable,
  ProviderKeyUnavailable,
  toProviderError,
} from './ai_errors.ts';

Deno.test('a 503 high demand is the model, not the key', () => {
  const failure = classifyGeminiError(503, '{"error":{"message":"This model is currently experiencing high demand"}}');

  assertEqual(failure.kind, 'transient', 'kind');
});

Deno.test('an invalid Gemini key is unusable', () => {
  const failure = classifyGeminiError(400, '{"error":{"message":"API key not valid. Please pass a valid API key.","status":"INVALID_ARGUMENT"}}');

  assertEqual(failure.kind, 'key_invalid', 'kind');
});

Deno.test('a Gemini 403 is an unusable key', () => {
  assertEqual(classifyGeminiError(403, '{"error":{"status":"PERMISSION_DENIED"}}').kind, 'key_invalid', 'kind');
});

Deno.test('a Gemini 429 is a rate limit, not a dead key', () => {
  assertEqual(classifyGeminiError(429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}').kind, 'rate_limited', 'kind');
});

Deno.test('any other Gemini failure is just an error', () => {
  assertEqual(classifyGeminiError(400, '{"error":{"message":"Bad image"}}').kind, 'other', 'kind');
});

Deno.test('an invalid OpenAI key is unusable', () => {
  assertEqual(classifyOpenAIError(401, '{"error":{"code":"invalid_api_key"}}').kind, 'key_invalid', 'kind');
});

Deno.test('an OpenAI rate limit is not a dead key', () => {
  assertEqual(classifyOpenAIError(429, '{"error":{"type":"requests","code":"rate_limit_exceeded"}}').kind, 'rate_limited', 'kind');
});

Deno.test('an OpenAI server error is transient', () => {
  assertEqual(classifyOpenAIError(503, 'overloaded').kind, 'transient', 'kind');
});

Deno.test('out of credits stays a reason to deactivate the key', () => {
  const failure = classifyOpenAIError(429, '{"error":{"type":"insufficient_quota"}}');

  assertEqual(failure.shouldDeactivate, true, 'shouldDeactivate');
});

Deno.test('a transient failure becomes an error naming the model that is overloaded', () => {
  const error = toProviderError({ kind: 'transient', shouldDeactivate: false, message: 'busy' }, 'gemini-3.6-flash');

  assertEqual(error instanceof ModelUnavailable && error.model, 'gemini-3.6-flash', 'model');
});

Deno.test('a dead key becomes the error that deactivates it', () => {
  const error = toProviderError({ kind: 'key_invalid', shouldDeactivate: true, message: 'bad key' }, 'm');

  assertEqual(error instanceof ProviderKeyUnavailable, true, 'type');
});

Deno.test('a rate limit becomes the error that skips the key without deactivating it', () => {
  const error = toProviderError({ kind: 'rate_limited', shouldDeactivate: false, message: 'slow down' }, 'm');

  assertEqual(error instanceof KeyRateLimited, true, 'type');
});
