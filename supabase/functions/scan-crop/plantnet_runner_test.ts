import {
  KeyRateLimited,
  ModelUnavailable,
  ProviderKeyUnavailable,
} from './ai_errors.ts';
import { diagnoseWithPlantNet, normalizePlantNetResult, PLANTNET_MODEL } from './plantnet_runner.ts';

function assertEqual(actual: unknown, expected: unknown, label: string) {
  if (actual !== expected) {
    throw new Error(`${label}: expected ${expected}, got ${actual}`);
  }
}

const identification = {
  bestMatch: 'Ajuga genevensis L.',
  results: [{
    score: 0.90734,
    species: {
      scientificNameWithoutAuthor: 'Ajuga genevensis',
      scientificName: 'Ajuga genevensis L.',
      commonNames: ['Blue bugleweed', 'Blue bugle'],
    },
  }],
  remainingIdentificationRequests: 99,
};

function deps(response: Response, overrides: Record<string, unknown> = {}) {
  const calls: { url: URL; init: RequestInit | undefined }[] = [];
  const fetcher = (url: string | URL, init?: RequestInit) => {
    calls.push({ url: new URL(url.toString()), init });
    return Promise.resolve(response);
  };
  return {
    calls,
    deps: {
      apiKey: 'test-plantnet-key',
      imageUrl: 'https://example.test/scan.jpg',
      cropName: 'Pechay',
      timeoutMs: 12_000,
      download: () => Promise.resolve({ base64: btoa('image-bytes'), mimeType: 'image/jpeg' }),
      fetcher,
      ...overrides,
    },
  };
}

Deno.test('Pl@ntNet identification is mapped into a scan diagnosis', async () => {
  const { deps: run, calls } = deps(
    new Response(JSON.stringify(identification), { status: 200 }),
  );

  const result = await diagnoseWithPlantNet(run);
  const url = calls[0].url;

  assertEqual(result.disease_detected, 'Unidentified', 'disease');
  assertEqual(result.confidence_score, 91, 'confidence');
  assertEqual(result.common_crop, 'Blue bugleweed', 'crop');
  assertEqual(result.recommended_actions.length, 1, 'actions');
  assertEqual(url.origin + url.pathname, 'https://my-api.plantnet.org/v2/identify/all', 'endpoint');
  assertEqual(url.searchParams.get('api-key'), 'test-plantnet-key', 'api key');
  assertEqual(url.searchParams.get('nb-results'), '1', 'result count');
  assertEqual(calls[0].init?.method, 'POST', 'method');

  const form = calls[0].init?.body as FormData;
  assertEqual(form.get('organs'), 'auto', 'organs');
  assertEqual((form.get('images') as Blob).type, 'image/jpeg', 'image mime');
});

Deno.test('a rejected Pl@ntNet key is reported as unusable', async () => {
  const { deps: run } = deps(new Response('{"error":"Invalid API key"}', { status: 401 }));

  let error: unknown;
  try {
    await diagnoseWithPlantNet(run);
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof ProviderKeyUnavailable, true, 'error type');
});

Deno.test('a Pl@ntNet daily quota error keeps the key active', async () => {
  const { deps: run } = deps(new Response('quota exceeded', { status: 429 }));

  let error: unknown;
  try {
    await diagnoseWithPlantNet(run);
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof KeyRateLimited, true, 'error type');
});

Deno.test('a Pl@ntNet server error is a model failure', async () => {
  const { deps: run } = deps(new Response('overloaded', { status: 503 }));

  let error: unknown;
  try {
    await diagnoseWithPlantNet(run);
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof ModelUnavailable, true, 'error type');
  assertEqual(error instanceof ModelUnavailable ? error.model : '', PLANTNET_MODEL, 'model');
});

Deno.test('a non-plant photo is an ordinary failure that does not kill the key', async () => {
  const { deps: run } = deps(new Response('Species not found', { status: 404 }));

  let error: unknown;
  try {
    await diagnoseWithPlantNet(run);
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof ProviderKeyUnavailable, false, 'not a dead key');
  assertEqual(error instanceof KeyRateLimited, false, 'not rate limited');
  assertEqual(error instanceof Error ? error.message : '', 'plantnet 404: Species not found', 'message');
});

Deno.test('a model already marked unavailable is not called again', async () => {
  const { deps: run, calls } = deps(
    new Response(JSON.stringify(identification), { status: 200 }),
    { skipModels: new Set([PLANTNET_MODEL]) },
  );

  let error: unknown;
  try {
    await diagnoseWithPlantNet(run);
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof ModelUnavailable, true, 'error type');
  assertEqual(calls.length, 0, 'requests made');
});

Deno.test('an unsupported image type fails before calling Pl@ntNet', async () => {
  const { deps: run, calls } = deps(
    new Response(JSON.stringify(identification), { status: 200 }),
    {
      download: () => Promise.resolve({ base64: btoa('image-bytes'), mimeType: 'image/heic' }),
    },
  );

  let error: unknown;
  try {
    await diagnoseWithPlantNet(run);
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof Error && error.message.includes('image/heic'), true, 'error message');
  assertEqual(calls.length, 0, 'requests made');
});

Deno.test('a result without a species fails instead of inventing a crop', () => {
  let error: unknown;
  try {
    normalizePlantNetResult({ results: [] }, 'Pechay');
  } catch (caught) {
    error = caught;
  }

  assertEqual(error instanceof Error, true, 'error type');
});
