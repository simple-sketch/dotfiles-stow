-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Keep editing quiet by default. Formatting remains available manually with
-- <leader>cf, but saving a file never formats it.
vim.g.autoformat = false

-- Disable every animation implemented through Snacks.
vim.g.snacks_animate = false

-- Diagnostic display is opt-in with <leader>ud.
vim.diagnostic.enable(false)

-- Neovide (GUI) only; the terminal is unaffected.
if vim.g.neovide then
  -- Bold weight, no `:hNN`, so Neovide uses its default font size.
  -- Full hinting snaps glyphs to pixels, for sharper text on a 1x display.
  vim.o.guifont = "JetBrainsMono Nerd Font:b:#h-full"
  vim.o.linespace = 4 -- extra pixels between lines
  vim.g.neovide_text_contrast = 0.8 -- default 0.5

  -- Keep text off the window edges.
  vim.g.neovide_padding_top = 8
  vim.g.neovide_padding_bottom = 8
  vim.g.neovide_padding_left = 10
  vim.g.neovide_padding_right = 10

  -- Ctrl-Shift-V pastes from the system clipboard, as in a terminal.
  vim.keymap.set({ "n", "x" }, "<C-S-v>", '"+p', { desc = "Paste from clipboard" })
  vim.keymap.set({ "i", "c" }, "<C-S-v>", "<C-r>+", { desc = "Paste from clipboard" })
end
