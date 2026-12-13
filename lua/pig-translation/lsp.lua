local M = {}

local installed = false
local pending = nil

--- Build the extra item shown in the LSP code-action picker.
--- @param bufnr integer
--- @param client_id? integer
--- @return { action: table, ctx: table }
function M.action(bufnr, client_id)
    return {
        action = {
            title = "PigTranslation: Translate comment",
            kind = "quickfix",
        },
        ctx = {
            bufnr = bufnr,
            client_id = client_id or 0,
            pig_translation = true,
        },
    }
end

--- Add the PigTranslation action to a code-action item list.
--- @param items table[]
--- @param bufnr integer
--- @param client_id? integer
--- @return table[]
function M._append(items, bufnr, client_id)
    items = items or {}
    for _, item in ipairs(items) do
        if type(item) == "table" and item.ctx and item.ctx.pig_translation then
            return items
        end
    end
    table.insert(items, M.action(bufnr, client_id))
    return items
end

function M.setup()
    if installed then
        return
    end
    installed = true

    local original_code_action = vim.lsp.buf.code_action
    vim.lsp.buf.code_action = function(opts)
        -- The LSP response is asynchronous: keep the vim.ui.select wrapper
        -- installed until the code-action picker actually opens (or timeout).
        if pending then
            return original_code_action(opts)
        end

        local original_select = vim.ui.select
        local token = {}
        local wrapped
        pending = token

        local function restore()
            if pending ~= token then
                return
            end
            pending = nil
            if vim.ui.select == wrapped then
                vim.ui.select = original_select
            end
        end

        wrapped = function(items, select_opts, on_choice)
            if pending ~= token then
                return original_select(items, select_opts, on_choice)
            end
            if not (select_opts and select_opts.kind == "codeaction") then
                return original_select(items, select_opts, on_choice)
            end
            restore()

            if type(items) == "table" and #items > 0 and items[1].action and items[1].ctx then
                local bufnr = items[1].ctx.bufnr or vim.api.nvim_get_current_buf()
                local ok, eligible = pcall(require("pig-translation.comments").eligible, bufnr)
                if ok and eligible then
                    local enriched = vim.deepcopy(items)
                    M._append(enriched, bufnr, items[1].ctx.client_id)
                    return original_select(enriched, select_opts, function(choice)
                        if choice and choice.ctx and choice.ctx.pig_translation then
                            require("pig-translation").translate_comment({ origin = "code_action" })
                            return
                        end
                        return on_choice(choice)
                    end)
                end
            end
            return original_select(items, select_opts, on_choice)
        end

        vim.ui.select = wrapped
        vim.defer_fn(restore, 10000)

        local ok, err = pcall(original_code_action, opts)
        if not ok then
            restore()
            error(err)
        end
    end
end

return M
