# pig-translation.nvim · v0.4

[中文文档](README.zh-CN.md) | [English](README.md)

![Neovim](https://img.shields.io/badge/Neovim-%3E%3D0.10-57A143?logo=neovim&logoColor=white)
![Version](https://img.shields.io/badge/version-0.4-blue)

Neovim 异步翻译插件：翻译光标下的单词、选中的文本；写代码时还能把注释自动翻译成英文。

```
// 你好，世界！        →  // Hello World!
// こんにちは、世界    →  // Hello World!
// Привет, мир         →  // Hello world!
```

注释识别支持**所有编程语言**（有 Tree-sitter 解析器时用语法节点，否则用 `commentstring`）。源语言按**书写系统自动识别**：中文、日语、韩语、俄语、阿拉伯语……全部开箱即用。

## 安装

```lua
{
  "c0ptr/pig-translation.nvim",
  main = "pig_translation",
  event = "VeryLazy",
  opts = {},
}
```

## 配置

常用单词可离线即时翻译（内置词典）；句子和注释翻译需要一个服务密钥（ChatGPT / Copilot / Gemini / DeepSeek / 有道 任选其一）：

```lua
require("pig_translation").setup({
  provider = "deepseek", -- chatgpt | copilot | gemini | deepseek | youdao

  -- 写代码时把中日韩俄等语言的注释自动翻译成英文
  comment_translation = {
    mode = "auto",      -- "manual" 或 "auto"
    target_lang = "en", -- 反向翻译设为 "zh-CN"
  },
})
```

密钥从环境变量读取（`DEEPSEEK_API_KEY`、`OPENAI_API_KEY`…），也可以写 `deepseek = { api_key = "..." }`。

## 快捷键与命令

| 操作 | 作用 |
| --- | --- |
| `<leader>tw` | 翻译光标下单词 / 选中文本 |
| `<leader>tc` | 翻译光标处注释 / 选中注释 |
| `<leader>tC` | 翻译整个缓冲区注释 |
| `:PigTranslation [文本]` | 翻译文本 / 选区 / 单词 |
| `:PigTranslationComment` | 翻译光标处注释（支持 `:4,9PigTranslationComment`） |
| `:PigTranslationComments` | 翻译缓冲区全部注释 |
| `:PigTranslationCommentMode [auto\|manual\|toggle\|off]` | 切换注释翻译模式 |
| `:PigTranslationCommentsCheck` | 把待翻译注释列到 quickfix |

## 功能特性

- **单词/文本翻译** — 光标单词、可视选区、鼠标悬停；浮动窗口显示原文、音标（IPA）、译文，支持流式输出。
- **注释翻译** — 自动（退出插入模式时）或手动；保留注释标记、缩进、` * ` 装饰、行内/块注释；跳过 `eslint-disable`、`noqa`、`SPDX`、modeline 等指令。
- **任意语言 → 英文** — 按书写系统自动识别（中日韩、西里尔、希腊、阿拉伯、希伯来、泰文、天城文…）；可用 `source_lang = "ja"` 限定；`target_lang = "zh-CN"` 反向。
- **任意编程语言** — Tree-sitter 优先，`commentstring` 兜底。
- **离线与省钱** — 内置 2000 词词典（IPA + 中文释义）、持久缓存、批量请求、极简提示词。
- **安全** — 不碰代码和字符串；一次 `u` 撤销翻译；请求期间继续编辑只会在注释本身未变时应用。

## 环境要求

Neovim ≥ 0.10，`curl`。Tree-sitter 解析器可选（推荐安装以获得精确注释识别）。

## 备注

- 注释会发送给所配置的服务商；可 `comment_translation = { enabled = false }` 关闭。
- 全部配置项见 `:help pig-translation` 与 [doc/pig-translation.txt](doc/pig-translation.txt)。
- 更新日志：[CHANGELOG.md](CHANGELOG.md)。路线图：[ROADMAP.md](ROADMAP.md)。

## License

MIT
