local config_module = require("pig-translation.config")
local comments = require("pig-translation.comments")
local dictionary = require("pig-translation.providers.dictionary")
local engine = require("pig-translation.engine")
local selection = require("pig-translation.selection")
local ui = require("pig-translation.ui")
local util = require("pig-translation.util")
local dict = require("pig-translation.dict")

local M = {
    _configured = false,
    _request_id = 0,
    _hover_id = 0,
    last_result = nil,
    version = "0.5.0",
}

local mouse_move = vim.api.nvim_replace_termcodes("<MouseMove>", true, false, true)
local left_release = vim.api.nvim_replace_termcodes("<LeftRelease>", true, false, true)
local input_namespace = vim.api.nvim_create_namespace("pig-translation-input")
local saved_mousemoveevent

local function anchor_from_mouse()
    local position = vim.fn.getmousepos()
    if position.winid and position.winid ~= 0 and vim.api.nvim_win_is_valid(position.winid) then
        return {
            window = position.winid,
            row = math.max(0, position.line - 1),
            column = math.max(0, position.column - 1),
        }
    end
end

local function should_lookup_ipa(text, options)
    if not options.dictionary.enabled or not util.is_english_word(text) then
        return false
    end
    local source = options.source_lang:lower()
    return source == "auto" or source:match("^en") ~= nil
end

local function local_lookup(text, options)
    if not options.local_dictionary.enabled or text:find("%s") then
        return nil
    end
    if not options.target_lang:lower():match("^zh") then
        return nil
    end
    return dict.lookup(text:lower())
end

local function active_visual_mode()
    local mode = vim.fn.mode()
    return mode == "v" or mode == "V" or mode == "\22"
end

local function apply_keymaps()
    if M._config.keymaps.normal then
        vim.keymap.set("n", M._config.keymaps.normal, function()
            M.translate_cursor()
        end, { desc = "Translate word under cursor" })
    end
    if M._config.keymaps.visual then
        vim.keymap.set("x", M._config.keymaps.visual, function()
            M.translate_visual()
        end, { desc = "Translate Visual selection" })
    end

    local comment_config = M._config.comment_translation
    if comment_config.enabled then
        if M._config.keymaps.comment then
            vim.keymap.set("n", M._config.keymaps.comment, function()
                M.translate_comment()
            end, { desc = "Translate code comment" })
            vim.keymap.set("x", M._config.keymaps.comment, function()
                M.translate_comment()
            end, { desc = "Translate code comments in selection" })
        end
        if M._config.keymaps.comments then
            vim.keymap.set("n", M._config.keymaps.comments, function()
                M.translate_comments()
            end, { desc = "Translate all Chinese comments in buffer" })
        end
    end
end

function M._on_input(character)
    if character == mouse_move and M._config.hover.enabled then
        M._hover_id = M._hover_id + 1
        local hover_id = M._hover_id
        -- vim.on_key can run in a fast event. Update request state immediately,
        -- but defer floating-window changes to Neovim's scheduled context.
        M._request_id = M._request_id + 1
        local close_request_id = M._request_id
        vim.schedule(function()
            if close_request_id == M._request_id then
                ui.close()
            end
        end)

        vim.defer_fn(function()
            local mode = vim.api.nvim_get_mode().mode
            if hover_id ~= M._hover_id or not M._config.hover.enabled or mode ~= "n" then
                return
            end

            local anchor = anchor_from_mouse()
            if not anchor then
                return
            end
            local text = selection.word_at_position(anchor.window, anchor.row, anchor.column)
            if text then
                M.translate(text, { anchor = anchor, origin = "hover" })
            end
        end, M._config.hover.delay_ms)
        return
    end

    if character == left_release and M._config.mouse_selection.enabled then
        vim.schedule(function()
            if active_visual_mode() then
                M.translate_visual({ anchor = anchor_from_mouse(), origin = "mouse-selection" })
            end
        end)
    end
end

local function configure_input_handler()
    if M._config.hover.enabled then
        -- Required for <MouseMove> events. We use vim.on_key instead of a mapping,
        -- so existing user mappings keep receiving the mouse event too. Remember
        -- the previous value and restore it when hover is disabled.
        if saved_mousemoveevent == nil then
            saved_mousemoveevent = vim.o.mousemoveevent
        end
        vim.o.mousemoveevent = true
    elseif saved_mousemoveevent ~= nil then
        vim.o.mousemoveevent = saved_mousemoveevent
        saved_mousemoveevent = nil
    end

    if M._config.hover.enabled or M._config.mouse_selection.enabled then
        vim.on_key(M._on_input, input_namespace)
    else
        vim.on_key(nil, input_namespace)
    end
end

local function configure_highlights()
    vim.api.nvim_set_hl(0, "PigTranslationLabel", { default = true, link = "Title" })
end

function M.setup(options)
    M._config = config_module.build(options)
    M._configured = true
    configure_highlights()
    apply_keymaps()
    configure_input_handler()
    comments.setup(M._config)
    engine.configure(M._config)
    if M._config.lsp_code_action then
        require("pig-translation.lsp").setup()
    end
    if M._config.local_dictionary.enabled and M._config.local_dictionary.user_file then
        dict.load_user(M._config.local_dictionary.user_file)
    end
    return M
end

local function ensure_setup()
    if not M._configured then
        M.setup({})
    end
end

local provider_names = { "deepseek", "chatgpt", "copilot", "gemini", "youdao" }
local language_names = { "zh-CN", "en", "ja", "ko", "fr", "de", "es", "ru" }

local function refresh_after_config()
    comments.setup(M._config)
    engine.configure(M._config)
end

function M.translate(text, context)
    ensure_setup()
    context = context or {}
    text = util.normalize_text(text or "")
    if text == "" then
        util.notify("No text to translate", vim.log.levels.WARN)
        return
    end

    local options = vim.tbl_deep_extend("force", {}, M._config, {
        source_lang = context.source_lang or M._config.source_lang,
        target_lang = context.target_lang or M._config.target_lang,
    })
    if not engine.has_provider(options.provider) then
        util.notify(
            "Unknown translation provider: " .. tostring(options.provider),
            vim.log.levels.ERROR
        )
        return
    end

    M._request_id = M._request_id + 1
    local request_id = M._request_id

    local cached = engine.get(text, options, "word")
    if cached then
        M.last_result = cached
        ui.show_result(cached, context.anchor, options)
        return
    end

    local entry = local_lookup(text, options)
    if entry then
        local result = {
            text = text,
            phonetic = entry.ipa,
            translation = entry.zh,
            detected_source_lang = "en",
        }
        engine.remember(text, options, "word", result)
        M.last_result = result
        ui.show_result(result, context.anchor, options)
        return
    end

    local ipa_pending = should_lookup_ipa(text, options)
    local ipa_ready = not ipa_pending
    local ipa_value = nil
    local result = nil

    local function show_result()
        if request_id ~= M._request_id or not result then
            return
        end
        if ipa_pending and not ipa_ready then
            result.phonetic = "查询中…"
        end
        M.last_result = result
        ui.show_result(result, context.anchor, options)
    end

    if ipa_pending then
        dictionary.lookup(text, options, function(phonetic)
            if request_id ~= M._request_id then
                return
            end
            ipa_ready = true
            ipa_value = phonetic
            if result then
                result.phonetic = phonetic or "—"
                show_result()
            end
        end)
    end

    ui.show_loading(context.anchor, options)

    local streamed = ""
    local last_ui = 0
    engine.request(text, options, {
        flavor = "word",
        channel = "popup",
        cancel_previous = true,
        stream = options.stream.enabled,
        on_delta = function(delta)
            if request_id ~= M._request_id then
                return
            end
            streamed = streamed .. delta
            local now = math.floor(vim.uv.hrtime() / 1000000)
            if now - last_ui >= 80 then
                last_ui = now
                ui.show_result({
                    text = text,
                    phonetic = "查询中…",
                    translation = streamed,
                    detected_source_lang = options.source_lang,
                }, context.anchor, options)
            end
        end,
    }, function(response, translate_error)
        if request_id ~= M._request_id then
            return
        end
        if translate_error then
            ui.close()
            local hint = ""
            if
                options.local_dictionary.enabled
                and util.is_english_word(text)
                and options.target_lang:lower():match("^zh")
            then
                hint = "（该词不在本地词库中）"
            end
            util.notify(translate_error .. hint, vim.log.levels.ERROR)
            return
        end

        result = {
            text = text,
            phonetic = ipa_ready and (ipa_value or "—") or "查询中…",
            translation = response.translation,
            detected_source_lang = response.detected_source_lang or options.source_lang,
        }
        show_result()
    end)
end

function M.translate_cursor()
    ensure_setup()
    local text = selection.word_under_cursor(0)
    if not text then
        util.notify("No English word under cursor", vim.log.levels.WARN)
        return
    end
    M.translate(text, { origin = "cursor" })
end

function M.translate_visual(context)
    ensure_setup()
    if not active_visual_mode() then
        util.notify("Make a Visual selection first", vim.log.levels.WARN)
        return
    end

    local text = selection.visual_text()
    if not text or text == "" then
        util.notify("No selected text to translate", vim.log.levels.WARN)
        return
    end

    vim.cmd("normal! <Esc>")
    M.translate(text, context or { origin = "visual" })
end

function M.translate_from_command(text)
    ensure_setup()
    if text and util.trim(text) ~= "" then
        M.translate(text, { origin = "command" })
    elseif active_visual_mode() then
        M.translate_visual()
    else
        M.translate_cursor()
    end
end

function M.set_provider(name)
    ensure_setup()
    if name == nil or name == "" then
        vim.ui.select(provider_names, { prompt = "PigTranslation provider" }, function(choice)
            if choice then
                M.set_provider(choice)
            end
        end)
        return M._config.provider
    end
    name = util.trim(tostring(name)):lower()
    if not engine.has_provider(name) then
        util.notify("Unknown provider: " .. tostring(name), vim.log.levels.ERROR)
        return M._config.provider
    end
    M._config.provider = name
    refresh_after_config()
    util.notify("PigTranslation provider: " .. name, vim.log.levels.INFO)
    return name
end

function M.set_language(target, source)
    ensure_setup()
    if target == nil or target == "" then
        vim.ui.select(
            language_names,
            { prompt = "PigTranslation target language" },
            function(choice)
                if choice then
                    M.set_language(choice, source)
                end
            end
        )
        return M._config.target_lang
    end
    target = util.trim(tostring(target))
    if target == "" then
        return M._config.target_lang
    end
    M._config.target_lang = target
    M._config.comment_translation.target_lang = target
    if source ~= nil and util.trim(tostring(source)) ~= "" then
        M._config.source_lang = util.trim(tostring(source))
    end
    refresh_after_config()
    util.notify("PigTranslation target language: " .. target, vim.log.levels.INFO)
    return target
end

function M.cache_stats()
    ensure_setup()
    local stats = engine.cache_stats(M._config)
    util.notify(
        string.format(
            "PigTranslation cache: memory %d/%d, disk %d/%d",
            stats.memory,
            stats.max_memory,
            stats.disk,
            stats.max_disk
        ),
        vim.log.levels.INFO
    )
    return stats
end

function M.cache_clear(scope)
    ensure_setup()
    scope = scope and util.trim(tostring(scope)):lower() or "all"
    if scope == "" then
        scope = "all"
    end
    if scope ~= "all" and scope ~= "memory" and scope ~= "disk" then
        util.notify("cache scope must be all, memory or disk", vim.log.levels.WARN)
        return
    end
    engine.cache_clear(M._config, scope)
    util.notify("PigTranslation cache cleared: " .. scope, vim.log.levels.INFO)
end

function M.glossary()
    ensure_setup()
    local info = require("pig-translation.glossary").load(vim.api.nvim_get_current_buf(), M._config)
    if not info or info.count == 0 then
        util.notify("No project glossary found", vim.log.levels.INFO)
        return nil
    end
    local terms = {}
    for _, term in ipairs(info.terms) do
        table.insert(terms, term.source .. "=" .. term.target)
    end
    util.notify(
        string.format("Glossary (%s): %s", info.path, table.concat(terms, "; ")),
        vim.log.levels.INFO
    )
    return info
end

function M.glossary_reload()
    require("pig-translation.glossary").reset()
    return M.glossary()
end

function M.translate_clipboard()
    ensure_setup()
    local text = vim.fn.getreg("+")
    if type(text) ~= "string" or util.trim(text) == "" then
        util.notify("Clipboard is empty", vim.log.levels.WARN)
        return
    end
    M.translate(text, { origin = "clipboard" })
end

local function visual_replace_range()
    local mode = vim.fn.mode()
    if mode ~= "v" and mode ~= "V" and mode ~= "\22" then
        return nil
    end
    local text = selection.visual_text()
    vim.cmd("normal! <Esc>")
    if not text or text == "" then
        return nil, "No selected text to replace"
    end
    if mode == "\22" then
        return nil, "blockwise replace is not supported"
    end
    local start_pos = vim.fn.getpos("'<")
    local end_pos = vim.fn.getpos("'>")
    local start_row, start_col = start_pos[2] - 1, start_pos[3] - 1
    local end_row = end_pos[2] - 1
    local end_col
    if mode == "V" then
        start_col = 0
        local line = vim.api.nvim_buf_get_lines(0, end_row, end_row + 1, false)[1] or ""
        end_col = #line
    else
        end_col = end_pos[3]
    end
    return {
        text = text,
        start_row = start_row,
        start_col = start_col,
        end_row = end_row,
        end_col = end_col,
    }
end

function M.translate_replace()
    ensure_setup()
    local bufnr = vim.api.nvim_get_current_buf()
    local tick = vim.api.nvim_buf_get_changedtick(bufnr)
    local target, range_error = visual_replace_range()
    if range_error then
        util.notify(range_error, vim.log.levels.WARN)
        return
    end
    if not target then
        local word = selection.word_range_under_cursor(0)
        if not word then
            util.notify("No English word under cursor", vim.log.levels.WARN)
            return
        end
        target = {
            text = word.text,
            start_row = word.row,
            start_col = word.start_col,
            end_row = word.row,
            end_col = word.end_col,
        }
    end

    local options = vim.tbl_deep_extend("force", {}, M._config, {
        source_lang = M._config.source_lang,
        target_lang = M._config.target_lang,
    })

    local function replace_with(translation)
        if vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
            util.notify("The buffer changed while translating; not replacing", vim.log.levels.WARN)
            return
        end
        local lines = vim.split(translation, "\n", { plain = true })
        local ok, replace_error = pcall(
            vim.api.nvim_buf_set_text,
            bufnr,
            target.start_row,
            target.start_col,
            target.end_row,
            target.end_col,
            lines
        )
        if not ok then
            util.notify("Replace failed: " .. tostring(replace_error), vim.log.levels.ERROR)
            return
        end
        util.notify("Replaced with translation", vim.log.levels.INFO)
    end

    local entry = local_lookup(target.text, options)
    if entry then
        replace_with(entry.zh)
        return
    end

    engine.request(target.text, options, {
        flavor = "word",
        channel = "replace",
        cancel_previous = true,
        stream = false,
    }, function(response, translate_error)
        if translate_error then
            util.notify(translate_error, vim.log.levels.ERROR)
            return
        end
        local translation = type(response) == "table" and response.translation or nil
        if type(translation) ~= "string" or util.trim(translation) == "" then
            util.notify("Empty translation", vim.log.levels.WARN)
            return
        end
        replace_with(translation)
    end)
end

function M.translate_comment(context)
    ensure_setup()
    return comments.translate_at_cursor(context)
end

function M.translate_comments()
    ensure_setup()
    return comments.translate_buffer()
end

function M.check_comments(options)
    ensure_setup()
    return comments.check(options)
end

function M.review()
    ensure_setup()
    local bufnr = vim.api.nvim_get_current_buf()
    local items = comments.review_items(bufnr)
    if #items == 0 then
        util.notify("No translatable comments in this buffer", vim.log.levels.INFO)
        return
    end
    vim.ui.select(items, {
        prompt = "PigTranslation review",
        format_item = function(item)
            return item.label
        end,
    }, function(choice)
        if not choice then
            return
        end
        if vim.api.nvim_buf_is_valid(bufnr) then
            vim.api.nvim_set_current_buf(bufnr)
            local line = vim.api.nvim_buf_get_lines(bufnr, choice.lnum - 1, choice.lnum, false)[1]
                or ""
            local col = math.min(choice.col, #line)
            vim.api.nvim_win_set_cursor(0, { choice.lnum, col })
        end
        M.translate_comment({ origin = "review" })
    end)
end

function M.comment_mode()
    ensure_setup()
    return comments.mode()
end

function M.set_comment_mode(mode)
    ensure_setup()
    return comments.set_mode(mode)
end

function M.close()
    M._request_id = M._request_id + 1
    ui.close()
end

return M
