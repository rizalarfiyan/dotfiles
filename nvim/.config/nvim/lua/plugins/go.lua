-- Small Go quality-of-life additions on top of LazyVim's lang.go extra.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        gopls = {
          settings = {
            gopls = {
              gofumpt = true,
              staticcheck = true,
              analyses = { unusedparams = true, shadow = true },
            },
          },
        },
      },
    },
  },
}
