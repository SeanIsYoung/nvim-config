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
-- We have to be careful about brackets though. blink.cmp has a feature `auto-brackets` which will
-- automatically add brackets if appropriate after accepting a completion. Meaning if we try to output
-- a bracket again, we will end up with double brackets. Which isn't what we want.
--
-- The simple solution is to have the brackets `accept` and swallow the key. That way we wouldn't double
-- up. But that wouldn't always work, for example with an array, we might type `arr_var[`. But because
-- an array is a variable in it's own right it, `auto-brackets` wouldn't run. And if we're back to
-- swallowing the key we wouldn't get anything output.
--
-- Technically this isn't much of an issue. Remember our original issue is that the import lines weren't
-- being added. But an array is unlikely to have an import statement associated with it so we don't need
-- to accept.
--
-- While we're at it though, Claude proposed a more complete solution handles both cases so we might as
-- well use that instead. It calls the accept action, and then checks to see if the brackets were
-- inserted. If a bracket was already inserted then it doesn't insert do anything, but if it wasn't,
-- one is added. Tada.

return {
  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      opts.completion = vim.tbl_deep_extend("force", opts.completion or {}, {
        -- Disable preselect. We have to actively select a completion using `Ctrl + N`
        list = { selection = { preselect = false } },
      })

      local function accept_and_type(key, skip_if_bracketed)
        return function(cmp)
          if not (cmp.is_menu_visible() and cmp.get_selected_item()) then
            return false -- nothing selected: fall through and type the key.
          end
          cmp.accept({
            callback = function()
              if skip_if_bracketed then -- only run the check for pair keys.
                local col = vim.api.nvim_win_get_cursor(0)[2]
                local line = vim.api.nvim_get_current_line()
                -- auto-brackets leaves the cursor after the pair (`Info()|`),
                -- so the opening bracket is two characters back
                if col > 1 and line:sub(col - 1, col - 1) == key then
                  -- auto-brackets already added the key, exit early.
                  return
                end
              end

              -- "m" keeps mappings active so autopairs still apply.
              vim.api.nvim_feedkeys(vim.keycode(key), "m", false)
            end,
          })

          -- stop here so fallback doesn't type the key twice.
          -- Falsy outputs indicate a failure and to try the next function.
          return true
        end
      end

      for _, key in ipairs({ "<Space>", ".", ",", ";", ":", ">", ")", "]", "}" }) do
        opts.keymap[key] = { accept_and_type(key), "fallback" }
      end
      for _, key in ipairs({ "<", "(", "[", "{" }) do
        -- enable the check for auto-brackets
        opts.keymap[key] = { accept_and_type(key, true), "fallback" }
      end

      -- Esc cancels only when something is selected, otherwise it behaves normally
      opts.keymap["<Esc>"] = {
        function(cmp)
          if cmp.get_selected_item() then
            return cmp.cancel()
          end
        end,
        "fallback",
      }
    end,
  },
}
