#!/usr/bin/env node

import readline from "node:readline";

const API_URL = "https://api.deepseek.com/v1/chat/completions";
const DEFAULT_MODEL = "deepseek-chat";
const SERVER_NAME = "deepseek-worker";
const SERVER_VERSION = "1.0.0";

const rl = readline.createInterface({
  input: process.stdin,
  crlfDelay: Infinity
});

rl.on("line", async (line) => {
  const trimmed = line.trim();
  if (!trimmed) return;

  let message;
  try {
    message = JSON.parse(trimmed);
  } catch {
    return;
  }

  const response = await handleMessage(message);
  if (response) {
    process.stdout.write(`${JSON.stringify(response)}\n`);
  }
});

async function handleMessage(message) {
  const { id, method, params } = message;

  if (method === "initialize") {
    return {
      jsonrpc: "2.0",
      id,
      result: {
        protocolVersion: "2024-11-05",
        capabilities: {
          tools: {}
        },
        serverInfo: {
          name: SERVER_NAME,
          version: SERVER_VERSION
        }
      }
    };
  }

  if (method === "notifications/initialized") {
    return null;
  }

  if (method === "tools/list") {
    return {
      jsonrpc: "2.0",
      id,
      result: {
        tools: [buildTool("deepseek_chat"), buildTool("deepseek_worker")]
      }
    };
  }

  if (method === "tools/call") {
    const name = params?.name;
    const args = params?.arguments || {};

    if (name !== "deepseek_chat" && name !== "deepseek_worker") {
      return error(id, -32601, `Unknown tool: ${name}`);
    }

    return callDeepSeek(id, args);
  }

  return error(id, -32601, `Unknown method: ${method}`);
}

function buildTool(name) {
  return {
    name,
    description:
      "Call DeepSeek as a coding worker. GPT/Codex must review the response before using it. This tool does not delete, move, uninstall, or modify local files.",
    inputSchema: {
      type: "object",
      properties: {
        prompt: {
          type: "string",
          description: "The focused task for DeepSeek. Include requirements and acceptance criteria."
        },
        system: {
          type: "string",
          description: "Optional system message for DeepSeek."
        },
        model: {
          type: "string",
          description: `DeepSeek model id. Defaults to ${DEFAULT_MODEL}.`
        },
        max_tokens: {
          type: "number",
          description: "Maximum response tokens. Defaults to 4000."
        }
      },
      required: ["prompt"]
    }
  };
}

async function callDeepSeek(id, args) {
  const apiKey = process.env.DEEPSEEK_API_KEY;

  if (!apiKey) {
    safeLog("request_failure", {
      success: false,
      reason: "missing_DEEPSEEK_API_KEY"
    });
    return toolText(
      id,
      [
        "DeepSeek worker is not configured.",
        "",
        "Missing environment variable: DEEPSEEK_API_KEY",
        "",
        "For beginners:",
        "1. Get your DeepSeek API key from the DeepSeek platform.",
        "2. Set it as a Windows user environment variable named DEEPSEEK_API_KEY.",
        "3. Restart Codex and try again.",
        "",
        "Do not paste the API key into plugin files or project files."
      ].join("\n")
    );
  }

  const prompt = String(args.prompt || "").trim();
  if (!prompt) {
    safeLog("request_failure", {
      success: false,
      reason: "missing_prompt"
    });
    return toolText(id, "DeepSeek worker error: prompt is required.");
  }

  const system = [
    "You are DeepSeek acting only as a worker for GPT/Codex.",
    "Return the requested code or text only.",
    "Do not claim to have executed local commands.",
    "Do not delete, move, uninstall, clean, overwrite, or modify local files.",
    "GPT/Codex will review your output before using it."
  ].join("\n");

  const messages = [
    { role: "system", content: args.system ? `${system}\n\n${args.system}` : system },
    { role: "user", content: prompt }
  ];
  const model = String(args.model || DEFAULT_MODEL);

  try {
    const response = await fetch(API_URL, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`
      },
      body: JSON.stringify({
        model,
        messages,
        max_tokens: Number(args.max_tokens || 4000)
      })
    });

    const data = await response.json();
    if (!response.ok || data.error) {
      const message = data?.error?.message || `HTTP ${response.status}`;
      safeLog("request_failure", {
        success: false,
        model: data?.model || model,
        status: response.status,
        usage: safeUsage(data?.usage)
      });
      return toolText(id, `DeepSeek API error: ${message}`);
    }

    safeLog("request_success", {
      success: true,
      model: data?.model || model,
      usage: safeUsage(data?.usage)
    });
    return toolText(id, data.choices?.[0]?.message?.content || "");
  } catch (err) {
    safeLog("request_failure", {
      success: false,
      model,
      reason: "exception"
    });
    return error(id, -32000, `DeepSeek worker failed: ${err.message}`);
  }
}

function safeUsage(usage) {
  if (!usage || typeof usage !== "object") return null;
  return {
    prompt_tokens: usage.prompt_tokens ?? null,
    completion_tokens: usage.completion_tokens ?? null,
    total_tokens: usage.total_tokens ?? null
  };
}

function safeLog(event, details) {
  const payload = {
    source: SERVER_NAME,
    event,
    ...details
  };
  process.stderr.write(`[deepseek-worker] ${JSON.stringify(payload)}\n`);
}

function toolText(id, text) {
  return {
    jsonrpc: "2.0",
    id,
    result: {
      content: [{ type: "text", text }]
    }
  };
}

function error(id, code, message) {
  return {
    jsonrpc: "2.0",
    id,
    error: { code, message }
  };
}
