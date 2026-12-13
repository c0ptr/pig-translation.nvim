# pig-translation.nvim

**v0.5** · [中文文档](README.zh-CN.md) | [English](README.md)

![Neovim](https://img.shields.io/badge/Neovim-%3E%3D0.10-57A143?logo=neovim&logoColor=white)
![Version](https://img.shields.io/badge/version-0.5-blue)

A small translation plugin for Neovim. It can:

- translate the word under the cursor, or a Visual selection;
- translate comments while you write code;
- show a preview before changing anything.

```
// 你好，世界！        →  // Hello World!
// こんにちは、世界    →  // Hello World!
// Привет, мир         →  // Hello world!
```

It works with any programming language. Comments are detected with tree-sitter
when a parser is installed, and with Neovim's `commentstring` setting
otherwise. The source language is detected automatically.

---

## Quick start (5 minutes)

### 1. Install

Using [lazy.nvim](https://github.com/folke/lazy.nvim), add this file:

`lua/plugins/pig-translation.lua`

```lua
return {
  "c0ptr/pig-translation.nvim",
  main = "pig-translation",
  event = "VeryLazy",
  opts = {
    provider = "deepseek",
    comment_translation = { mode = "manual" },
  },
}
```

LazyVim users: the file above is picked up automatically.  
If you use plain lazy.nvim, put the same table inside `require("lazy").setup({ ... })`.

If you do not use lazy.nvim, install the repository however you normally do,
then call:

```lua
require("pig-translation").setup({
  provider = "deepseek",
})
```

Restart Neovim after adding the file.

### 2. Set an API key

Comments and sentences are translated by an online service. You need a key
for **one** provider. The example above uses DeepSeek:

```sh
# ~/.zshrc (or ~/.bashrc)
export DEEPSEEK_API_KEY="sk-..."
```

Then restart the shell and Neovim. You can also set it in Lua:

```lua
require("pig-translation").setup({
  provider = "deepseek",
  deepseek = { api_key = "sk-..." },
})
```

Common English words can also be translated offline from the bundled
dictionary when the target language is Chinese; no key is needed for that.

### 3. Try it

Open a code file containing a comment, for example:

```lua
-- 你好，世界
local x = 1
```

Put the cursor on the comment and run:

```vim
:PigTranslationComment
```

Or use the default keymap:

```
<leader>tc
```

`<leader>` is the key set by `vim.g.mapleader`; it is usually **Space** or
**`\`**. Check it with:

```vim
:lua print(vim.g.mapleader)
```

---

## What each mode does

### Translate a word or selection

- Put the cursor on a word and press `<leader>tw`.
- Select text with `v` (or `V`), then press `<leader>tw`.

The result appears in a small floating window. Press `q` or `:PigTranslationClose`
to close it.

### Translate one comment

- Put the cursor on a comment and press `<leader>tc`, or run
  `:PigTranslationComment`.

### Translate all comments in the current buffer

- Press `<leader>tC`, or run `:PigTranslationComments`.

### Translate comments automatically

Set `mode = "auto"`:

```lua
comment_translation = {
  mode = "auto",
  preview = true, -- show a diff first
}
```

The plugin translates comments when you leave Insert mode. With
`preview = true`, it shows a diff first:

- `<CR>` accepts and writes the translation
- `<Esc>` (or `q`) rejects and keeps the original

### Undo

One `u` undoes a translation. If you translate several comments at once, the
whole batch is one undo step.

---

## Comment styles

Set `comment_translation.style`:

```lua
comment_translation = {
  style = "replace",           -- "replace" | "append" | "bilingual"
  order = "translation_first", -- "translation_first" | "original_first"
}
```

### `replace` (default)

```lua
-- 中文注释
```

becomes:

```lua
-- English comment
```

### `append`

Keeps the original and adds a translated line.

`order = "translation_first"`:

```lua
-- English comment
-- 中文注释
```

`order = "original_first"`:

```lua
-- 中文注释
-- English comment
```

### `bilingual`

Puts both languages on one line. `order` controls the order:

```lua
-- English comment（中文注释）
```

or:

```lua
-- 中文注释（English comment）
```

Bilingual mode always stays on one line. It never silently switches to two
lines. You can change the parentheses with `bilingual_separator`.

Block comments also work, for example in C:

```c
/* English comment（中文注释） */
```

---

## Project glossary (optional)

If a project uses fixed terminology, create a glossary at the project root:

`.pig-translation/glossary.json`

```json
{
  "功能": "feature",
  "缓存": "cache",
  "接口": "API"
}
```

The plugin finds the file from the current buffer's git root and adds those
terms to every comment translation request. This keeps translations
consistent.

You can also use `.pig-translation.json` or an array:

```json
[
  { "source": "功能", "target": "feature" },
  "缓存=cache"
]
```

Commands:

- `:PigTranslationGlossary` shows the glossary loaded for the current buffer.
- `:PigTranslationGlossaryReload` reloads it after editing the file.

---

## Useful commands

| Command | What it does |
| --- | --- |
| `:PigTranslation [text]` | translate text, the selection, or the word under the cursor |
| `:PigTranslationComment` | translate the comment at the cursor |
| `:PigTranslationComments` | translate every comment in the buffer |
| `:PigTranslationCommentMode` | show or change auto/manual/off mode |
| `:PigTranslationCommentsCheck` | list translatable comments in the quickfix list |
| `:PigTranslationProvider` | show or switch the provider |
| `:PigTranslationLanguage` | show or switch the target language |
| `:PigTranslationClipboard` | translate the system clipboard |
| `:PigTranslationReplace` | translate and replace a word or selection in place |
| `:PigTranslationCacheStats` | show cache size |
| `:PigTranslationCacheClear` | clear the cache |
| `:PigTranslationReview` | pick a comment from a list and translate it |

`<leader>tw`, `<leader>tc`, and `<leader>tC` are the default keymaps. You can
change them with the `keymaps` option.

---

## Providers and API keys

| Provider | `provider =` | Environment variable(s) |
| --- | --- | --- |
| DeepSeek | `"deepseek"` | `DEEPSEEK_API_KEY` |
| ChatGPT / OpenAI | `"chatgpt"` | `OPENAI_API_KEY` or `CHATGPT_API_KEY` |
| GitHub Copilot | `"copilot"` | `GITHUB_TOKEN` or `COPILOT_API_KEY` |
| Gemini | `"gemini"` | `GEMINI_API_KEY` |
| Youdao | `"youdao"` | `YOUDAO_APP_KEY` + `YOUDAO_APP_SECRET` |

Only the text you translate (a word, a selection, or a comment) is sent to the
provider. The plugin does not send whole buffers. Set
`comment_translation = { enabled = false }` to disable comment translation
completely.

---

## Preview

Set:

```lua
comment_translation = { preview = true }
```

After a translation is ready, a diff window shows:

```diff
- 中文注释
+ English comment
```

- `<CR>` accept
- `<Esc>` or `q` reject

For `bilingual` mode the preview shows the final one-line result.

---

## Troubleshooting

**Nothing happens when I press `<leader>tc`.**  
Check your leader key with `:lua print(vim.g.mapleader)`, and make sure the
cursor is inside a comment. Run `:PigTranslationCommentsCheck` to list
comments the plugin can see.

**It says there is no API key.**  
Set the environment variable for your provider (see the table above), then
restart Neovim.

**Comments are not translated automatically.**  
Set `mode = "auto"`. Auto mode runs when you leave Insert mode. If you prefer
to translate only when you ask, keep `mode = "manual"`.

**The preview does not write the translation.**  
Press `<CR>` to accept. `<Esc>` rejects.

**Tree-sitter errors.**  
Tree-sitter is optional. Set `comment_translation = { use_treesitter = false }`
to use `commentstring` detection only.

**How do I disable the plugin temporarily?**  
Run `:PigTranslationCommentMode off`, or set
`comment_translation = { enabled = false }`.

---

## Terms

- **`<leader>`** — a prefix key set by your Neovim config. It is usually
  Space or `\`. Check it with `:lua print(vim.g.mapleader)`.
- **lazy.nvim** — a plugin manager. With `opts`, lazy.nvim calls
  `require("pig-translation").setup(opts)` for you.
- **provider** — the online translation service, for example DeepSeek or
  OpenAI.
- **API key** — the secret string you get from the provider.
- **quickfix** — Neovim's list of results or errors. `:copen` opens it.
- **commentstring** — a Neovim option that tells plugins which characters
  start a comment in the current file.
- **tree-sitter** — an optional syntax parser. The plugin also works without
  it.

## Requirements

- Neovim 0.10 or newer
- `curl`
- An API key for one provider (not needed for the offline word dictionary)
- Tree-sitter parsers are optional

Full option reference: `:help pig-translation`.

## Notes

- Comments are sent to the configured provider.
- One `u` undoes a translation.
- Releases: [CHANGELOG.md](CHANGELOG.md). Roadmap: [ROADMAP.md](ROADMAP.md).

## License

MIT
