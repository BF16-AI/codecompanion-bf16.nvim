local M = {}

local MANIFEST_URL = "https://api.bf16.ai/v1/cli-manifest.json"
local DEFAULT_MODEL = "deepseek/deepseek-v4.1-flash-uncensored"
local MANIFEST_TTL_SEC = 300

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

local cached_manifest = nil
local cached_at = 0

local function format_ctx(tokens)
  if type(tokens) ~= "number" or tokens <= 0 then
    return "1M"
  end
  if tokens >= 1000000 then
    local m = tokens / 1048576
    if math.floor(m) == m then
      return string.format("%dM", m)
    end
    return string.format("%.1fM", tokens / 1000000)
  end
  return string.format("%dK", math.floor(tokens / 1024))
end

--- Convert a `/v1/cli-manifest.json` table into CodeCompanion choices + default model.
---@param manifest table|nil
---@return table choices, string default_model
function M.choices_from_manifest(manifest)
  if type(manifest) ~= "table" or type(manifest.models) ~= "table" or #manifest.models == 0 then
    return DEFAULT_MODELS, DEFAULT_MODEL
  end
  local choices = {}
  local count = 0
  for _, item in ipairs(manifest.models) do
    if type(item) == "table" and type(item.id) == "string" and item.id ~= "" then
      local caps = type(item.capabilities) == "table" and item.capabilities or {}
      local name = type(item.name) == "string" and item.name ~= "" and item.name or item.id
      local ctx = format_ctx(item.context_window)
      choices[item.id] = {
        formatted_name = string.format("%s · %s", name, ctx),
        opts = {
          can_reason = caps.reasoning ~= false,
          can_use_tools = caps.tool_calling ~= false,
          has_vision = caps.vision == true,
        },
      }
      count = count + 1
    end
  end
  if count == 0 then
    return DEFAULT_MODELS, DEFAULT_MODEL
  end
  local defaults = type(manifest.defaults) == "table" and manifest.defaults or {}
  local default_model = type(defaults.flagship) == "string" and choices[defaults.flagship] and defaults.flagship
    or DEFAULT_MODEL
  if not choices[default_model] then
    for id, _ in pairs(choices) do
      default_model = id
      break
    end
  end
  return choices, default_model
end

--- Fetch `/v1/cli-manifest.json` with a 3-second timeout and 5-minute in-memory cache.
--- Silently returns nil if offline, timed out, or curl/json decoding fails.
---@param force_refresh? boolean
---@return table|nil
function M.fetch_manifest(force_refresh)
  local now = os.time()
  if not force_refresh and cached_manifest and (now - cached_at) < MANIFEST_TTL_SEC then
    return cached_manifest
  end
  if not vim or not vim.fn or vim.fn.executable("curl") ~= 1 then
    return nil
  end
  local ok, raw = pcall(function()
    if vim.system then
      local res = vim.system(
        { "curl", "-fsS", "--max-time", "3", "-H", "Accept: application/json", MANIFEST_URL },
        { text = true, timeout = 3500 }
      ):wait()
      if res and res.code == 0 and res.stdout and res.stdout ~= "" then
        return res.stdout
      end
      return nil
    end
    local out = vim.fn.system({
      "curl",
      "-fsS",
      "--max-time",
      "3",
      "-H",
      "Accept: application/json",
      MANIFEST_URL,
    })
    if vim.v.shell_error == 0 and type(out) == "string" and out ~= "" then
      return out
    end
    return nil
  end)
  if not ok or not raw then
    return nil
  end
  local decoded_ok, decoded = pcall(vim.json.decode, raw)
  if not decoded_ok or type(decoded) ~= "table" or type(decoded.models) ~= "table" then
    return nil
  end
  cached_manifest = decoded
  cached_at = now
  return decoded
end

--- Build a codecompanion.nvim HTTP adapter for bf16.ai.
---@param opts? table Optional overrides passed to adapters.extend("openai_compatible", ...)
---@return table
function M.adapter(opts)
  local manifest = M.fetch_manifest(false)
  local live_choices, default_model = M.choices_from_manifest(manifest)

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
        default = default_model,
        choices = function()
          local fresh = M.fetch_manifest(false)
          if fresh then
            local updated = M.choices_from_manifest(fresh)
            return updated
          end
          return live_choices
        end,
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
