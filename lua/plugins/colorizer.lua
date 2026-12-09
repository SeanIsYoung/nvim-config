-- Adds coloured highlighting to colour identities.
--
-- For example when you specify an rgb or hex value in your html it will set the background
-- colour of that text to the same colour the value represents.

return {
  "catgoose/nvim-colorizer.lua",
  event = "BufReadPre",
  opts = {},
}
