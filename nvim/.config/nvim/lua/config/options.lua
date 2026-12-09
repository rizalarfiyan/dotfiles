-- General editing defaults. LazyVim provides the rest of the baseline options.
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8
vim.opt.confirm = true
vim.opt.clipboard = "unnamedplus"

-- Use rounded floating windows when supported by Neovim 0.11+.
if vim.fn.has("nvim-0.11") == 1 then
  vim.opt.winborder = "rounded"
end
