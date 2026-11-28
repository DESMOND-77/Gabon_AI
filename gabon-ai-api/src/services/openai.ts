import type { Bindings } from '../types';

type OpenAIResponse = {
  output?: Array<{ content?: Array<{ type?: string; text?: string }> }>;
  error?: { message?: string };
};

export async function generateAnswer(env: Bindings, message: string): Promise<string> {
  const response = await fetch('https://api.openai.com/v1/responses', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${env.OPENAI_API_KEY}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      model: env.OPENAI_MODEL || 'gpt-4o-mini',
      input: message,
      max_output_tokens: 800
    })
  });
  const data = await response.json() as OpenAIResponse;
  if (!response.ok) throw new Error(`OpenAI request failed (${response.status}): ${data.error?.message || 'unknown error'}`);
  const answer = (data.output || [])
    .flatMap(item => item.content || [])
    .filter(part => part.type === 'output_text' && typeof part.text === 'string')
    .map(part => part.text as string)
    .join('\\n')
    .trim();
  if (!answer) throw new Error('OpenAI returned an empty response');
  return answer;
}
