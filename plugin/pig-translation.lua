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

vim.api.nvim_create_user_command("PigTranslationProvider", function(command)
    require("pig-translation").set_provider(command.args)
end, {
    nargs = "?",
    complete = function()
        return { "deepseek", "chatgpt", "copilot", "gemini", "youdao" }
    end,
    desc = "Show or switch the translation provider",
})

vim.api.nvim_create_user_command("PigTranslationLanguage", function(command)
    require("pig-translation").set_language(command.args)
end, {
    nargs = "?",
    complete = function()
        return { "zh-CN", "en", "ja", "ko", "fr", "de", "es", "ru" }
    end,
    desc = "Show or switch the target language",
})

vim.api.nvim_create_user_command("PigTranslationCacheStats", function()
    require("pig-translation").cache_stats()
end, {
    desc = "Show translation cache statistics",
})

vim.api.nvim_create_user_command("PigTranslationCacheClear", function(command)
    require("pig-translation").cache_clear(command.args)
end, {
    nargs = "?",
    complete = function()
        return { "all", "memory", "disk" }
    end,
    desc = "Clear the translation cache (all, memory or disk)",
})

vim.api.nvim_create_user_command("PigTranslationClipboard", function()
    require("pig-translation").translate_clipboard()
end, {
    desc = "Translate the system clipboard",
})

vim.api.nvim_create_user_command("PigTranslationReplace", function()
    require("pig-translation").translate_replace()
end, {
    desc = "Translate and replace the word under the cursor or Visual selection",
})

vim.api.nvim_create_user_command("PigTranslationGlossary", function()
    require("pig-translation").glossary()
end, {
    desc = "Show the glossary loaded for the current buffer",
})

vim.api.nvim_create_user_command("PigTranslationGlossaryReload", function()
    require("pig-translation").glossary_reload()
end, {
    desc = "Reload the project glossary",
})

vim.api.nvim_create_user_command("PigTranslationReview", function()
    require("pig-translation").review()
end, {
    desc = "Review translatable comments and translate the selected one",
})
