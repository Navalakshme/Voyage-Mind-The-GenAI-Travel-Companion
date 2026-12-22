/**
 * VoyageMind Secure AI Endpoint (Vercel Serverless Function)
 * Handles itinerary generation, chat, and translation without exposing AI keys to the client.
 *
 * Server-side Environment Variables:
 * - AI_PROVIDER: "gemini" (default) | "groq" | "huggingface"
 * - AI_MODEL: optional model override
 * - ENABLE_AI_FALLBACK: "true" to allow fallback to configured secondary provider
 * - AI_FALLBACK_PROVIDER: "groq" | "gemini" | "huggingface"
 * - AI_FALLBACK_MODEL: optional model override
 * - GEMINI_API_KEY, GROQ_API_KEY, HUGGINGFACE_API_KEY
 */

const DEFAULT_MODELS = {
  gemini: 'gemini-3.5-flash-lite',
  groq: 'llama-3.3-70b-versatile',
  huggingface: 'meta-llama/Llama-3.1-8B-Instruct',
};

const GEMINI_FALLBACK_MODELS = [
  'gemini-3.5-flash-lite',
  'gemini-3.1-flash-lite',
  'gemini-2.5-flash-lite',
  'gemini-2.0-flash',
];

function getProviderKey(provider) {
  switch (provider) {
    case 'gemini':
      return process.env.GEMINI_API_KEY || '';
    case 'groq':
      return process.env.GROQ_API_KEY || '';
    case 'huggingface':
      return process.env.HUGGINGFACE_API_KEY || '';
    default:
      return '';
  }
}

function validateItinerarySchema(obj) {
  if (!obj || typeof obj !== 'object') return 'Root response is not a JSON object';
  if (typeof obj.title !== 'string' || !obj.title.trim()) return 'Missing trip title';
  if (!Array.isArray(obj.days) || obj.days.length === 0) return 'Missing days array';

  for (let i = 0; i < obj.days.length; i++) {
    const day = obj.days[i];
    if (!day || typeof day !== 'object') return `Day ${i + 1} is not an object`;
    if (!Array.isArray(day.activities) || day.activities.length === 0) {
      return `Day ${i + 1} has no activities`;
    }
    for (let j = 0; j < day.activities.length; j++) {
      const act = day.activities[j];
      if (!act || typeof act !== 'object') return `Day ${i + 1} activity ${j + 1} invalid`;
      if (typeof act.title !== 'string' || !act.title.trim()) {
        return `Day ${i + 1} activity ${j + 1} missing title`;
      }
      if (typeof act.time !== 'string' || !act.time.trim()) {
        return `Day ${i + 1} activity ${j + 1} missing time`;
      }
    }
  }
  return null;
}

function extractJson(rawText) {
  let text = String(rawText || '').trim();
  if (text.startsWith('```json')) text = text.slice(7);
  else if (text.startsWith('```')) text = text.slice(3);
  if (text.endsWith('```')) text = text.slice(0, -3);
  text = text.trim();

  const firstBrace = text.indexOf('{');
  const lastBrace = text.lastIndexOf('}');
  if (firstBrace !== -1 && lastBrace > firstBrace) {
    text = text.slice(firstBrace, lastBrace + 1);
  }
  return JSON.parse(text);
}

async function fetchWithTimeout(url, options, timeoutMs = 18000) {
  const controller = new AbortController();
  const id = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(id);
  }
}

async function callProvider({ provider, model, systemPrompt, userPrompt, jsonMode = true }) {
  const apiKey = getProviderKey(provider);
  if (!apiKey) {
    const err = new Error(`AI provider "${provider}" is not configured on the server.`);
    err.code = 'MISSING_CREDENTIALS';
    err.status = 503;
    throw err;
  }

  const chosenModel = model || DEFAULT_MODELS[provider];
  let response;

  if (provider === 'gemini') {
    let modelsToTry = model
      ? [model, ...GEMINI_FALLBACK_MODELS.filter((m) => m !== model)]
      : [...GEMINI_FALLBACK_MODELS];
    const genConfig = { temperature: 0.25 };
    if (jsonMode) genConfig.responseMimeType = 'application/json';

    const tryGeminiModel = async (candidateModel) => {
      const cleanName = candidateModel.replace(/^models\//, '');
      const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(cleanName)}:generateContent?key=${encodeURIComponent(apiKey)}`;
      return fetchWithTimeout(
        url,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            contents: [{ parts: [{ text: `${systemPrompt}\n\n${userPrompt}` }] }],
            generationConfig: genConfig,
          }),
        },
        10000
      );
    };

    for (const candidateModel of modelsToTry) {
      response = await tryGeminiModel(candidateModel);
      if (response.status !== 404 && response.status !== 503 && response.status !== 429) {
        break;
      }
    }

    // If static model names returned 404/503/429, dynamically discover available generateContent models
    if (!response || response.status === 404 || response.status === 503 || response.status === 429) {
      try {
        const listRes = await fetchWithTimeout(
          `https://generativelanguage.googleapis.com/v1beta/models?key=${encodeURIComponent(apiKey)}`,
          { method: 'GET' },
          6000
        );
        if (listRes.ok) {
          const listData = await listRes.json();
          const available = (listData.models || [])
            .filter(
              (m) =>
                Array.isArray(m.supportedGenerationMethods) &&
                m.supportedGenerationMethods.includes('generateContent') &&
                m.name.includes('gemini-') &&
                !m.name.includes('image') &&
                !m.name.includes('tts') &&
                !m.name.includes('embedding') &&
                !m.name.includes('robotics')
            )
            .map((m) => m.name)
            .sort((a, b) => {
              const rank = (n) => (n.includes('flash-lite') ? 0 : n.includes('flash') ? 1 : 2);
              return rank(a) - rank(b);
            });
          for (const dynModel of available.slice(0, 4)) {
            response = await tryGeminiModel(dynModel);
            if (response.ok) break;
          }
        }
      } catch (_) {}
    }
  } else if (provider === 'groq') {
    const payload = {
      model: chosenModel,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt },
      ],
      temperature: 0.25,
      max_tokens: 3000,
    };
    if (jsonMode) payload.response_format = { type: 'json_object' };
    response = await fetchWithTimeout('https://api.groq.com/openai/v1/chat/completions', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
    });
  } else if (provider === 'huggingface') {
    response = await fetchWithTimeout('https://router.huggingface.co/v1/chat/completions', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: chosenModel,
        messages: [
          { role: 'system', content: systemPrompt },
          { role: 'user', content: userPrompt },
        ],
        temperature: 0.25,
        max_tokens: 2400,
      }),
    });
  } else {
    const err = new Error(`Unsupported AI provider: ${provider}`);
    err.code = 'UNSUPPORTED_PROVIDER';
    err.status = 400;
    throw err;
  }

  if (!response.ok) {
    const status = response.status;
    let code = 'PROVIDER_ERROR';
    let message = `AI provider (${provider}) returned HTTP ${status}.`;
    if (status === 401 || status === 403) {
      code = 'INVALID_CREDENTIALS';
      message = `AI provider (${provider}) authentication failed.`;
    } else if (status === 402 || status === 429) {
      code = 'PROVIDER_QUOTA_OR_BILLING';
      message = `AI provider (${provider}) quota exhausted or billing required (HTTP ${status}).`;
    } else if (status >= 500) {
      code = 'PROVIDER_UNAVAILABLE';
      message = `AI provider (${provider}) is temporarily unavailable (HTTP ${status}).`;
    }
    const err = new Error(message);
    err.code = code;
    err.status = status;
    throw err;
  }

  const data = await response.json();
  let rawText = '';
  if (provider === 'gemini') {
    rawText = data?.candidates?.[0]?.content?.parts?.[0]?.text || '';
  } else {
    rawText = data?.choices?.[0]?.message?.content || '';
  }

  if (!rawText.trim()) {
    const err = new Error(`AI provider (${provider}) returned an empty response.`);
    err.code = 'EMPTY_RESPONSE';
    err.status = 502;
    throw err;
  }

  return { rawText, provider, model: chosenModel };
}

async function callWithRetry(params, maxRetries = 1) {
  let lastError;
  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      return await callProvider(params);
    } catch (err) {
      lastError = err;
      const retryable = err.name === 'AbortError' || err.status === 429 || err.status >= 500;
      if (!retryable || attempt === maxRetries) break;
      await new Promise((r) => setTimeout(r, 600 * (attempt + 1)));
    }
  }
  if (lastError && lastError.name === 'AbortError') {
    const err = new Error('AI request timed out. Please try again.');
    err.code = 'TIMEOUT';
    err.status = 504;
    throw err;
  }
  throw lastError;
}

module.exports = async (req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  if (req.method === 'OPTIONS') return res.status(200).end();

  if (req.method === 'GET') {
    const primary = (process.env.AI_PROVIDER || 'gemini').toLowerCase();
    const fallback = (process.env.AI_FALLBACK_PROVIDER || '').toLowerCase();
    return res.status(200).json({
      status: 'ok',
      primaryProvider: primary,
      primaryConfigured: Boolean(getProviderKey(primary)),
      fallbackEnabled: process.env.ENABLE_AI_FALLBACK === 'true',
      fallbackConfigured: fallback ? Boolean(getProviderKey(fallback)) : false,
    });
  }

  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed', code: 'METHOD_NOT_ALLOWED' });
  }

  try {
    const body = typeof req.body === 'string' ? JSON.parse(req.body) : req.body || {};
    const task = body.task || 'itinerary'; // 'itinerary' | 'chat' | 'translate'
    const systemPrompt = body.systemPrompt || '';
    const userPrompt = body.userPrompt || '';

    if (!systemPrompt || !userPrompt) {
      return res.status(400).json({
        error: 'Missing required fields (systemPrompt, userPrompt).',
        code: 'BAD_REQUEST',
      });
    }

    const primaryProvider = (process.env.AI_PROVIDER || 'gemini').toLowerCase();
    const primaryModel = process.env.AI_MODEL || DEFAULT_MODELS[primaryProvider];

    const attempts = [{ provider: primaryProvider, model: primaryModel }];

    if (process.env.ENABLE_AI_FALLBACK === 'true' && process.env.AI_FALLBACK_PROVIDER) {
      const fbProvider = process.env.AI_FALLBACK_PROVIDER.toLowerCase();
      if (getProviderKey(fbProvider) && fbProvider !== primaryProvider) {
        attempts.push({
          provider: fbProvider,
          model: process.env.AI_FALLBACK_MODEL || DEFAULT_MODELS[fbProvider],
        });
      }
    }

    const errors = [];
    for (const target of attempts) {
      try {
        const result = await callWithRetry({
          provider: target.provider,
          model: target.model,
          systemPrompt,
          userPrompt,
          jsonMode: task === 'itinerary',
        });

        if (task === 'itinerary') {
          const parsed = extractJson(result.rawText);
          const schemaError = validateItinerarySchema(parsed);
          if (schemaError) {
            errors.push({ provider: target.provider, code: 'INVALID_SCHEMA', message: schemaError });
            continue;
          }
          return res.status(200).json({
            sourceType: 'ai_verified',
            provider: result.provider,
            model: result.model,
            checkedAt: new Date().toISOString(),
            itinerary: parsed,
          });
        }

        return res.status(200).json({
          sourceType: 'ai_verified',
          provider: result.provider,
          model: result.model,
          checkedAt: new Date().toISOString(),
          text: result.rawText.trim(),
        });
      } catch (err) {
        errors.push({
          provider: target.provider,
          code: err.code || 'PROVIDER_ERROR',
          message: err.message || 'AI request failed',
        });
      }
    }

    const primaryErr = errors[0] || {
      code: 'AI_UNAVAILABLE',
      message: 'AI service is currently unavailable.',
    };
    return res.status(502).json({
      error: primaryErr.message,
      code: primaryErr.code,
      details: errors,
    });
  } catch (err) {
    return res.status(500).json({
      error: 'Internal server error while processing AI request.',
      code: 'INTERNAL_ERROR',
    });
  }
};
