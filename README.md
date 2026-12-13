```text
              /\,                    /\,
             /***\                  /***\
            /*****\                /*****\
           /*******\              /*******\
         ,**********************************,
       ,**************************************,
      ,****************************************,
     ,******************************************,
     ,********::**********************::********,
     ,********::**********************::********,
     ,******************************************,
     ,*************,,,,,,,,,,,,,,,,*************,
     ,************,                ,************,
     ,************,    ::    ::    ,************,
     ,************,                ,************,
     ,*************,,,,,,,,,,,,,,,,*************,
     ,******************************************,
      ,****************************************,
       ,**************************************,
         ,**********************************,
           ,******************************,
             ,****,  ,****,  ,****,  ,****,
            /,****/ /,****/ /,****/ /,****/
```

# pig-translation.nvim

**v0.4**

[中文文档](README.zh-CN.md) | [English](README.md)

![Neovim](https://img.shields.io/badge/Neovim-%3E%3D0.10-57A143?logo=neovim&logoColor=white)
![Version](https://img.shields.io/badge/version-0.4-blue)

Async translation for Neovim: translate the word under the cursor, a Visual
selection, or anything you type — and automatically translate code comments
into English while you write.

```
// 你好，世界！        →  // Hello World!
// こんにちは、世界    →  // Hello World!
// Привет, мир         →  // Hello world!
```

Comments are detected in **every programming language** (tree-sitter when a
parser is available, `commentstring` otherwise). The source language is
**auto-detected by script** — Chinese, Japanese, Korean, Russian, Arabic, and
more all work out of the box.

## Install

```lua
{
  "c0ptr/pig-translation",
  main = "pig-translation",
  event = "VeryLazy",
  opts = {},
}
```

## Setup

Common words translate instantly offline (bundled dictionary). Sentences
and comments need a provider key — any one of ChatGPT, Copilot, Gemini,
DeepSeek, or Youdao:

```lua
require("pig-translation").setup({
  provider = "deepseek", -- chatgpt | copilot | gemini | deepseek | youdao

  -- Translate Chinese/Japanese/Korean/... comments into English as you write.
  comment_translation = {
    mode = "auto",      -- "manual" or "auto"
    target_lang = "en", -- "zh-CN" for the reverse direction
  },
})
```

That's it. Keys are read from environment variables (`DEEPSEEK_API_KEY`,
`OPENAI_API_KEY`, ...), or set directly with `deepseek = { api_key = "..." }`.

## Keymaps & commands

| Key / command | Action |
| --- | --- |
| `<leader>tw` | translate word under cursor / Visual selection |
| `<leader>tc` | translate comment under cursor / selection |
| `<leader>tC` | translate all comments in the buffer |
| `:PigTranslation [text]` | translate text, selection, or the word under cursor |
| `:PigTranslationComment` | translate the comment at point (also `:4,9PigTranslationComment`) |
| `:PigTranslationComments` | translate every comment in the buffer |
| `:PigTranslationCommentMode [auto\|manual\|toggle\|off]` | switch comment mode |
| `:PigTranslationCommentsCheck` | list translatable comments in quickfix |

## Features

- **Word & text translation** — cursor word, Visual selection, mouse hover;
  floating window with source, IPA pronunciation, and streaming output.
- **Comment translation** — automatic (on leaving Insert mode) or manual;
  preserves markers, indentation, ` * ` decoration, inline and block comments;
  skips `eslint-disable`, `noqa`, `SPDX`, modelines, and similar directives.
- **Any language → English** — auto-detected by script (CJK, Cyrillic, Greek,
  Arabic, Hebrew, Thai, Hindi, ...); restrict with `source_lang = "ja"` etc.;
  reverse direction with `target_lang = "zh-CN"`.
- **Any programming language** — tree-sitter comments when a parser exists,
  `commentstring` plus built-in marker tables otherwise.
- **Offline & cheap** — bundled 2000-word dictionary (IPA + Chinese glosses),
  persistent cache, batched LLM requests, minimal prompts.
- **Safe** — never touches code or strings; one `u` undoes a translation;
  results that arrive while you keep typing apply only if the comment itself
  is unchanged.

## Requirements

Neovim ≥ 0.10 and `curl`. Tree-sitter parsers are optional, but recommended
for precise comment detection.

## Notes

- Comments are sent to the configured provider; disable with
  `comment_translation = { enabled = false }`.
- Full option reference: `:help pig-translation` ([doc/pig-translation.txt](doc/pig-translation.txt)).
- Releases: [CHANGELOG.md](CHANGELOG.md). Roadmap: [ROADMAP.md](ROADMAP.md).

## License

MIT
