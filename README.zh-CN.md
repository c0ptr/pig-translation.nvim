# pig-translation.nvim

**v0.5** · [中文文档](README.zh-CN.md) | [English](README.md)

![Neovim](https://img.shields.io/badge/Neovim-%3E%3D0.10-57A143?logo=neovim&logoColor=white)
![Version](https://img.shields.io/badge/version-0.5-blue)

一个给 Neovim 用的翻译小插件，可以：

- 翻译光标下的单词，或选中的文本；
- 写代码时翻译注释；
- 在真正写入前先预览。

```
// 你好，世界！        →  // Hello World!
// こんにちは、世界    →  // Hello World!
// Привет, мир         →  // Hello world!
```

支持所有编程语言。装了 Tree-sitter 解析器时用语法节点识别注释，没装时用
Neovim 的 `commentstring` 设置。源语言会自动识别。

---

## 快速开始（5 分钟）

### 1. 安装

用 [lazy.nvim](https://github.com/folke/lazy.nvim) 的话，新建文件：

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

LazyVim 用户：上面的文件会被自动加载。  
普通 lazy.nvim 用户：把同样的表放进 `require("lazy").setup({ ... })` 里。

不用 lazy.nvim 的话，按你平时的方式安装仓库，然后调用：

```lua
require("pig-translation").setup({
  provider = "deepseek",
})
```

改完配置后重启 Neovim。

### 2. 设置 API Key

句子和注释由在线服务翻译，需要**一个**服务商的密钥。上面的例子用 DeepSeek：

```sh
# ~/.zshrc（或 ~/.bashrc）
export DEEPSEEK_API_KEY="sk-..."
```

然后重开终端和 Neovim。也可以直接写在 Lua 里：

```lua
require("pig-translation").setup({
  provider = "deepseek",
  deepseek = { api_key = "sk-..." },
})
```

常见英文单词在目标语言为中文时可以用内置词典离线翻译，不需要密钥。

### 3. 试一试

打开一个带注释的代码文件，例如：

```lua
-- 你好，世界
local x = 1
```

把光标放在注释上，执行：

```vim
:PigTranslationComment
```

或者用默认快捷键：

```
<leader>tc
```

`<leader>` 是 `vim.g.mapleader` 设置的键，通常是**空格**或 **`\`**。
可以用下面的命令查看：

```vim
:lua print(vim.g.mapleader)
```

---

## 每种模式是做什么的

### 翻译单词或选中文本

- 光标放在单词上，按 `<leader>tw`。
- 用 `v`（或 `V`）选中文本，再按 `<leader>tw`。

结果会出现在一个小浮窗里。按 `q` 或 `:PigTranslationClose` 关闭。

### 翻译当前注释

- 光标放在注释上，按 `<leader>tc`，或执行 `:PigTranslationComment`。

### 翻译整个缓冲区的注释

- 按 `<leader>tC`，或执行 `:PigTranslationComments`。

### 自动翻译注释

把 `mode` 改成 `"auto"`：

```lua
comment_translation = {
  mode = "auto",
  preview = true, -- 先预览
}
```

插件会在你退出插入模式时翻译注释。`preview = true` 会先显示 diff：

- `<CR>` 接受并写入
- `<Esc>`（或 `q`）拒绝，保留原文

### 撤销

一次 `u` 撤销一次翻译。批量翻译多条注释时，整个批次算一步撤销。

---

## 注释样式

设置 `comment_translation.style`：

```lua
comment_translation = {
  style = "replace",           -- "replace" | "append" | "bilingual"
  order = "translation_first", -- "translation_first" | "original_first"
}
```

### `replace`（默认）

```lua
-- 中文注释
```

变成：

```lua
-- English comment
```

### `append`

保留原文，另起一行加译文。

`order = "translation_first"`：

```lua
-- English comment
-- 中文注释
```

`order = "original_first"`：

```lua
-- 中文注释
-- English comment
```

### `bilingual`

两种语言放在同一行，`order` 控制顺序：

```lua
-- English comment（中文注释）
```

或：

```lua
-- 中文注释（English comment）
```

双语模式永远只占一行，不会自动退化成两行。括号样式可以用
`bilingual_separator` 修改。

块注释同样支持，例如 C：

```c
/* English comment（中文注释） */
```

---

## 项目术语表（可选）

如果项目里有固定术语，可以在项目根目录建：

`.pig-translation/glossary.json`

```json
{
  "功能": "feature",
  "缓存": "cache",
  "接口": "API"
}
```

插件会从当前 buffer 的 git 根目录向上查找这个文件，并把术语加进每次注释翻译
请求，保证用词一致。

也支持 `.pig-translation.json` 或数组：

```json
[
  { "source": "功能", "target": "feature" },
  "缓存=cache"
]
```

命令：

- `:PigTranslationGlossary` 查看当前 buffer 加载到的术语表。
- `:PigTranslationGlossaryReload` 修改文件后重新加载。

---

## 常用命令

| 命令 | 作用 |
| --- | --- |
| `:PigTranslation [文本]` | 翻译文本 / 选区 / 光标下的单词 |
| `:PigTranslationComment` | 翻译光标处的注释 |
| `:PigTranslationComments` | 翻译整个缓冲区的注释 |
| `:PigTranslationCommentMode` | 查看或切换 auto/manual/off 模式 |
| `:PigTranslationCommentsCheck` | 把可翻译注释列到 quickfix |
| `:PigTranslationProvider` | 查看或切换服务商 |
| `:PigTranslationLanguage` | 查看或切换目标语言 |
| `:PigTranslationClipboard` | 翻译系统剪贴板 |
| `:PigTranslationReplace` | 翻译并原地替换单词/选区 |
| `:PigTranslationCacheStats` | 查看缓存大小 |
| `:PigTranslationCacheClear` | 清除缓存 |
| `:PigTranslationReview` | 从列表里选一条注释翻译 |

默认快捷键是 `<leader>tw`、`<leader>tc`、`<leader>tC`，可以用 `keymaps`
选项修改。

---

## 服务商与 API Key

| 服务商 | `provider =` | 环境变量 |
| --- | --- | --- |
| DeepSeek | `"deepseek"` | `DEEPSEEK_API_KEY` |
| ChatGPT / OpenAI | `"chatgpt"` | `OPENAI_API_KEY` 或 `CHATGPT_API_KEY` |
| GitHub Copilot | `"copilot"` | `GITHUB_TOKEN` 或 `COPILOT_API_KEY` |
| Gemini | `"gemini"` | `GEMINI_API_KEY` |
| 有道 | `"youdao"` | `YOUDAO_APP_KEY` + `YOUDAO_APP_SECRET` |

插件只发送你要翻译的文本（单词、选区或注释），不会发送整个 buffer。
想完全关闭注释翻译，可以设置：

```lua
comment_translation = { enabled = false }
```

---

## 预览

设置：

```lua
comment_translation = { preview = true }
```

翻译完成后会出现 diff 窗口：

```diff
- 中文注释
+ English comment
```

- `<CR>` 接受
- `<Esc>` 或 `q` 拒绝

`bilingual` 模式下，预览里显示的是最终合并后的一行结果。

---

## 常见问题

**按 `<leader>tc` 没反应。**  
先用 `:lua print(vim.g.mapleader)` 确认 leader 键，并确认光标在注释里。
可以执行 `:PigTranslationCommentsCheck` 看看插件能识别到哪些注释。

**提示没有 API Key。**  
按上面的表格设置对应环境变量，然后重启 Neovim。

**注释没有自动翻译。**  
把 `mode` 设为 `"auto"`。自动模式在退出插入模式时执行；只想手动翻译就保持
`"manual"`。

**预览里按了什么都没写入。**  
按 `<CR>` 接受；`<Esc>` 是拒绝。

**Tree-sitter 报错。**  
Tree-sitter 是可选的。设置
`comment_translation = { use_treesitter = false }` 只用 `commentstring` 识别。

**怎么临时关闭？**  
执行 `:PigTranslationCommentMode off`，或设置
`comment_translation = { enabled = false }`。

---

## 名词解释

- **`<leader>`** — 配置里设置的前缀键，通常是空格或 `\`。用
  `:lua print(vim.g.mapleader)` 查看。
- **lazy.nvim** — 插件管理器。写 `opts` 时，lazy.nvim 会自动调用
  `require("pig-translation").setup(opts)`。
- **provider（服务商）** — 提供在线翻译的服务，例如 DeepSeek、OpenAI。
- **API Key** — 服务商给你的密钥字符串。
- **quickfix** — Neovim 的结果/错误列表，用 `:copen` 打开。
- **commentstring** — Neovim 的一个选项，用来告诉插件当前文件用什么符号
  写注释。
- **Tree-sitter** — 可选的语法解析器；不装也能用。

## 环境要求

- Neovim 0.10 或更高版本
- `curl`
- 一个服务商的 API Key（离线单词词典不需要）
- Tree-sitter 解析器可选

完整配置项见 `:help pig-translation`。

## 备注

- 注释会发送给所配置的服务商。
- 一次 `u` 撤销一次翻译。
- 更新日志：[CHANGELOG.md](CHANGELOG.md)。路线图：[ROADMAP.md](ROADMAP.md)。

## License

MIT
