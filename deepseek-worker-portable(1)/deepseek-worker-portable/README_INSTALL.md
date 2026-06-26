# DeepSeek Worker Portable Install Guide

This package installs the DeepSeek Worker plugin on a Windows computer.

The goal is simple:

```text
GPT/Codex is the commander. DeepSeek is only the worker.
```

## What This Installer Does

The installer will:

1. Check whether Node.js and npm are installed.
2. Copy the plugin to:

```text
C:\Users\<your-user>\.codex\plugins\deepseek-worker
```

3. Create or repair:

```text
C:\Users\<your-user>\.agents\plugins\marketplace.json
```

4. Add DeepSeek Worker rules to:

```text
C:\Users\<your-user>\.codex\AGENTS.md
```

It backs up `AGENTS.md` before appending.

5. Add this safe config to:

```text
C:\Users\<your-user>\.codex\config.toml
```

```toml
env_vars = ["DEEPSEEK_API_KEY"]
```

It does not write your real API Key.

## What You Must Do Yourself

You must install Node.js LTS yourself if it is missing.

You must set your DeepSeek API Key yourself as a Windows User environment variable:

```powershell
setx DEEPSEEK_API_KEY "你的DeepSeek Key"
```

After setting it, completely close Codex and reopen it.

## Why The API Key Cannot Be Written Into Files

The API Key can spend your DeepSeek balance.

Do not save it in:

- `.md`
- `.json`
- `.mjs`
- `.js`
- `.txt`
- `.ps1`
- screenshots
- chat messages

The plugin reads it only from:

```text
DEEPSEEK_API_KEY
```

## Install Steps

1. Extract this folder anywhere, for example Desktop.
2. Right-click PowerShell and choose normal user mode.
3. Run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd path\to\deepseek-worker-portable\installer
.\install-windows.ps1
```

4. Completely close Codex.
5. Reopen Codex.
6. Go to the plugin page and search:

```text
DeepSeek Worker
```

or:

```text
deepseek-worker
```

## Test After Install

Open a new Codex chat and say:

```text
开启 DeepSeek 工人模式。
请调用 DeepSeek API 返回 token usage。
```

## If Something Fails

Run:

```powershell
.\verify-windows.ps1
```

Common problems:

- Node.js is missing: install Node.js LTS.
- `DEEPSEEK_API_KEY` is missing: set the Windows User environment variable.
- Plugin page does not show it: restart Codex completely.
- API call fails after restart: check `config.toml` contains `env_vars = ["DEEPSEEK_API_KEY"]`.

