# DeepSeek Worker Migration Guide

Use this guide when moving DeepSeek Worker to a new computer.

## 1. Old Computer: Build The Package

On the old computer, the package should contain:

```text
deepseek-worker-portable\
  plugin\
  installer\
  templates\
  README_INSTALL.md
  MIGRATION_GUIDE.md
  TESTING_GUIDE.md
  PACKAGE_STATE.md
```

The zip file should be:

```text
deepseek-worker-portable.zip
```

Do not include old backup folders, old duplicate plugin copies, `node_modules`, or any API Key.

## 2. New Computer: Extract

Extract the folder anywhere, for example:

```text
Desktop\deepseek-worker-portable
```

## 3. New Computer: Install Requirements

Install Node.js LTS from the official Node.js website.

After installing, check in PowerShell:

```powershell
node -v
npm -v
```

## 4. New Computer: Set The Key

Set the DeepSeek API Key as a Windows User environment variable:

```powershell
setx DEEPSEEK_API_KEY "你的DeepSeek Key"
```

Do not save the real Key in any file.

## 5. New Computer: Install Plugin

Run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd path\to\deepseek-worker-portable\installer
.\install-windows.ps1
```

Then completely restart Codex.

## 6. Confirm The Plugin Page

Open the Codex plugin page and search:

```text
DeepSeek Worker
```

or:

```text
deepseek-worker
```

## 7. Confirm DeepSeek API Was Really Called

In a new Codex chat, say:

```text
开启 DeepSeek 工人模式。
请确认 deepseek-worker 插件可用，并调用 DeepSeek API 返回 token usage。
```

Ask Codex to show:

- model
- prompt_tokens
- completion_tokens
- total_tokens
- request success or failure

Do not ask it to show the full API Key.

## 8. How To Read Token Usage

If the request succeeds, Codex should report something like:

```text
model: deepseek-v4-flash
prompt_tokens: number
completion_tokens: number
total_tokens: number
request: success
```

Small tests may spend very little, so the DeepSeek platform balance may not visibly change right away.

