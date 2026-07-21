const json = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });

const responseText = (response) => {
  for (const item of response.output ?? []) {
    if (item.type !== "message") continue;
    for (const content of item.content ?? []) {
      if (content.type === "output_text" && content.text) return content.text;
    }
  }
  return "I couldn't produce a text response.";
};
export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/") {
      return json({ ok: true, service: "WristGPT" });
    }

    if (request.method !== "POST" || url.pathname !== "/api/chat") {
      return json({ error: "Not found." }, 404);
    }

    if (!env.OPENAI_API_KEY || !env.WATCH_TOKEN) {
      return json({ error: "Server setup is incomplete." }, 500);
    }

    const authorization = request.headers.get("authorization") ?? "";
    if (authorization !== `Bearer ${env.WATCH_TOKEN}`) {
      return json({ error: "Unauthorized." }, 401);
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return json({ error: "Invalid JSON." }, 400);
    }

    const message = typeof body.message === "string" ? body.message.trim() : "";
    if (!message || message.length > 8_000) {
      return json({ error: "Message must contain between 1 and 8,000 characters." }, 400);
    }

    const payload = {
      model: env.OPENAI_MODEL || "gpt-5.6-terra",
      instructions:
        "Answer clearly and directly for someone reading on an Apple Watch. Keep ordinary answers concise, but include essential safety caveats and steps.",
      input: message,
      reasoning: { effort: "low" },
      max_output_tokens: 900,
    };

    if (typeof body.previousResponseId === "string" && body.previousResponseId) {
      payload.previous_response_id = body.previousResponseId;
    }

    let openAIResponse;
    try {
      openAIResponse = await fetch("https://api.openai.com/v1/responses", {
        method: "POST",
        headers: {
          authorization: `Bearer ${env.OPENAI_API_KEY}`,
          "content-type": "application/json",
        },
        body: JSON.stringify(payload),
      });
    } catch {
      return json({ error: "Could not reach OpenAI." }, 502);
    }

    const result = await openAIResponse.json();
    if (!openAIResponse.ok) {
      return json(
        { error: result?.error?.message || "OpenAI request failed." },
        openAIResponse.status
      );
    }

    return json({
      answer: responseText(result),
      responseId: result.id,
    });
  },
};
