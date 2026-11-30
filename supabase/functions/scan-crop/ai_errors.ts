export type FailureKind = 'key_invalid' | 'rate_limited' | 'transient' | 'other';

export interface ProviderFailure {
  kind: FailureKind;
  shouldDeactivate: boolean;
  message: string;
}

/** The key cannot be used again (invalid, revoked, out of credits): turn it off. */
export class ProviderKeyUnavailable extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'ProviderKeyUnavailable';
  }
}

/** The key is fine but throttled: skip it for this request, leave it active. */
export class KeyRateLimited extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'KeyRateLimited';
  }
}

/**
 * The model is overloaded or too slow. That is about the model, not the key, so
 * trying the same model on another key only repeats the wait.
 */
export class ModelUnavailable extends Error {
  constructor(message: string, readonly model: string) {
    super(message);
    this.name = 'ModelUnavailable';
  }
}

function readError(body: string): { type: string; code: string; status: string; detail: string } {
  try {
    const error = JSON.parse(body)?.error ?? {};
    return {
      type: error.type ?? '',
      code: String(error.code ?? ''),
      status: error.status ?? '',
      detail: error.message ?? '',
    };
  } catch {
    return { type: '', code: '', status: '', detail: body };
  }
}

export function classifyOpenAIError(status: number, body: string): ProviderFailure {
  const { type, code, detail } = readError(body);
  const message = `openai ${status}: ${(detail || body).slice(0, 200)}`;

  if (status === 429 && (type === 'insufficient_quota' || code === 'insufficient_quota')) {
    return { kind: 'key_invalid', shouldDeactivate: true, message: 'OpenAI account out of credits' };
  }
  if (status === 401 || code === 'invalid_api_key') {
    return { kind: 'key_invalid', shouldDeactivate: true, message };
  }
  if (status === 429) return { kind: 'rate_limited', shouldDeactivate: false, message };
  if (status >= 500) return { kind: 'transient', shouldDeactivate: false, message };
  return { kind: 'other', shouldDeactivate: false, message };
}

export function classifyGeminiError(status: number, body: string): ProviderFailure {
  const { status: apiStatus, detail } = readError(body);
  const message = `gemini ${status}: ${(detail || body).slice(0, 200)}`;

  if (status === 401 || status === 403 || /API key not valid|API_KEY_INVALID/i.test(body)) {
    return { kind: 'key_invalid', shouldDeactivate: true, message };
  }
  if (status === 429 || apiStatus === 'RESOURCE_EXHAUSTED') {
    return { kind: 'rate_limited', shouldDeactivate: false, message };
  }
  if (status >= 500) return { kind: 'transient', shouldDeactivate: false, message };
  return { kind: 'other', shouldDeactivate: false, message };
}

export function classifyPlantNetError(status: number, body: string): ProviderFailure {
  const { detail } = readError(body);
  const message = `plantnet ${status}: ${(detail || body).slice(0, 200)}`;

  if (status === 401 || status === 403 || /api.?key|unauthorized|forbidden/i.test(body)) {
    return { kind: 'key_invalid', shouldDeactivate: true, message };
  }
  if (status === 429) return { kind: 'rate_limited', shouldDeactivate: false, message };
  if (status >= 500) return { kind: 'transient', shouldDeactivate: false, message };
  return { kind: 'other', shouldDeactivate: false, message };
}

/** A fetch that hit its time limit: the model was too slow to answer. */
export function isTimeout(error: unknown): boolean {
  return error instanceof DOMException &&
    (error.name === 'TimeoutError' || error.name === 'AbortError');
}

export function toProviderError(failure: ProviderFailure, model: string): Error {
  switch (failure.kind) {
    case 'key_invalid':
      return new ProviderKeyUnavailable(failure.message);
    case 'rate_limited':
      return new KeyRateLimited(failure.message);
    case 'transient':
      return new ModelUnavailable(failure.message, model);
    default:
      return new Error(failure.message);
  }
}
