-- blink.cmp is the completion engine used by lazyvim.
--
-- However it has a problem. The default behaviour is to select the first entry automatically,
-- then pressing `enter` confirms the selection. This typically means that when pressing enter for
-- a new line, you will instead end up accepting whatever snippet was suggested.
--
-- This fixes that issue by disabling the preselect.
-- The documentation on this is here: https://cmp.saghen.dev/configuration/keymap#enter
-- And here: https://cmp.saghen.dev/configuration/completion#list
--
-- ===================================================
--
-- Then we had another issue. I like to just continue typing after selecting a completion, rather
-- than pressing enter to accept the completion. If you just continue typing, it retains the preview,
-- but doesn't carry out any associated actions, like adding the import line for a given type.
--
-- So we need to actively accept the suggestion. The default configuration relies upon me pressing enter
-- to do this. Here we add mappings for Space and some other keys to allow them to accept as well.
--
-- Things are a little more complicated than that though, because by default mapping a key to accept
-- will swallow the key. When what we really want is to accept, and output the key.
-- Hence we had claude right up this function below, that adds a callback to forward the key
-- after the accept action.
--
-- We can't add a mapping for "(", or "{" because lazyvim enables auto-brackets on blink. A nice feature
-- which adds the associated brackets when you accept. If we re-ouptput the key, we would end up with
-- double brackets.

return {
  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      opts.completion = vim.tbl_deep_extend("force", opts.completion or {}, {
        list = { selection = { preselect = false } },
      })

      local function accept_and_type(key)
        return function(cmp)
          if not (cmp.is_menu_visible() and cmp.get_selected_item()) then
            return false -- nothing selected: fall through and type the key
          end
          cmp.accept({
            callback = function()
              -- "m" keeps mappings active, so autopairs still apply
              vim.api.nvim_feedkeys(vim.keycode(key), "m", false)
            end,
          })
          return true -- stop here so fallback doesn't type the key twice
        end
      end

      opts.keymap = opts.keymap or {}
      for _, key in ipairs({ "<Space>", ".", ",", ";", ":", ")", "]", "}" }) do
        opts.keymap[key] = { accept_and_type(key), "fallback" }
      end

      -- Esc cancels only when something is selected, otherwise it behaves normally
      opts.keymap["<Esc>"] = {
        function(cmp)
          if cmp.get_selected_item() then return cmp.cancel() end
        end,
        "fallback",
      }
    end,
  },
}
