-- ./lua/plugins/overseer.lua

-- Overseer: async build and task runner (Maven, Gradle, Go, Make, npm, shell)
return {
  "stevearc/overseer.nvim",
  cmd = {
    "OverseerOpen",
    "OverseerClose",
    "OverseerToggle",
    "OverseerRun",
    "OverseerShell",
    "OverseerTaskAction",
  },
  keys = {
    { "<leader>Tr", "<cmd>OverseerRun<cr>", desc = "Run task" },
    { "<leader>Tt", "<cmd>OverseerToggle<cr>", desc = "Toggle task list" },
    { "<leader>Ta", "<cmd>OverseerTaskAction<cr>", desc = "Task action" },
    { "<leader>Ts", "<cmd>OverseerShell<cr>", desc = "Run shell task" },
  },
  opts = {
    task_list = {
      direction = "bottom",
      min_height = 12,
      max_height = 20,
    },
  },
}
