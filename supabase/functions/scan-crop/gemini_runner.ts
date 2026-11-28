import { Budget } from './budget.ts';
import { KeyRateLimited, ModelUnavailable, ProviderKeyUnavailable } from './ai_errors.ts';
import { DiagnosisResult } from './pool_runner.ts';

// gemini-3.6-flash is the model that has been answering; 3.8 has been refusing
// with "high demand", so it only gets a turn after 3.6.
export const GEMINI_MODELS = ['gemini-3.6-flash', 'gemini-3.8-flash'];

export interface GeminiRunDeps {
  apiKey: string;
  imageUrl: string;
  cropName: string;
  download: (url: string) => Promise<{ base64: string; mimeType: string }>;
  callModel: (model: string, base64: string, mimeType: string) => Promise<DiagnosisResult>;
  record: (model: string, status: 'success' | 'error', error?: string) => Promise<void>;
  models?: string[];
  /** Models already known to be overloaded in this scan; updated as more are found. */
  skipModels?: Set<string>;
  budget?: Budget;
}

export async function runGeminiModels(deps: GeminiRunDeps): Promise<DiagnosisResult> {
  const candidates = (deps.models ?? GEMINI_MODELS).filter((model) => !deps.skipModels?.has(model));
  if (candidates.length === 0) {
    throw new Error('every Gemini model is overloaded right now');
  }

  const { base64, mimeType } = await deps.download(deps.imageUrl);
  const attempts: string[] = [];
  for (const model of candidates) {
    if (deps.budget?.exhausted) {
      attempts.push('time budget spent');
      break;
    }
    try {
      const result = await deps.callModel(model, base64, mimeType);
      await deps.record(model, 'success');
      return result;
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      attempts.push(`${model}: ${message}`);
      await deps.record(model, 'error', message);
      // A problem with the key, not the model: the other model would fail too.
      if (err instanceof ProviderKeyUnavailable || err instanceof KeyRateLimited) throw err;
      if (err instanceof ModelUnavailable) deps.skipModels?.add(model);
    }
  }
  throw new Error(attempts.join('; '));
}
