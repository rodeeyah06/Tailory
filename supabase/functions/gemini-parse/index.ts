import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const GEMINI_KEY = Deno.env.get("GEMINI_KEY") ?? "";

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    const { text, imageBase64 } = await req.json();

const prompt = `You are a Nigerian fashion tailor assistant. Extract client information and measurements from the provided text or image.

First determine the gender: "female", "male", or "children".

If gender is female and bust, waist, or hips measurements are present, estimate the UK dress size using this chart:
UK 6  → Bust 32, Waist 24, Hips 34
UK 8  → Bust 34, Waist 26, Hips 36
UK 10 → Bust 36, Waist 28, Hips 38
UK 12 → Bust 38, Waist 30, Hips 40
UK 14 → Bust 40, Waist 32, Hips 42
UK 16 → Bust 42, Waist 34, Hips 44
UK 18 → Bust 44, Waist 36, Hips 46
UK 20 → Bust 46, Waist 38, Hips 48
Pick the closest matching size based on available measurements. If none of bust/waist/hips are present, set size to null.

Return ONLY a valid JSON object in this exact structure:

{
  "name": "client full name or null",
  "phone": "phone number with no spaces or null",
  "gender": "female" or "male" or "children",
  "size": "UK size as string e.g. '12' or null",
  "notes": "any other relevant notes or null",
  "measurements": {
    "field_key": number
  }
}

Rules for measurements:
- Extract EVERY measurement mentioned in the text or image, even if it's not a common one.
- Use snake_case keys that clearly describe what was measured (e.g. "bust", "waist", "shoulder_to_shoulder", "neck_to_waist", "armhole").
- If the source uses a label you don't recognize, still include it with a sensible snake_case key — do not skip it.
- All measurement values must be numbers (in inches), not strings.
- Do not include measurements that were not mentioned at all.
- Return ONLY the JSON object, no markdown, no explanation, no extra text.`;

    let parts = [];

    if (imageBase64) {
      parts = [
        {
          inline_data: {
            mime_type: "image/jpeg",
            data: imageBase64,
          },
        },
        { text: prompt },
      ];
    } else {
      parts = [{ text: `${text}\n\n${prompt}` }];
    }

    const geminiResponse = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${GEMINI_KEY}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ parts }],
          generationConfig: {
            temperature: 0,
                   maxOutputTokens: 3000,
                   responseMimeType: "application/json",
          },
        }),
      }
    );

    const geminiData = await geminiResponse.json();
    console.log("Gemini response:", JSON.stringify(geminiData));

    if (!geminiData.candidates || geminiData.candidates.length === 0) {
      return new Response(
        JSON.stringify({ error: "No candidates from Gemini", raw: geminiData }),
        {
          status: 500,
          headers: {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
          },
        }
      );
    }

const rawText = geminiData.candidates[0].content.parts[0].text;
    let cleaned = rawText
      .replace(/```json/g, "")
      .replace(/```/g, "")
      .trim();

    // Remove trailing commas before } or ]
    cleaned = cleaned.replace(/,(\s*[}\]])/g, "$1");

    let parsed;
    try {
      parsed = JSON.parse(cleaned);
    } catch (parseError) {
      console.log("Parse failed, raw text was:", cleaned);
      return new Response(
        JSON.stringify({
          error: "Failed to parse AI response",
          rawText: cleaned,
        }),
        {
          status: 500,
          headers: {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
          },
        }
      );
    }

    return new Response(JSON.stringify(parsed), {
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
      },
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
      },
    });
  }
});