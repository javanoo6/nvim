local M = {}

local generation = 0

function M.restart()
  generation = generation + 1
  local current_generation = generation
  vim.lsp.enable("pyright", false)
  -- A venv switch must not reuse a client launched with the old interpreter.
  for _, client in ipairs(vim.lsp.get_clients({ name = "pyright" })) do
    client:stop(true)
  end
  vim.defer_fn(function()
    -- A newer virtualenv activation supersedes this delayed restart.
    if generation == current_generation then
      vim.lsp.enable("pyright")
    end
  end, 100)
end

return M
