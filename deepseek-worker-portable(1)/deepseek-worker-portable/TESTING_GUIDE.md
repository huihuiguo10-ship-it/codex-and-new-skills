# DeepSeek Worker Testing Guide

Use this after installing the portable package.

## Test Prompt

Open a new Codex chat and say:

```text
开启 DeepSeek 工人模式。
请确认：
1. 当前主模型是 GPT/Codex，不是 DeepSeek；
2. deepseek-worker 插件可用；
3. 调用 DeepSeek API 返回一句：
DeepSeek worker is working on this computer

请输出：
- model
- prompt_tokens
- completion_tokens
- total_tokens
- request 是否 success

不要显示完整 API Key。
```

## Expected Result

Codex should say:

- GPT/Codex is the commander.
- DeepSeek is only the worker/tool.
- The plugin is available.
- The DeepSeek API call succeeded.
- Token usage is visible.

Expected sentence:

```text
DeepSeek worker is working on this computer
```

## If The Test Fails

Run:

```powershell
.\installer\verify-windows.ps1
```

Check:

- Node.js and npm are available.
- `DEEPSEEK_API_KEY` exists as a Windows User environment variable.
- `config.toml` contains `env_vars = ["DEEPSEEK_API_KEY"]`.
- Codex was completely restarted after install.

