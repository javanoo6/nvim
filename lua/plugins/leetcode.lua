return {
  "kawre/leetcode.nvim",
  cmd = { "Leet", "LeetCookies", "LeetRoadmap" },
  dependencies = {
    "nvim-lua/plenary.nvim",
    "MunifTanjim/nui.nvim",
    "nvim-telescope/telescope.nvim",
  },
  config = function()
    local cache_dir = vim.fn.stdpath("cache") .. "/leetcode"
    -- Optional: Initialize cookie from private module if available
    local private_ok, private = pcall(require, "private")
    if private_ok and type(private) == "table" and type(private.leetcode) == "table" then
      local cookie_file = cache_dir .. "/cookie"
      if vim.fn.filereadable(cookie_file) == 0 then
        local csrf, session = private.leetcode.csrf, private.leetcode.session
        if type(csrf) == "string" and type(session) == "string" then
          vim.fn.mkdir(cache_dir, "p", 448)
          local fd = vim.uv.fs_open(cookie_file, "wx", 384)
          if fd then
            vim.uv.fs_write(fd, ("csrftoken=%s; LEETCODE_SESSION=%s"):format(csrf, session), 0)
            vim.uv.fs_close(fd)
          end
        end
      end
    end

    require("leetcode").setup({
      lang = "java",
      storage = {
        home = vim.fn.expand("~/leetcode"),
      },
      picker = { provider = "telescope" },
      plugins = { non_standalone = true },
    })

    local script = vim.fn.stdpath("config") .. "/scripts/update-leetcode-cookies.sh"
    vim.api.nvim_create_user_command("LeetCookies", function()
      local result = vim.fn.system({ script, cache_dir })
      if vim.v.shell_error ~= 0 then
        vim.notify("Failed: " .. vim.trim(result), vim.log.levels.ERROR)
        return
      end
      vim.notify("LeetCode cookies updated", vim.log.levels.INFO)
    end, { desc = "Refresh LeetCode cookies" })

    require("util.leetcode_roadmap").register_command()
  end,
  keys = {
    { "<leader>Ll", "<cmd>Leet<cr>", desc = "LeetCode menu" },
    { "<leader>Lr", "<cmd>Leet run<cr>", desc = "Run" },
    { "<leader>Ls", "<cmd>Leet submit<cr>", desc = "Submit" },
    { "<leader>Ld", "<cmd>Leet daily<cr>", desc = "Daily" },
    { "<leader>Ln", "<cmd>Leet random<cr>", desc = "Random" },
    { "<leader>Lc", "<cmd>Leet console<cr>", desc = "Console" },
    { "<leader>Li", "<cmd>Leet info<cr>", desc = "Info" },
    { "<leader>Lt", "<cmd>Leet tabs<cr>", desc = "Tabs" },
    { "<leader>Le", "<cmd>Leet list difficulty=easy<cr>", desc = "Easy" },
    { "<leader>Lm", "<cmd>Leet list difficulty=medium<cr>", desc = "Medium" },
    { "<leader>Lh", "<cmd>Leet list difficulty=hard<cr>", desc = "Hard" },
    { "<leader>LR", "<cmd>LeetRoadmap<cr>", desc = "DSA Roadmap" },
    { "<leader>LU", "<cmd>LeetCookies<cr>", desc = "Update cookies" },
  },
}
