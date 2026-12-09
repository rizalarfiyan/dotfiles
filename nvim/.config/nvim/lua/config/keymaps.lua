local map = vim.keymap.set

map("n", "<leader>ww", "<cmd>update<cr>", { desc = "Save file" })
map("n", "<leader>q", "<cmd>confirm q<cr>", { desc = "Quit window" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
