---
name: deepseek-worker
description: GPT/Codex commander mode where GPT plans, splits tasks, calls DeepSeek only as a worker/tool, reviews the result, and writes files after review. Use when the user says "开启 DeepSeek 工人模式", "用 DeepSeek 工人帮我做", "让 DeepSeek 写代码", "DeepSeek 打工人", "GPT 负责规划和检查，DeepSeek 负责执行", or similar requests.
---

# DeepSeek Worker

GPT/Codex is always the commander. DeepSeek is only the worker.

## Mode Switch

When the user says:

```text
开启 DeepSeek 工人模式
```

Use DeepSeek for focused worker tasks.

When the user says:

```text
关闭 DeepSeek 工人模式
```

Do not call DeepSeek. Complete the work with GPT/Codex only.

If the user asks for DeepSeek worker mode in the same request as a task, activate it for that task.

## Required Secret

The DeepSeek API key must come only from:

```text
DEEPSEEK_API_KEY
```

Never write or copy the API key into `.md`, `.json`, `.mjs`, `.js`, `.txt`, HTML, logs, prompts, or project files.

## Workflow

1. GPT/Codex understands the user's goal.
2. GPT/Codex splits the goal into small, explicit tasks.
3. DeepSeek executes only the small task it is given.
4. DeepSeek returns a draft result.
5. GPT/Codex reviews the draft before writing files or taking actions.
6. If the draft is not acceptable, GPT/Codex may ask DeepSeek to revise at most 2 times.
7. GPT/Codex makes the final decision and summarizes:
   - files changed
   - how to run
   - whether testing succeeded
   - suggested next step

## Trust Boundary

- Do not blindly trust DeepSeek output.
- Do not let DeepSeek decide product direction, architecture ownership, security policy, or cleanup policy.
- Do not let DeepSeek directly execute commands.
- Do not let DeepSeek delete, uninstall, clean, move, or overwrite user files.
- GPT/Codex must ask the user before deleting, uninstalling, cleaning, moving, or performing destructive system actions.
- DeepSeek may propose code or text only; GPT/Codex performs review and integration.

## Preferred Tool

Use the MCP tool `deepseek_chat` when available.

Tool purpose:

- input: a focused task from GPT/Codex
- action: call DeepSeek API
- output: DeepSeek's text/code response
- review: GPT/Codex must inspect the output before using it

The alias tool `deepseek_worker` may be used the same way if the MCP server exposes it.

## Fallback

If the MCP tool is not registered in the current session, GPT/Codex may call the DeepSeek API through a temporary session helper, but the helper must still read `DEEPSEEK_API_KEY` from the environment.

## Good Prompts To DeepSeek

Use prompts like:

```text
Create a minimal hello.html file. The page must display exactly:
DeepSeek worker is working
Output only the complete HTML.
```

For code edits, include:

- exact file path
- current relevant snippet when needed
- acceptance criteria
- instruction to output only the requested code or patch

## Failure Checks

If DeepSeek worker mode fails, check:

1. `DEEPSEEK_API_KEY` exists in the user environment.
2. Node.js is installed and `node` works in the terminal.
3. `.mcp.json` exists in the plugin root.
4. `mcp-server.mjs` exists in the plugin root.
5. Codex has loaded or installed the plugin.
6. No API key is hardcoded in plugin or project files.
