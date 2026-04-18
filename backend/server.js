import cors from 'cors';
import dotenv from 'dotenv';
import express from 'express';

dotenv.config();

const app = express();
const PORT = Number(process.env.PORT || 10000);
const sarvamApiUrl =
  process.env.SARVAM_API_URL?.trim() ||
  'https://api.sarvam.ai/v1/chat/completions';
const defaultModel = 'sarvam-m';
const fallbackModel = 'sarvam-30b';
const configuredModel = process.env.SARVAM_MODEL?.trim() || defaultModel;
const requestTimeoutMs = Number(process.env.SARVAM_TIMEOUT_MS || 45000);

console.log('API KEY EXISTS:', Boolean(process.env.SARVAM_API_KEY?.trim()));
console.log('MODEL:', configuredModel);

app.use(cors());
app.use(express.json({ limit: '1mb' }));

app.get('/health', (_request, response) => {
  response.json({
    ok: true,
    service: 'jeevanrakshak-ai-proxy',
    model: configuredModel,
    fallbackModel,
    hasApiKey: Boolean(process.env.SARVAM_API_KEY?.trim()),
  });
});

app.post('/chat', async (request, response) => {
  const message = request.body?.message?.toString().trim();
  if (!message) {
    return response.status(400).json({
      reply: 'Please send a message so I can help.',
    });
  }

  const modelsToTry =
    configuredModel === fallbackModel
      ? [configuredModel]
      : [configuredModel, fallbackModel];

  let lastError = null;

  for (const model of modelsToTry) {
    try {
      const reply = await requestSarvamReply({
        message,
        model,
      });
      return response.json({ reply });
    } catch (error) {
      lastError = error;
      const errorMessage = getErrorMessage(error);

      console.error('Sarvam request failed:', {
        model,
        message: errorMessage,
      });

      if (!shouldFallbackModel(error, model)) {
        break;
      }

      console.warn(`Falling back from ${model} to ${fallbackModel}`);
    }
  }

  return response.json({
    reply: buildFallbackReply(lastError),
  });
});

app.listen(PORT, () => {
  console.log(`JeevanRakshak AI proxy listening on port ${PORT}`);
});

function getSarvamApiKey() {
  const apiKey = process.env.SARVAM_API_KEY?.trim();
  if (!apiKey) {
    throw new Error('Missing SARVAM_API_KEY');
  }
  return apiKey;
}

async function requestSarvamReply({ message, model }) {
  const apiKey = getSarvamApiKey();
  console.log('Using model:', model);

  const sarvamResponse = await fetch(sarvamApiUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${apiKey}`,
      'api-subscription-key': apiKey,
    },
    body: JSON.stringify({
      model,
      temperature: 0.2,
      max_tokens: 512,
      messages: [
        {
          role: 'system',
          content:
            'You are a healthcare assistant. Give short, safe, clear advice. Avoid complex medical terms. Always recommend consulting a doctor for serious conditions.',
        },
        {
          role: 'user',
          content: message,
        },
      ],
    }),
    signal: AbortSignal.timeout(requestTimeoutMs),
  });

  const payload = await readJsonSafely(sarvamResponse);
  if (!sarvamResponse.ok) {
    const error = new Error(
      extractSarvamErrorMessage(payload) ||
        `Sarvam request failed with status ${sarvamResponse.status}`,
    );
    error.statusCode = sarvamResponse.status;
    error.payload = payload;
    throw error;
  }

  const reply = payload?.choices?.[0]?.message?.content?.toString().trim();
  if (!reply) {
    const error = new Error('Sarvam response did not include a usable reply.');
    error.statusCode = 502;
    error.payload = payload;
    throw error;
  }

  return reply;
}

async function readJsonSafely(response) {
  try {
    return await response.json();
  } catch {
    return null;
  }
}

function shouldFallbackModel(error, attemptedModel) {
  if (attemptedModel === fallbackModel) {
    return false;
  }

  const statusCode = Number(error?.statusCode || 0);
  const errorText = JSON.stringify(error?.payload || error?.message || '')
    .toLowerCase();

  return (
    statusCode === 400 ||
    statusCode === 404 ||
    errorText.includes('model not found') ||
    errorText.includes('unknown model') ||
    errorText.includes('unsupported model') ||
    errorText.includes('invalid model') ||
    errorText.includes('model unavailable')
  );
}

function extractSarvamErrorMessage(payload) {
  if (!payload) {
    return null;
  }

  if (typeof payload.error === 'string') {
    return payload.error;
  }

  if (typeof payload.message === 'string') {
    return payload.message;
  }

  if (typeof payload.error?.message === 'string') {
    return payload.error.message;
  }

  return null;
}

function buildFallbackReply(error) {
  const errorMessage = getErrorMessage(error);
  console.error('Returning fallback reply:', errorMessage);

  return 'AI service temporarily unavailable';
}

function getErrorMessage(error) {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error || 'Unknown error');
}
