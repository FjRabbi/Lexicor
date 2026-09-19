import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { url, targetLang } = await req.json()

    // 1. Extract Video ID
    let videoId = ''
    try {
      if (url.includes('v=')) videoId = url.split('v=')[1].split('&')[0]
      else if (url.includes('youtu.be/')) videoId = url.split('youtu.be/')[1].split('?')[0]
    } catch(e) {
      videoId = 'demo_video'
    }

    if (!videoId) {
      throw new Error("Invalid YouTube URL")
    }

    // 2. Fetch Transcript (Mocked for now since pure Deno transcript fetching requires a complex package)
    // 3. LLM Parsing (Mocked for now until OpenAI/Anthropic keys are added)
    
    // Simulate API latency
    await new Promise(r => setTimeout(r, 2000))

    const ts = Date.now().toString().slice(-4);
    let parsedVocabulary = [];
    if (targetLang === 'es') {
      parsedVocabulary = [
        { original: `Lo siento mucho ${ts}`, translated: `I am very sorry ${ts}` },
        { original: `¿Dónde está el tren? ${ts}`, translated: `Where is the train? ${ts}` },
        { original: `Una mesa para dos ${ts}`, translated: `A table for two ${ts}` },
        { original: `La cuenta por favor ${ts}`, translated: `The check please ${ts}` },
        { original: `Es delicioso ${ts}`, translated: `It is delicious ${ts}` }
      ];
    } else if (targetLang === 'th') {
      parsedVocabulary = [
        { original: `ขอโทษครับ/ค่ะ ${ts}`, translated: `I am sorry ${ts}` },
        { original: `สถานีรถไฟอยู่ที่ไหน? ${ts}`, translated: `Where is the train station? ${ts}` },
        { original: `ขอโต๊ะสำหรับสองที่ ${ts}`, translated: `A table for two ${ts}` },
        { original: `เก็บเงินด้วยครับ/ค่ะ ${ts}`, translated: `The check, please ${ts}` },
        { original: `อร่อยมาก ${ts}`, translated: `It is delicious ${ts}` }
      ];
    } else {
      parsedVocabulary = [
        { original: `Je suis désolé ${ts}`, translated: `I am sorry ${ts}` },
        { original: `Où est la gare? ${ts}`, translated: `Where is the train station? ${ts}` },
        { original: `Une table pour deux ${ts}`, translated: `A table for two ${ts}` },
        { original: `L'addition, s'il vous plaît ${ts}`, translated: `The check, please ${ts}` },
        { original: `C'est délicieux ${ts}`, translated: `It is delicious ${ts}` }
      ];
    }

    return new Response(
      JSON.stringify({ 
        success: true, 
        videoId, 
        vocabulary: parsedVocabulary 
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } },
    )
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      status: 400,
    })
  }
})
