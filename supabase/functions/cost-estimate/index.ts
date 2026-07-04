import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const GEMINI_KEY = Deno.env.get("GEMINI_KEY") ?? "";
const SUPABASE_URL = "https://mdrrrvdnwbctfyqbfxzp.supabase.co";
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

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
    const { imageBase64, clientSize, measurements, gender } = await req.json();

    // Fetch current market prices
    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
    const { data: prices, error: pricesError } = await supabase
      .from("market_prices")
      .select("*");

    if (pricesError) {
      return new Response(
        JSON.stringify({ error: "Failed to fetch market prices: " + pricesError.message }),
        {
          status: 500,
          headers: {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
          },
        }
      );
    }

    // Filter out labour costs from the fabric price list shown for fabric ID
    const fabricPrices = prices.filter((p: any) => p.category !== "labour");
    const labourPrices = prices.filter((p: any) => p.category === "labour");

    const priceListText = fabricPrices
          .map(
            (p: any) =>
              `${p.item} (${p.category}): ₦${p.min_price} - ₦${p.max_price} per ${p.unit}`
          )
          .join("\n");

    const labourListText = labourPrices
          .map(
            (p: any) =>
              `${p.item}: ₦${p.min_price} - ₦${p.max_price} per ${p.unit}`
          )
          .join("\n");

    const sizeContext = clientSize
      ? `Client's estimated UK size: ${clientSize}`
      : measurements
      ? `Client measurements: ${JSON.stringify(measurements)}`
      : "No client size or measurements available — use average sizing for estimates.";

const prompt = `You are a Nigerian fashion cost estimator for a tailor.

Reference Nigerian market prices (use these as your primary source when the material matches):
${priceListText}

Reference labour rates:
${labourListText}

Client gender: ${gender ?? "unknown"}
${sizeContext}

Analyse the uploaded dress/outfit photo. Identify:
1. The style/description of the outfit (e.g. "A-line gown with puffed sleeves")
2. The main fabric type and any secondary materials visible
3. Estimate the yardage needed for this client's size for each material required

For pricing each material:
- If the material matches or closely resembles something in the reference price list above, use a price within that range.
- If the material does NOT match anything in the reference list (e.g. an uncommon fabric not listed), estimate a realistic current Nigerian market price using your own general knowledge, and mark that specific line item's "source" as "estimated" instead of "reference".
- For labour, use the reference labour rates as a flat fee guess, marked as "source": "reference".

Return ONLY a valid JSON object in this exact structure:

{
  "description": "short description of the outfit style",
  "fabric_type": "identified main fabric name",
  "expense_items": [
    {
      "description": "e.g. Main fabric (Lace) — 4.5 yards",
      "amount": 15750,
      "source": "reference" or "estimated"
    }
  ],
  "market_checklist": [
    {
      "item": "e.g. Lace fabric",
      "quantity": "e.g. 4.5 yards",
      "bought": false
    }
  ]
}

Rules:
- expense_items amounts must be whole numbers (no decimals, no currency symbols, no commas).
- Include realistic line items: main fabric, lining (if applicable), structural materials (if visible), thread, zip, and labour as separate items.
- market_checklist should only include physical materials to buy (not labour).
- Be realistic with Nigerian tailoring practices.
- Return ONLY the JSON object, no markdown, no explanation, no extra text.`;

    const parts = [
      {
        inline_data: {
          mime_type: "image/jpeg",
          data: imageBase64,
        },
      },
      { text: prompt },
    ];

    const geminiResponse = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${GEMINI_KEY}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ parts }],
          generationConfig: {
            temperature: 0.2,
            maxOutputTokens: 2000,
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
    cleaned = cleaned.replace(/,(\s*[}\]])/g, "$1");

    let parsed;
    try {
      parsed = JSON.parse(cleaned);
    } catch (parseError) {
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