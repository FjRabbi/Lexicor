import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { crypto } from "https://deno.land/std@0.168.0/crypto/mod.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { text, targetLang } = await req.json();

    if (!text || !targetLang) {
      return new Response(JSON.stringify({ error: "Missing text or targetLang" }), { status: 400, headers: corsHeaders });
    }

    // Call Google Gemini API
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");
    if (!geminiApiKey) {
      return new Response(JSON.stringify({ error: "Gemini API key not configured" }), { status: 500, headers: corsHeaders });
    }

    const geminiEndpoint = `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=${geminiApiKey}`;
    const prompt = `Translate the following text to ${targetLang}. Return ONLY the translated text, nothing else. Text: "${text}"`;

    const geminiResponse = await fetch(geminiEndpoint, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ parts: [{ text: prompt }] }]
      })
    });

    const data = await geminiResponse.json();
    let translatedText = text;

    if (data.candidates && data.candidates[0].content.parts[0].text) {
      translatedText = data.candidates[0].content.parts[0].text.trim();
    } else {
      console.error("Gemini API Error:", data);
      translatedText = `[Translation Failed] ${text}`;
    }

    const mockPayload = {
      originalText: text,
      targetLang,
      translation: translatedText,
      phonetics: `(No phonetics in free tier)`,
      audioUrl: ""
    };

    return new Response(JSON.stringify(mockPayload), { 
      status: 200, 
      headers: { ...corsHeaders, "Content-Type": "application/json" } 
    });

  } catch (error: any) {
    console.error("Edge Function Error:", error);
    return new Response(JSON.stringify({ error: error.message }), { status: 500, headers: corsHeaders });
  }
});
