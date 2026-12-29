return {
  { "catppuccin/nvim", name = "catppuccin", opts = { flavour = "frappe", term_colors = true } },
  -- Use the full name: plain "catppuccin" picks Neovim's bundled theme, which
  -- ignores the flavour set above.
  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin-frappe" } },
}
