import {
  classifyPlantNetError,
  isTimeout,
  ModelUnavailable,
  toProviderError,
} from './ai_errors.ts';
import { DiagnosisResult } from './pool_runner.ts';

export const PLANTNET_MODEL = 'plantnet-identify';

type FetchLike = (input: string | URL, init?: RequestInit) => Promise<Response>;

export interface PlantNetRunDeps {
  apiKey: string;
  imageUrl: string;
  cropName: string;
  project?: string;
  timeoutMs: number;
  download: () => Promise<{ base64: string; mimeType: string }>;
  fetcher?: FetchLike;
  skipModels?: Set<string>;
}

function base64ToBytes(base64: string): Uint8Array<ArrayBuffer> {
  const binary = atob(base64);
  const bytes = new Uint8Array(new ArrayBuffer(binary.length));
  for (let index = 0; index < binary.length; index++) {
    bytes[index] = binary.charCodeAt(index);
  }
  return bytes;
}

export function normalizePlantNetResult(json: any, cropName: string): DiagnosisResult {
  const candidates = Array.isArray(json?.results) ? json.results : [];
  const top = candidates.find(
    (entry: any) => Number(entry?.score) > 0 && entry?.species,
  ) ?? candidates[0];
  const species = top?.species;
  if (!species) {
    throw new Error('plantnet returned no species');
  }

  const commonName = Array.isArray(species.commonNames)
    ? species.commonNames.find((name: unknown) => typeof name === 'string' && name.length > 0)
    : undefined;
  const name = commonName ?? species.scientificNameWithoutAuthor ??
    species.scientificName ?? json?.bestMatch ?? cropName ?? 'Unknown';
  const rawScore = Number(top?.score);
  const confidence = Number.isFinite(rawScore)
    ? Math.round(Math.max(0, Math.min(1, rawScore)) * 100)
    : 0;

  return {
    disease_detected: 'Unidentified',
    confidence_score: confidence,
    common_crop: name,
    recommended_actions: [
      `Pl@ntNet identified this crop as ${name}. Disease symptoms were not assessed.`,
    ],
  };
}

export async function diagnoseWithPlantNet(deps: PlantNetRunDeps): Promise<DiagnosisResult> {
  if (deps.skipModels?.has(PLANTNET_MODEL)) {
    throw new ModelUnavailable('Pl@ntNet already failed during this scan', PLANTNET_MODEL);
  }

  let response: Response;
  try {
    const { base64, mimeType } = await deps.download();
    if (mimeType !== 'image/jpeg' && mimeType !== 'image/png') {
      throw new Error(`plantnet cannot read ${mimeType} images`);
    }
    const form = new FormData();
    form.append('organs', 'auto');
    form.append('images', new Blob([base64ToBytes(base64)], { type: mimeType }), 'scan.jpg');

    const url = new URL(`https://my-api.plantnet.org/v2/identify/${encodeURIComponent(deps.project ?? 'all')}`);
    url.searchParams.set('api-key', deps.apiKey);
    url.searchParams.set('lang', 'en');
    url.searchParams.set('nb-results', '1');

    response = await (deps.fetcher ?? fetch)(url, {
      method: 'POST',
      body: form,
      signal: AbortSignal.timeout(deps.timeoutMs),
    });
  } catch (error) {
    if (isTimeout(error)) throw new ModelUnavailable('Pl@ntNet timed out', PLANTNET_MODEL);
    throw error;
  }

  const body = await response.text();
  if (!response.ok) {
    throw toProviderError(classifyPlantNetError(response.status, body), PLANTNET_MODEL);
  }

  let json: any;
  try {
    json = JSON.parse(body);
  } catch {
    throw new Error('plantnet returned invalid JSON');
  }
  return normalizePlantNetResult(json, deps.cropName);
}
