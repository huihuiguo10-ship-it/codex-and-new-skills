# DeepSeek Worker Portable Package State

Generated: 2026-06-25, Asia/Shanghai

## Purpose

This folder is a portable installer package for the current working DeepSeek Worker plugin.

The intended workflow is:

```text
GPT/Codex is the commander. DeepSeek is only the worker.
```

## Source

Current formal plugin source:

```text
C:\Users\edgy\.codex\plugins\deepseek-worker
```

## Package Contents

```text
deepseek-worker-portable\
  plugin\
    deepseek-worker\
      .codex-plugin\
        plugin.json
      skills\
        deepseek-worker\
          SKILL.md
      mcp-server.mjs
      .mcp.json
  installer\
    install-windows.ps1
    uninstall-windows.ps1
    verify-windows.ps1
  templates\
    marketplace.json
    AGENTS.append.md
    config.deepseek-worker.toml
  README_INSTALL.md
  MIGRATION_GUIDE.md
  TESTING_GUIDE.md
  PACKAGE_STATE.md
```

## Security State

- No full DeepSeek API Key is intentionally stored in this package.
- The API Key must be set on the target computer as `DEEPSEEK_API_KEY`.
- The scripts only write the variable name, not the value.
- `node_modules` is not included.
- Old backup folders are not included.
- Old duplicate plugin copies are not included.

## Install Summary

Run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd path\to\deepseek-worker-portable\installer
.\install-windows.ps1
```

Then fully restart Codex.

