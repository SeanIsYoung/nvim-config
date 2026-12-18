--[[
-- The dotnet extra provided by LazyVim uses omnisharp and csharpier.
--
-- First CSharpier. We don't want this because it is opionated. There is no
-- way to match it to the style of an existing project. So we disable it.
--
-- Second. Omnisharp. For whatever reason with my configuration, it refuses
-- to respect the .editorconfig file. So we have disabled that too and
-- replaced it with roslyn.nvim. Currently using Roslyn basically requires
-- that package. Hopefully someday we won't need it. But for now it works.
--
-- Roslyn doesn't do wrapping either. So we've kept roslyn for the analysis
-- and linting. But to get wrapping support we had to resort to resharper's
-- cli implementation `jb cleanupcode`. This is a JetBrains tool, so the
-- less we use it the better. But it works. If you target the solution it
-- takes forever to analyse everything, on the order of 16 seconds. Targeting
-- the file directly reduces it down to 6 seconds. So better, but still slow.
-- But it gives us all the formatting we want.
--
-- TODO: Roslynator
-- A better solution for formatting. There are extensions you can add to roslyn
-- to enable additional features, including line wrapping. Which is what we
-- want. I just couldn't be bothered enabling it right now.
--
-- TODO: Update to easydotnet.
-- What we have works. But easydotnet seems to add more features and integrations.
-- Plus hopefully at some point roslyn.nvim will be replaced with nvim-lspconfig.
-- Try switching to easydotnet.
--
-- https://github.com/GustavEikaas/easy-dotnet.nvim
-- https://github.com/LazyVim/LazyVim/pull/6730 - pull request adding it as an extra to lazyvim.
-- https://github.com/mogggen/LazyVim/pull/1/changes - someone else's custom implementation.
--]]

return {
  {
    "stevearc/conform.nvim",
    opts = {
      default_format_opts = { timeout_ms = 120000 },
      formatters_by_ft = { cs = { "resharper" } },
      formatters = {
        resharper = {
          command = "jb",
          stdin = false,
          tmpfile_format = false,
          args = function(_, ctx)
            local args = { "cleanupcode" }
            vim.list_extend(args, {
              "--profile=Built-in: Reformat Code",
              "--no-build",
              "--no-restore",
              vim.fs.normalize(ctx.filename),
            })
            return args
          end,
        },
      },
    },
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        omnisharp = { enabled = false },
      },
    },
  },

  -- Registry that provides the `roslyn` package
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      -- When we provide additional registries we must also provide the default one.
      opts.registries = opts.registries or { "github:mason-org/mason-registry" }
      table.insert(opts.registries, "github:Crashdummyy/mason-registry")

      -- We don't want csharpier anymore. But it's included by the dotnet extra.
      opts.ensure_installed = vim.tbl_filter(function(pkg)
        return pkg ~= "csharpier"
      end, opts.ensure_installed or {})

      -- Instead of omnisharp we want roslyn.
      table.insert(opts.ensure_installed, "roslyn")
    end,
  },

  {
    "seblyng/roslyn.nvim",
    ft = "cs",
    ---@module 'roslyn.config'
    ---@type RoslynNvimConfig
    opts = {},
    init = function()
      vim.lsp.config("roslyn", {
        -- an attempt to have it automatically detect new files, otherwise you just have to use:
        -- `:lsp restart`
        -- I don't think this has really fixed anything though.
        capabilities = {
          workspace = {
            didChangeWatchedFiles = { dynamicRegistration = true },
          },
        },
        settings = {
          ["csharp|completion"] = {
            dotnet_show_completion_items_from_unimported_namespaces = true,
            dotnet_show_name_completion_suggestions = true,
          },
          ["csharp|background_analysis"] = {
            dotnet_analyzer_diagnostics_scope = "openFiles",
            dotnet_compiler_diagnostics_scope = "openFiles",
          },
        },
      })
    end,
  },
}
