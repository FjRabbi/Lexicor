import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const LANGUAGE_NAMES: Record<string, string> = {
  ar: "Arabic",
  nl: "Dutch",
  fr: "French",
  de: "German",
  id: "Indonesian",
  it: "Italian",
  ja: "Japanese",
  zh: "Mandarin Chinese (Simplified)",
  "zh-cn": "Mandarin Chinese (Simplified)",
  pt: "Portuguese",
  ru: "Russian",
  es: "Spanish",
  th: "Thai",
  en: "English",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { text, targetLang, mode } = await req.json();

    if (!text || !targetLang) {
      return new Response(
        JSON.stringify({ error: "Missing text or targetLang" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");
    if (!geminiApiKey) {
      return new Response(
        JSON.stringify({ error: "Gemini API key not configured" }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const langKey = String(targetLang).toLowerCase();
    const langName = LANGUAGE_NAMES[langKey] ?? targetLang;

    const systemPrompt = `You are an expert native-speaking language translator and pronunciation coach.
Given user input text and a target language (${langName}):
1. Detect whether the input is already in ${langName} or in English (or another language).
2. Produce a NATURAL, everyday, general-use conversational translation — NEVER literal word-by-word translation.
   - For Mandarin Chinese, always use natural modern everyday spoken Mandarin (Simplified Chinese) that a native speaker uses in daily life (never stiff or textbook-literal phrasing).
   - For stories, idioms, or full sentences in ANY language, translate the real meaning naturally as a native speaker would say it.
3. CRITICAL — PROPER NOUNS & NAMES: Never translate a person's name, brand, or proper noun into its dictionary meaning (for example, in "My name is Khan" or "I am Fazlay", "Khan" and "Fazlay" are people's names — keep the name unchanged in Latin-script languages, or keep/transcribe it naturally in non-Latin scripts).
4. Provide an accurate, easy-to-read English phonetic pronunciation guide for the ${langName} text (e.g., standard Pinyin with tones for Mandarin, clear readable English phonetics for Arabic, Dutch, German, French, Japanese, etc.).
5. Return ONLY valid JSON with these exact keys (no markdown fences, no extra commentary):
{
  "english": "<natural English version>",
  "translation": "<natural ${langName} version>",
  "pronunciation": "<English-readable pronunciation of the ${langName} version>",
  "detectedLang": "<2-letter ISO code of the input>"
}`;

    const userPrompt = mode === "en_to_target"
      ? `Translate this English text naturally into ${langName}:\n"""${text}"""`
      : `Input text (could be English or ${langName}):\n"""${text}"""`;

    const geminiEndpoint =
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${geminiApiKey}`;

    const geminiResponse = await fetch(geminiEndpoint, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [
          {
            role: "user",
            parts: [{ text: `${systemPrompt}\n\n${userPrompt}` }],
          },
        ],
        generationConfig: {
          temperature: 0.2,
          responseMimeType: "application/json",
        },
      }),
    });

    const data = await geminiResponse.json();
    const rawText = data?.candidates?.[0]?.content?.parts?.[0]?.text?.trim();

    if (!rawText) {
      console.error("Gemini API Error:", JSON.stringify(data));
      return new Response(
        JSON.stringify({ error: "Gemini returned empty response", details: data }),
        { status: 502, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const cleaned = rawText.replace(/^```json\s*/i, "").replace(/```$/i, "").trim();
    const parsed = JSON.parse(cleaned);

    return new Response(
      JSON.stringify({
        english: parsed.english ?? text,
        translation: parsed.translation ?? text,
        pronunciation: parsed.pronunciation ?? "",
        detectedLang: parsed.detectedLang ?? "en",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : String(error);
    console.error("Edge Function Error:", message);
    return new Response(
      JSON.stringify({ error: message }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});
