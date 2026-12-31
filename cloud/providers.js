// One door for every model that reads an invoice.
//
// The reading is the same question whatever answers it: here is a photo (or a
// voice note, or words) and a prompt, give me back JSON. Everything above this
// file — the prompt, the schema, the matching, the screen — is written against
// that shape and knows nothing about who answered.
//
// Adding a provider is one adapter below and one line in PROVIDERS. Nothing
// else changes: not the prompt, not the response shape, not the app.

const SYSTEM = 'أنت تقرأ فاتورة مورد لصيدلية مصرية وترجع JSON فقط، بدون أي كلام قبله أو بعده.';

/** Whatever shape a provider answers in, the text is in one of these. */
export function aiText(out) {
  if (!out) return '';
  if (typeof out === 'string') return out;
  if (typeof out.response === 'string') return out.response;
  const choice = out.choices && out.choices[0];
  const content = choice && choice.message && choice.message.content;
  if (typeof content === 'string') return content;
  if (Array.isArray(content)) return content.map((part) => part.text || '').join('');
  if (typeof out.result === 'string') return out.result;
  return '';
}

function dataUrl(mime, base64) {
  return `data:${mime};base64,${base64}`;
}

/** Workers AI, the bigger model: reads a photographed table's columns straight. */
export const workersAiScout = {
  name: 'workers-ai-scout',
  async readImage(env, { base64, mime, prompt }) {
    const messages = [
      { role: 'system', content: SYSTEM },
      {
        role: 'user',
        content: [
          { type: 'text', text: prompt },
          { type: 'image_url', image_url: { url: dataUrl(mime, base64) } },
        ],
      },
    ];
    // Asking for JSON in the request itself is what keeps a reader from
    // answering with a paragraph about the invoice instead of the invoice.
    // Not every model honours it, so a refusal falls back to the plain ask.
    try {
      const out = await env.AI.run('@cf/meta/llama-4-scout-17b-16e-instruct', {
        messages,
        max_tokens: 3000,
        temperature: 0,
        response_format: { type: 'json_object' },
      });
      const text = aiText(out);
      if (text && text.trim()) return text;
    } catch (error) {
      // The model or the endpoint does not take response_format: ask plainly.
    }
    const out = await env.AI.run('@cf/meta/llama-4-scout-17b-16e-instruct', {
      messages,
      max_tokens: 3000,
      temperature: 0,
    });
    return aiText(out);
  },
  async readText(env, { prompt }) {
    const out = await env.AI.run('@cf/meta/llama-3.3-70b-instruct-fp8-fast', {
      messages: [
        { role: 'system', content: SYSTEM },
        { role: 'user', content: prompt },
      ],
      max_tokens: 2000,
      temperature: 0,
    });
    return aiText(out);
  },
  async transcribe(env, { base64 }) {
    const out = await env.AI.run('@cf/openai/whisper-large-v3-turbo', {
      audio: base64,
      language: 'ar',
      task: 'transcribe',
    });
    return String(out?.text ?? '').trim();
  },
};

/** The smaller Workers AI model. Kept as the fallback when the big one fails. */
export const workersAiSmall = {
  name: 'workers-ai-small',
  async readImage(env, { base64, mime, prompt }) {
    const out = await env.AI.run('@cf/meta/llama-3.2-11b-vision-instruct', {
      messages: [
        { role: 'system', content: SYSTEM },
        { role: 'user', content: prompt },
      ],
      image: dataUrl(mime, base64),
      max_tokens: 1500,
      temperature: 0,
    });
    return aiText(out);
  },
};

// A Gemini or OpenAI adapter is the same three methods: readImage, readText,
// transcribe. It takes its key from env, sends the same prompt, and returns a
// string. That is the whole contract.

export const PROVIDERS = {
  'workers-ai-scout': workersAiScout,
  'workers-ai-small': workersAiSmall,
};

/** The provider to read with, and the one to fall back to. Both come from the
 *  server's own settings, never from the phone. */
export async function chooseProviders(env) {
  let chosen = env.AI_PROVIDER || '';
  let fallback = env.AI_FALLBACK || '';
  try {
    const rows = await env.DB.prepare(
      "SELECT key, value FROM meta WHERE key IN ('ai_provider', 'ai_fallback')"
    ).all();
    for (const row of rows.results || []) {
      if (row.key === 'ai_provider') chosen = chosen || row.value;
      if (row.key === 'ai_fallback') fallback = fallback || row.value;
    }
  } catch (error) {
    // A shop without the setting reads with the default: the settings are a
    // door, not a requirement.
  }
  const primary = PROVIDERS[chosen] || workersAiScout;
  const spare = PROVIDERS[fallback] || workersAiSmall;
  return { primary, spare };
}

/** Read the image with the chosen provider.
 *
 *  There is deliberately no downgrade to a smaller model here. A smaller reader
 *  answers with prose where the invoice needed numbers, and prose is not a
 *  reading: it costs a call, costs the shop's quota and still ends in «مقدرتش
 *  أقرأ». Asking the same reader once more is the caller's job; the answer
 *  here says who read it and why it came back empty. */
export async function readImage(env, input) {
  const { primary } = await chooseProviders(env);
  try {
    const text = await primary.readImage(env, input);
    if (text && text.trim()) return { text, provider: primary.name, note: '' };
    return { text: '', provider: primary.name, note: 'empty' };
  } catch (error) {
    return { text: '', provider: primary.name, note: String(error && error.message ? error.message : error) };
  }
}

export async function readText(env, input) {
  const { primary } = await chooseProviders(env);
  const reader = primary.readText || workersAiScout.readText;
  return { text: await reader(env, input), provider: primary.name };
}

export async function transcribe(env, input) {
  const { primary } = await chooseProviders(env);
  const reader = primary.transcribe || workersAiScout.transcribe;
  return reader(env, input);
}
