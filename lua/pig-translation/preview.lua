local M = {}

local state = { buf = nil, win = nil, decide = nil }

local function close_window()
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        pcall(vim.api.nvim_win_close, state.win, true)
    end
    state.win = nil
end

local function close_buffer()
    if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
        pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
    end
    state.buf = nil
end

local function close(decision)
    local decide = state.decide
    state.decide = nil
    close_window()
    close_buffer()
    if decide then
        decide(decision)
    end
end

function M.close()
    close("reject")
end

--- @param items table[] { comment = ..., translation = ... }
--- @param opts { on_accept?: fun(), on_reject?: fun(), bufnr?: integer, tick?: integer }
--- @return boolean
function M.show(items, opts)
    opts = opts or {}
    if type(items) ~= "table" or #items == 0 then
        return false
    end

    local lines = {}
    local max_width = 0
    for index, item in ipairs(items) do
        if index > 1 then
            table.insert(lines, "")
        end
        local source = vim.split(item.comment.text or "", "\n", { plain = true })
        local translation = item.target or vim.split(item.translation or "", "\n", { plain = true })
        for _, line in ipairs(source) do
            table.insert(lines, "- " .. line)
            max_width = math.max(max_width, vim.fn.strdisplaywidth("- " .. line))
        end
        for _, line in ipairs(translation) do
            table.insert(lines, "+ " .. line)
            max_width = math.max(max_width, vim.fn.strdisplaywidth("+ " .. line))
        end
    end

    if #lines == 0 then
        return false
    end

    close_window()
    close_buffer()

    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = "diff"

    local width = math.max(36, math.min(max_width + 4, vim.o.columns - 6))
    local height = math.max(3, math.min(#lines, math.max(3, vim.o.lines - 10)))
    local row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1)
    local col = math.max(0, math.floor((vim.o.columns - width) / 2))

    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        style = "minimal",
        border = "rounded",
        title = " PigTranslation preview ",
        title_pos = "center",
        width = width,
        height = height,
        row = row,
        col = col,
    })

    state.buf = buf
    state.win = win
    vim.wo[win].winbar = " <CR> accept    <Esc> reject "
    vim.wo[win].wrap = false
    vim.wo[win].cursorline = true

    local decided = false
    local function decide(decision)
        if decided then
            return
        end
        decided = true
        state.decide = nil
        close_window()
        close_buffer()
        if decision == "accept" and opts.on_accept then
            opts.on_accept()
        elseif decision == "reject" and opts.on_reject then
            opts.on_reject()
        end
    end
    state.decide = decide

    vim.keymap.set("n", "<CR>", function()
        decide("accept")
    end, { buffer = buf, nowait = true, silent = true, desc = "Accept translation" })
    vim.keymap.set("n", "<Esc>", function()
        decide("reject")
    end, { buffer = buf, nowait = true, silent = true, desc = "Reject translation" })
    vim.keymap.set("n", "q", function()
        decide("reject")
    end, { buffer = buf, nowait = true, silent = true, desc = "Reject translation" })

    vim.api.nvim_create_autocmd("BufWipeout", {
        buffer = buf,
        once = true,
        callback = function()
            if not decided then
                decided = true
                state.decide = nil
                state.buf = nil
                state.win = nil
                if opts.on_reject then
                    opts.on_reject()
                end
            end
        end,
    })

    return true
end

return M
