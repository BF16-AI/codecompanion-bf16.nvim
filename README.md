# codecompanion-bf16.nvim

Community HTTP adapter for [codecompanion.nvim](https://github.com/olimorris/codecompanion.nvim) connecting Neovim directly to **[bf16.ai](https://bf16.ai)** — 1M-context uncensored open-weight coding models with strict Zero Data Retention (ZDR) and pay-as-you-go prepaid billing.

## Features

- **Uniform 1,048,576-token context window** across all 7 open-weight models (`deepseek/deepseek-v4.1-flash-uncensored` 1214, `deepseek/deepseek-v4.1-flash-uncensored-fast` 1214 Fast, `qwen/qwen4-35b-a3b-uncensored`, `zai-org/glm-5.3-flash-uncensored`, `zai-org/glm-5.3-uncensored`, `zai-org/glm-5.4-uncensored` (slower output than GLM-5.3), `moonshotai/kimi-k3.1-pro-uncensored`) plus `bf16/auto*` smart routers.
- **Zero Data Retention**: prompts, diffs, and completions are never logged or used for training.
- **Native parallel tool calling & 6-level `reasoning_effort`** (`off`, `low`, `medium`, `high`, `xhigh`, `max`). GLM-5.4 has three levels: `low` (default), `high` and `max`.

## Installation (lazy.nvim)

```lua
{
  "olimorris/codecompanion.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-treesitter/nvim-treesitter",
    "BF16-AI/codecompanion-bf16.nvim",
  },
  opts = {
    adapters = {
      http = {
        bf16 = function()
          return require("codecompanion_bf16").adapter()
        end,
      },
    },
    interactions = {
      chat = { adapter = "bf16" },
      inline = { adapter = "bf16" },
    },
  },
}
```

Set your API key from [bf16.ai/dashboard/keys](https://bf16.ai/dashboard/keys):

```bash
export BF16_API_KEY="sk-bf16-v1-..."
```

## Links

- Website & Docs: https://bf16.ai/docs
- Live Pricing & Benchmarks: https://bf16.ai/benchmarks
- Live Model Catalog: https://api.bf16.ai/v1/models
