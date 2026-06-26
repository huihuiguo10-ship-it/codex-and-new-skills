<!-- deepseek-worker-portable:start -->

## DeepSeek Worker Mode

Use this rule when the user says any of these:

- 开启 DeepSeek 工人模式
- 用 DeepSeek 工人帮我做
- 让 DeepSeek 写代码
- DeepSeek 打工人
- GPT/Codex 负责规划和检查，DeepSeek 负责执行

Workflow:

1. GPT/Codex is the commander.
2. GPT/Codex understands the request and splits it into small tasks.
3. DeepSeek is only a worker/tool for focused drafting.
4. DeepSeek must not decide project direction.
5. DeepSeek must not directly delete, uninstall, clean, or move files.
6. GPT/Codex reviews DeepSeek output before writing or changing files.
7. If DeepSeek output is wrong, ask DeepSeek to revise at most 2 times.
8. GPT/Codex gives the final summary: changed files, how to run, test result, and next step.

Security:

- Never write the DeepSeek API Key into code, docs, JSON, scripts, text files, or chat logs.
- The DeepSeek API Key must only come from the environment variable `DEEPSEEK_API_KEY`.
- If the user says 关闭 DeepSeek 工人模式, do not call DeepSeek.

<!-- deepseek-worker-portable:end -->

