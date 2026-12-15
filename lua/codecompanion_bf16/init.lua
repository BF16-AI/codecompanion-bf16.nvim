local M = {}

local DEFAULT_MODELS = {
  ["deepseek/deepseek-v4.1-flash-uncensored"] = {
    formatted_name = "DeepSeek V4.1 Flash 1214 (Uncensored · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["deepseek/deepseek-v4.1-flash-uncensored-fast"] = {
    formatted_name = "DeepSeek V4.1 Flash (Uncensored Fast · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["bf16/deepseek-v4.1-flash-1017-exl3-2.5bpw"] = {
    formatted_name = "DeepSeek V4.1 Flash 1017 EXL3 2.5bpw (bf16 · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["qwen/qwen4-35b-a3b-uncensored"] = {
    formatted_name = "Qwen4 35B-A3B (Uncensored · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["zai-org/glm-5.3-flash-uncensored"] = {
    formatted_name = "GLM-5.3 Flash Vision (Uncensored · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["zai-org/glm-5.3-uncensored"] = {
    formatted_name = "GLM-5.3 Flagship (Uncensored · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = false },
  },
  ["moonshotai/kimi-k3.1-pro-uncensored"] = {
    formatted_name = "Kimi K3.1 Pro (Uncensored · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["bf16/auto"] = {
    formatted_name = "bf16/auto (Smart Router · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["bf16/auto:fast"] = {
    formatted_name = "bf16/auto:fast (Smart Router · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["bf16/auto:coding"] = {
    formatted_name = "bf16/auto:coding (Smart Router · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
  ["bf16/auto:reasoning"] = {
    formatted_name = "bf16/auto:reasoning (Smart Router · 1M)",
    opts = { can_reason = true, can_use_tools = true, has_vision = true },
  },
}

--- Build a codecompanion.nvim HTTP adapter for bf16.ai.
---@param opts? table Optional overrides passed to adapters.extend("openai_compatible", ...)
---@return table
function M.adapter(opts)
  local base = {
    name = "bf16",
    formatted_name = "bf16.ai",
    url = "https://api.bf16.ai/v1/chat/completions",
    env = {
      url = "https://api.bf16.ai",
      api_key = "BF16_API_KEY",
      chat_url = "/v1/chat/completions",
      models_endpoint = "/v1/models",
    },
    schema = {
      model = {
        default = "deepseek/deepseek-v4.1-flash-uncensored",
        choices = DEFAULT_MODELS,
      },
      reasoning_effort = {
        order = 2,
        mapping = "parameters",
        type = "string",
        optional = true,
        default = nil,
        desc = "Reasoning effort level supported by bf16.ai models.",
        choices = { "off", "none", "low", "medium", "high", "xhigh", "max" },
      },
    },
  }
  if opts then
    base = vim.tbl_deep_extend("force", base, opts)
  end
  return require("codecompanion.adapters").extend("openai_compatible", base)
end

return M
