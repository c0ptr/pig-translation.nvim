# Changelog

## v0.5.0

### Added

- **Preview before apply.** `comment_translation.preview = true` shows the
  proposed comment translations as a diff; `<CR>` accepts and `<Esc>` rejects.
- **Comment styles.** `comment_translation.style` accepts `"replace"`,
  `"append"`, or `"bilingual"`; `order` chooses translation-first or
  original-first, and `bilingual_separator` customizes the parentheses.
  Bilingual always stays on one line.
- **Project glossary.** `.pig-translation/glossary.json` (or
  `.pig-translation.json`) is loaded from the git root and injected into every
  comment prompt. Object maps (`{ "功能": "feature" }`) and arrays of
  `{ source, target }` pairs are supported.
- **LSP code action.** `vim.lsp.buf.code_action()` / `gra` gets a
  "PigTranslation: Translate comment" entry in eligible buffers.
- **Review list.** `:PigTranslationReview` lists translatable comments and
  translates the selected one.
- **Runtime tools.** `:PigTranslationProvider`, `:PigTranslationLanguage`,
  `:PigTranslationCacheStats`, `:PigTranslationCacheClear`,
  `:PigTranslationClipboard`, and `:PigTranslationReplace`.
- **Glossary inspection.** `:PigTranslationGlossary` and
  `:PigTranslationGlossaryReload`.

### Changed

- Comment cache keys include the glossary hash, so editing the glossary does
  not reuse stale translations.

## v0.4.0

### Added

- **Multi-language comment translation.** `comment_translation.source_lang`
  defaults to `"auto"`, which detects any non-Latin writing system — Chinese,
  Japanese, Korean, Russian, Greek, Arabic, Hebrew, Thai, Devanagari and CJK
  punctuation — instead of only Chinese.  Explicit codes such as `"ja"`,
  `"ko"`, `"ru"` or `"fr"` restrict detection to that language's script.
- Latin-script sources (`"fr"`, `"de"`, `"es"`, ...) match any Latin text;
  LLM backends usually leave already-English comments unchanged.
- Reverse translation (`target_lang = "zh-CN"` and other non-Latin targets)
  skips comments already written in the target script.
- LLM prompts name languages in human-readable form; with `source_lang =
  "auto"` the prompt asks the model to detect the source language itself,
  for single and batched requests alike.
- Providers now receive `source_lang = "auto"` for auto-detection (Youdao
  gets `from=auto` instead of a hard-coded Chinese source).

### Fixed

- `util.has_latin` also matches Latin-1 accented letters (e.g. `é`), so
  Latin-script comments without any ASCII letters are still detected.

## v0.3.0

### Added

- **Code comment translation.** Translates the natural-language text of
  comments without touching markers, indentation, block decoration, or
  surrounding code.
- Comment translation modes:
  - `manual` (default): `:PigTranslationComment`, `:PigTranslationComments`, `<leader>tc`,
    `<leader>tC`, Visual selections, and explicit ranges.
  - `auto`: translates the comment blocks touched during the insert session
    after `InsertLeave`, with a configurable debounce. Rows are tracked with
    extmarks so a comment written before continuing with code is still caught.
    It never rewrites the whole buffer automatically.
- `:PigTranslationCommentMode [auto|manual|toggle|off]` for runtime mode switching and
  `require("pig-translation").comment_mode()` for statusline components.
- `:PigTranslationCommentsCheck` lists translatable comments in the quickfix list and
  marks skipped directives.
- Comment detection through tree-sitter (`comment`, `line_comment`,
  `block_comment`, `doc_comment`, `multiline_comment`) with a `commentstring`
  plus common-language marker fallback for filetypes without a parser.
- Inline trailing comments, multi-line line-comment blocks, block comments,
  Javadoc-style decoration, HTML comments, Lua long-bracket comments, and more.
- Batched comment translation for `:PigTranslationComments` (one request for several
  comments, with an automatic per-comment fallback if the response cannot be
  split).
- Reverse direction support through `comment_translation.target_lang`.
- Skip patterns for tool directives (`eslint-disable`, `@ts-ignore`, `noqa`,
  `nolint`, `type: ignore`, `go:generate`, `SPDX-License-Identifier`, Vim
  modelines) and configurable filetype allow/deny lists.
- Comment translations share the in-memory and on-disk cache. The cache key
  keeps line structure for comment blocks so cached translations can still be
  applied safely.
- Stale-request protection: if the buffer changes while a comment translation
  is in flight, the result is discarded.
- Applied translations are their own undo block, so one `u` restores the source
  comment without undoing the code or comment you just typed.
- A warning is emitted when an asynchronous auto translation lands immediately
  after the buffer was written, so the translation is not silently left unsaved.
- `comment_translation.notify` (`always`, `on_error`, `never`), `max_chars`,
  `max_batch`, `debounce_ms`, `use_treesitter`, and `skip_patterns` options.
- Custom provider prompts. LLM providers now accept an optional system prompt,
  which the comment translator uses for line-count and marker-preserving
  instructions.
- Health check reports the comment translation mode and tree-sitter
  availability.

### Changed

- Translation request handling moved into a shared `pig-translation.engine` module used
  by word and comment translation. Careful users of the public API are
  unaffected; provider behavior, deduplication, cancellation, streaming, and
  disk caching are preserved.
- README and `:help pig-translation` were rewritten for v0.3, with a dedicated comment
  translation section.
- The test suite now covers comment detection (fallback and tree-sitter),
  marker-preserving replacement, line-count collapse, batching and fallback,
  auto/manual modes, tool-directive skipping, quickfix listing, mode switching,
  and custom prompts.

### Notes

- The default comment mode is `manual` so upgrading does not rewrite existing
  files. Set `comment_translation = { mode = "auto" }` to enable automatic
  translation.
- Comments are sent to the configured provider. See the privacy notes in the
  README.

## v0.2.0

- Streaming LLM rendering.
- Persistent disk cache.
- In-flight deduplication and stale-request cancellation.
- User dictionary support.
- Bundled programming-term dictionary.

## v0.1.0

- Initial word and Visual-selection translation.
- ChatGPT, Copilot, Gemini, DeepSeek, and Youdao providers.
- Hover and mouse-selection translation.
- Floating result window and `:checkhealth` support.
