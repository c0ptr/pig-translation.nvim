local util = require("pig-translation.util")

local M = {}

local cache = {}

local function project_root(bufnr)
    local name = vim.api.nvim_buf_get_name(bufnr)
    if name ~= "" and not name:match("^%a[%w+.-]*://") then
        local ok_name, name_root = pcall(vim.fs.root, name, { ".git" })
        if ok_name and name_root then
            return name_root
        end
    end
    local ok, root = pcall(vim.fs.root, bufnr, { ".git" })
    if ok and root then
        return root
    end
    return vim.fn.getcwd()
end

local function add_term(terms, source, target)
    source = util.trim(tostring(source or ""))
    target = util.trim(tostring(target or ""))
    if source ~= "" and target ~= "" and source ~= target then
        terms[#terms + 1] = { source = source, target = target }
    end
end

local function parse_terms(data, options)
    local terms = {}
    if type(data) ~= "table" then
        return terms
    end

    if vim.islist(data) then
        for _, entry in ipairs(data) do
            if type(entry) == "table" then
                add_term(
                    terms,
                    entry.source or entry.from or entry[1],
                    entry.target or entry.to or entry[2]
                )
            elseif type(entry) == "string" then
                local source, target = entry:match("^(.-)%s*=%s*(.+)$")
                add_term(terms, source, target)
            end
        end
    else
        for source, target in pairs(data) do
            if type(source) == "string" and type(target) == "string" then
                add_term(terms, source, target)
            end
        end
    end

    table.sort(terms, function(left, right)
        return left.source < right.source
    end)
    local limit = math.max(0, options.max_entries or 200)
    while #terms > limit do
        table.remove(terms)
    end
    return terms
end

local function build_prompt(terms, options)
    local parts = {}
    local chars = 0
    local limit = math.max(0, options.max_chars or 4000)
    for _, term in ipairs(terms) do
        local piece = term.source .. "=" .. term.target
        if chars + #piece > limit then
            break
        end
        parts[#parts + 1] = piece
        chars = chars + #piece + 2
    end
    if #parts == 0 then
        return nil
    end
    return "Glossary: always use these exact translations: " .. table.concat(parts, "; ") .. "."
end

local function cache_key(path, stat)
    return path .. ":" .. tostring(stat.mtime.sec) .. ":" .. tostring(stat.size)
end

--- Load the project glossary for a buffer.
--- @param bufnr integer
--- @param options table
--- @return { path: string, terms: table[], prompt: string|nil, count: integer, hash: string }|nil
function M.load(bufnr, options)
    local settings = options and options.glossary or {}
    if not settings.enabled then
        return nil
    end

    local root = project_root(bufnr or 0)
    for _, file in ipairs(settings.files or {}) do
        local path = file
        if not path:match("^/") and not path:match("^~") then
            path = root .. "/" .. path
        end
        path = vim.fn.fnamemodify(vim.fn.expand(path), ":p")
        local stat = vim.uv.fs_stat(path)
        if stat then
            local key = cache_key(path, stat)
            if cache[key] then
                return cache[key]
            end
            local ok, lines = pcall(vim.fn.readfile, path)
            if ok and type(lines) == "table" then
                local ok_json, data = pcall(vim.json.decode, table.concat(lines, "\n"))
                if ok_json then
                    local terms = parse_terms(data, settings)
                    local prompt = build_prompt(terms, settings)
                    local info = {
                        path = path,
                        terms = terms,
                        prompt = prompt,
                        count = #terms,
                        hash = util.hash_hex(prompt or ""),
                    }
                    cache[key] = info
                    return info
                end
            end
        end
    end
    return nil
end

--- Clear the in-process glossary cache (used by tests and :PigTranslationGlossaryReload).
function M.reset()
    cache = {}
end

return M
