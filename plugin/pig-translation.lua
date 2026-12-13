if vim.g["loaded_pig-translation"] == 1 then
  return
end
vim.g["loaded_pig-translation"] = 1

vim.api.nvim_create_user_command("PigTranslation", function(command)
  require("pig-translation").translate_from_command(command.args)
end, {
  nargs = "?",
  desc = "Translate text, a Visual selection, or the word under the cursor",
})

vim.api.nvim_create_user_command("PigTranslationClose", function()
  require("pig-translation").close()
end, {
  desc = "Close the PigTranslation floating window",
})

vim.api.nvim_create_user_command("PigTranslationComment", function(command)
  local context
  if command.range > 0 then
    context = { range = { command.line1 - 1, command.line2 - 1 }, origin = "range" }
  end
  require("pig-translation").translate_comment(context)
end, {
  range = true,
  desc = "Translate the code comment under the cursor or in the given range",
})

vim.api.nvim_create_user_command("PigTranslationComments", function()
  require("pig-translation").translate_comments()
end, {
  desc = "Translate all translatable comments in the current buffer",
})

vim.api.nvim_create_user_command("PigTranslationCommentMode", function(command)
  require("pig-translation").set_comment_mode(command.args)
end, {
  nargs = "?",
  complete = function()
    return { "auto", "manual", "toggle", "off" }
  end,
  desc = "Show or set the comment translation mode",
})

vim.api.nvim_create_user_command("PigTranslationCommentsCheck", function()
  require("pig-translation").check_comments({ open = true })
end, {
  desc = "List translatable comments in the quickfix list",
})
