import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.3";
import { authorizeScanRequest, buildCorsHeaders, validateScanImageUrl } from './auth.ts';
import {
  classifyGeminiError,
  classifyOpenAIError,
  isTimeout,
  ModelUnavailable,
  toProviderError,
} from './ai_errors.ts';
import { Budget } from './budget.ts';
import { runGeminiModels } from './gemini_runner.ts';
import { diagnoseWithPlantNet, PLANTNET_MODEL } from './plantnet_runner.ts';
import {
  AttemptContext,
  DiagnosisResult,
  normalizeProvider,
  orderKeys,
  parsePreferredKeyIds,
  parseProviderOrder,
  PoolKey,
  runKeyPool,
} from './pool_runner.ts';

const allowedOrigins = (Deno.env.get('ALLOWED_ORIGINS') ?? '')
  .split(',')
  .map((value) => value.trim())
  .filter((value) => value.length > 0);

function corsFor(req: Request): Record<string, string> {
  return buildCorsHeaders(req.headers.get('origin'), allowedOrigins);
}

const OPENAI_MODEL = Deno.env.get('OPENAI_MODEL') ?? 'gpt-4o';
const PLANTNET_PROJECT = Deno.env.get('PLANTNET_PROJECT') ?? 'all';
const SCAN_PROVIDER_ORDER = parseProviderOrder(Deno.env.get('SCAN_PROVIDER_ORDER'));
const SCAN_PREFERRED_KEY_IDS = parsePreferredKeyIds(Deno.env.get('SCAN_PREFERRED_KEY_IDS'));
// One scan may spend at most AI_TOTAL_BUDGET_MS on providers. The app waits
// longer than this, so it always receives the function's own answer and never
// gives up while a scan is still being saved.
const AI_TOTAL_BUDGET_MS = 35_000;
const AI_ATTEMPT_MS = 12_000;
const IMAGE_DOWNLOAD_MS = 10_000;

function parseDiagnosisJson(raw: string, cropName: string): DiagnosisResult {
  const parsed = JSON.parse(raw);
  return {
    disease_detected: parsed.disease_detected ?? 'Unidentified',
    confidence_score: Number(parsed.confidence_score ?? 0),
    common_crop: parsed.common_crop ?? cropName ?? 'Unknown',
    recommended_actions: Array.isArray(parsed.recommended_actions)
      ? parsed.recommended_actions
      : [],
  };
}

const SYSTEM_PROMPT =
  'You are an expert agricultural plant pathologist. Analyze the crop image and return JSON with keys: ' +
  'disease_detected (string), confidence_score (number 0-100), common_crop (string), recommended_actions (array of strings).';

async function downloadImage(imageUrl: string): Promise<{ base64: string; mimeType: string }> {
  const imageResponse = await fetch(imageUrl, { signal: AbortSignal.timeout(IMAGE_DOWNLOAD_MS) });
  if (!imageResponse.ok) {
    throw new Error(`image fetch failed: ${imageResponse.status}`);
  }
  const mimeType = imageResponse.headers.get('content-type') ?? 'image/jpeg';
  const buffer = await imageResponse.arrayBuffer();
  const bytes = new Uint8Array(buffer);
  let binary = '';
  const CHUNK = 0x8000;
  for (let i = 0; i < bytes.length; i += CHUNK) {
    binary += String.fromCharCode(...bytes.subarray(i, i + CHUNK));
  }
  return { base64: btoa(binary), mimeType };
}

async function callGeminiModel(
  apiKey: string,
  model: string,
  base64: string,
  mimeType: string,
  cropName: string,
  timeoutMs: number,
): Promise<DiagnosisResult> {
  let response: Response;
  try {
    response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: 'POST',
        signal: AbortSignal.timeout(timeoutMs),
        // The key goes in a header so it never lands in a logged URL.
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': apiKey },
        body: JSON.stringify({
          contents: [{
            parts: [
              { text: `${SYSTEM_PROMPT}\nExpected crop type: ${cropName || 'Unknown'}` },
              { inline_data: { mime_type: mimeType, data: base64 } },
            ],
          }],
          generationConfig: { responseMimeType: 'application/json', temperature: 0.2 },
        }),
      },
    );
  } catch (error) {
    if (isTimeout(error)) throw new ModelUnavailable(`${model} timed out`, model);
    throw error;
  }
  if (!response.ok) {
    const body = await response.text();
    throw toProviderError(classifyGeminiError(response.status, body), model);
  }
  const json = await response.json();
  const text = json?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) {
    throw new Error('gemini returned no text');
  }
  return parseDiagnosisJson(text, cropName);
}

async function recordAttempt(
  supabaseClient: any,
  userId: string,
  keyId: string,
  provider: 'Gemini' | 'OpenAI' | 'Pl@ntNet',
  model: string,
  status: 'success' | 'error',
  error?: string,
): Promise<void> {
  const { error: insertError } = await supabaseClient
    .from('ai_model_attempts')
    .insert({
      user_id: userId,
      key_id: keyId,
      provider,
      model,
      status,
      error: error ? error.slice(0, 500) : null,
    });
  if (insertError) {
    console.error(`Failed to record ${provider} attempt for ${model}: ${insertError.message}`);
  }
}

async function diagnoseWithOpenAI(
  apiKey: string,
  imageUrl: string,
  cropName: string,
  timeoutMs: number,
): Promise<DiagnosisResult> {
  let response: Response;
  try {
    response = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    signal: AbortSignal.timeout(timeoutMs),
    headers: {
      'Authorization': `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: OPENAI_MODEL,
      messages: [
        { role: 'system', content: SYSTEM_PROMPT },
        {
          role: 'user',
          content: [
            { type: 'text', text: `Analyze this crop image. Expected crop type: ${cropName || 'Unknown'}` },
            { type: 'image_url', image_url: { url: imageUrl } },
          ],
        },
      ],
      response_format: { type: 'json_object' },
    }),
    });
  } catch (error) {
    if (isTimeout(error)) throw new ModelUnavailable(`${OPENAI_MODEL} timed out`, OPENAI_MODEL);
    throw error;
  }
  if (!response.ok) {
    throw toProviderError(
      classifyOpenAIError(response.status, await response.text()),
      OPENAI_MODEL,
    );
  }
  const json = await response.json();
  const text = json?.choices?.[0]?.message?.content;
  if (!text) {
    throw new Error('openai returned no content');
  }
  return parseDiagnosisJson(text, cropName);
}

async function diagnoseWithKey(
  key: PoolKey,
  imageUrl: string,
  cropName: string,
  attempt: AttemptContext,
  context: { userId: string; supabaseClient: any; download: () => ReturnType<typeof downloadImage> },
): Promise<DiagnosisResult> {
  const normalized = normalizeProvider(key.provider);
  const budget = attempt.budget ?? new Budget(AI_ATTEMPT_MS);
  if (normalized === 'gemini' || normalized === 'google') {
    return runGeminiModels({
      apiKey: key.api_key_encrypted,
      imageUrl,
      cropName,
      download: context.download,
      callModel: (model, base64, mimeType) =>
        callGeminiModel(
          key.api_key_encrypted,
          model,
          base64,
          mimeType,
          cropName,
          budget.attemptMs(AI_ATTEMPT_MS),
        ),
      record: (model, status, error) =>
        recordAttempt(context.supabaseClient, context.userId, key.id, 'Gemini', model, status, error),
      skipModels: attempt.skipModels,
      budget: attempt.budget,
    });
  }
  if (normalized === 'openai') {
    if (attempt.skipModels.has(OPENAI_MODEL)) {
      throw new ModelUnavailable('OpenAI model already failed during this scan', OPENAI_MODEL);
    }
    try {
      const result = await diagnoseWithOpenAI(
        key.api_key_encrypted,
        imageUrl,
        cropName,
        budget.attemptMs(AI_ATTEMPT_MS),
      );
      await recordAttempt(context.supabaseClient, context.userId, key.id, 'OpenAI', OPENAI_MODEL, 'success');
      return result;
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      await recordAttempt(context.supabaseClient, context.userId, key.id, 'OpenAI', OPENAI_MODEL, 'error', message);
      throw err;
    }
  }
  if (normalized === 'plantnet') {
    if (attempt.skipModels.has(PLANTNET_MODEL)) {
      throw new ModelUnavailable('Pl@ntNet already failed during this scan', PLANTNET_MODEL);
    }
    try {
      const result = await diagnoseWithPlantNet({
        apiKey: key.api_key_encrypted,
        imageUrl,
        cropName,
        project: PLANTNET_PROJECT,
        timeoutMs: budget.attemptMs(AI_ATTEMPT_MS),
        download: context.download,
        skipModels: attempt.skipModels,
      });
      await recordAttempt(context.supabaseClient, context.userId, key.id, 'Pl@ntNet', PLANTNET_MODEL, 'success');
      return result;
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      await recordAttempt(context.supabaseClient, context.userId, key.id, 'Pl@ntNet', PLANTNET_MODEL, 'error', message);
      throw err;
    }
  }
  throw new Error(`unsupported provider: ${key.provider}`);
}

serve(async (req) => {
  const corsHeaders = corsFor(req);
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    );

    const authHeader = req.headers.get('Authorization') ?? '';
    const accessToken = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : '';
    if (!accessToken) {
      return new Response(
        JSON.stringify({ error: 'Authentication required' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }
    const { data: authData, error: authError } = await supabaseClient.auth.getUser(accessToken);
    if (authError || !authData?.user) {
      return new Response(
        JSON.stringify({ error: 'Invalid session' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const { imageUrl, userId, cropName } = await req.json();

    if (!imageUrl) {
      return new Response(
        JSON.stringify({ error: 'Missing required parameters: imageUrl or userId' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const authorization = authorizeScanRequest(authData.user.id, userId);
    if (!authorization.ok) {
      return new Response(
        JSON.stringify({ error: authorization.error }),
        { status: authorization.status, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }
    const scanUserId = authorization.userId;

    const imageCheck = validateScanImageUrl(imageUrl, Deno.env.get('SUPABASE_URL') ?? '', scanUserId);
    if (!imageCheck.ok) {
      return new Response(
        JSON.stringify({ error: imageCheck.error }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    // 1. Fetch all active keys; iterate under-quota ones, lowest usage first.
    const { data: allActiveKeys, error: fetchError } = await supabaseClient
      .from('ai_keys_pool')
      .select('*')
      .eq('is_active', true)
      .order('current_usage_count', { ascending: true });

    if (fetchError || !allActiveKeys || allActiveKeys.length === 0) {
      return new Response(
        JSON.stringify({ error: 'No active AI API keys available in pool' }),
        { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const availableKeys = allActiveKeys.filter(
      (k) => k.current_usage_count < k.daily_quota_limit,
    );
    if (availableKeys.length === 0) {
      return new Response(
        JSON.stringify({ error: 'All AI API keys have reached daily quota limits' }),
        { status: 429, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    // 2. Rotate through providers until one really diagnoses the image.
    // The photo is downloaded once, however many keys and models are tried.
    let photo: ReturnType<typeof downloadImage> | undefined;
    const download = () => (photo ??= downloadImage(imageUrl));

    const budget = new Budget(AI_TOTAL_BUDGET_MS);
    const { result, usedKey, attempts } = await runKeyPool(
      orderKeys(availableKeys as PoolKey[], SCAN_PROVIDER_ORDER, SCAN_PREFERRED_KEY_IDS),
      (key, attempt) =>
        diagnoseWithKey(key, imageUrl, cropName ?? '', attempt, {
          userId: scanUserId,
          supabaseClient,
          download,
        }),
      { budget },
    );

    if (!result || !usedKey) {
      // Provider messages stay in the server log; the app only needs to know
      // the AI is unavailable so it can fall back.
      console.error(`scan failed for ${scanUserId}: ${attempts.join(' | ')}`);
      return new Response(
        JSON.stringify({ error: 'AI analysis is unavailable right now. Please try again.', code: 'ai_unavailable' }),
        { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    // 3. Increment usage for the key that actually worked.
    const nextUsage = usedKey.current_usage_count + 1;
    await supabaseClient
      .from('ai_keys_pool')
      .update({ current_usage_count: nextUsage, updated_at: new Date().toISOString() })
      .eq('id', usedKey.id);
    console.log(`scan used ${usedKey.provider} key ${usedKey.id}: ${nextUsage}/${usedKey.daily_quota_limit} daily requests`);

    // 4. Save to scan_history
    const { data: scanRecord, error: scanError } = await supabaseClient
      .from('scan_history')
      .insert({
        user_id: scanUserId,
        image_url: imageUrl,
        disease_detected: result.disease_detected,
        confidence_score: result.confidence_score,
        common_crop: result.common_crop,
        recommended_actions: result.recommended_actions,
      })
      .select()
      .single();

    if (scanError) {
      throw new Error(`Failed to save scan history: ${scanError.message}`);
    }

    // 5. Create notification for the user
    await supabaseClient
      .from('notifications')
      .insert({
        user_id: scanUserId,
        title: `Scan Result: ${result.disease_detected}`,
        message: `Confidence: ${result.confidence_score}%. Tap to view recommended actions for ${result.common_crop}.`,
        scan_id: scanRecord.id,
        is_read: false,
      });

    return new Response(
      JSON.stringify({ success: true, data: scanRecord }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );

  } catch (error) {
    return new Response(
      JSON.stringify({ error: error instanceof Error ? error.message : String(error) }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
