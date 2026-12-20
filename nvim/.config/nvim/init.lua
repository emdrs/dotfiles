vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

vim.filetype.add({ extension = { nell = "nell" } })
vim.api.nvim_create_autocmd("FileType", {
  pattern = "nell",
  callback = function(event)
    vim.bo[event.buf].commentstring = "// %s"
  end,
})

local keymap = vim.keymap

-- Some basic configs

vim.o.undofile = true    -- Undo even if close neovim
vim.o.number = true      -- Show numbers in lines
vim.o.tabstop = 4        -- A TAB character looks like 4 spaces
vim.o.expandtab = true   -- Pressing the TAB key will insert spaces instead of a TAB character
vim.o.softtabstop = 4    -- Number of spaces inserted instead of a TAB character
vim.o.shiftwidth = 4     -- Number of spaces inserted when indenting
vim.o.textwidth = 80     -- Set the default "max" columns per line
vim.o.colorcolumn = "+1" -- Set a different color to the column textwidth + 1 of each line
vim.o.ignorecase = true  -- Find text will not be case sensitive
vim.o.scrolloff = 20

vim.g.c_syntax_for_h = 1 -- Detect .h as c, not cpp

-- Local Tree-sitter parser and queries for the Nell language.
local nell_parser = vim.fn.stdpath("config") .. "/tree-sitter-nell/parser/nell.so"
if vim.uv.fs_stat(nell_parser) then
  vim.treesitter.language.add("nell", { path = nell_parser })
end
vim.treesitter.language.register("nell", "nell")

vim.opt.laststatus = 3   -- Set statusline to unique and global

local status_addon = " %{v:lua.get_buffer_lang()}"
local current_status = vim.opt.statusline:get()

if not string.find(current_status, "get_buffer_lang", 1, true) then
  vim.opt.statusline:append(status_addon)
end

function get_buffer_lang()
    local ft = vim.bo.filetype
    return vim.treesitter.language.get_lang(ft) or ft
end

-- Aliases
vim.cmd([[
    cnoreabbrev W w
    cnoreabbrev Q q
    cnoreabbrev W! w!
    cnoreabbrev Q! q!
    cnoreabbrev Qa qa
    cnoreabbrev Qa! qa!
    cnoreabbrev QA! qa!
    cnoreabbrev Wa wa
    cnoreabbrev Wq wq
    cnoreabbrev WA wa
    cnoreabbrev WQ wq
    cnoreabbrev Wqa wqa
    cnoreabbrev WQa wqa
]])

-- Keymaps
keymap.set({ "n" }, "<Esc>", "<cmd>nohlsearch<CR>") -- Clear search

keymap.set("n", "<leader>cd", function() -- Change working directory
    local buf_name = vim.api.nvim_buf_get_name(0)
    local buf_dir = vim.fn.fnamemodify(buf_name, ":p:h")
    if buf_name:match("^oil://") then
        local ok, oil = pcall(require, "oil")
        if ok and oil.get_current_dir() then
            buf_dir = oil.get_current_dir()
        end
    end
    if buf_dir == "" or buf_dir == nil then
        buf_dir = vim.fn.getcwd()
    end
    vim.ui.input({ prompt = "New cwd: ", default = buf_dir }, function(input)
        if input and input ~= "" then
            vim.fn.chdir(input)
            print("new cwd: " .. input)
        end
    end)
end, { desc = "Change cwd to buffer's directory" })

--------------------------------------------------------------------------------
--- Plugins
--------------------------------------------------------------------------------

local pack = vim.pack

-- Catppuccin | Colorscheme
pack.add { { src = "https://github.com/catppuccin/nvim" } }
vim.cmd.colorscheme "catppuccin-nvim"

-- oil.nvim | File explorer
pack.add { { src = "https://github.com/stevearc/oil.nvim" } }
require("oil").setup {
    default_file_explorer = true,
    delete_to_trash = true,
    columns = { "permissions", "size", "mtime" },
    skip_confirm_for_simple_edits = true,
    view_options = { show_hidden = true },
    use_default_keymaps = false,
    keymaps = {
        ["<CR>"] = "actions.select",
        ["-"] = { "actions.parent", mode = "n" },
    }
}

keymap.set("n", "-", "<cmd>Oil<CR>", { desc = "Open oil file explorer" })

-- lspconfig | LSP client
pack.add { { name = "lspconfig", src = "https://github.com/neovim/nvim-lspconfig" } }

-- copilot.lua | GitHub Copilot inline suggestions
pack.add { { src = "https://github.com/zbirenbaum/copilot.lua" } }
local copilot = require("copilot")
copilot.setup({
  suggestion = {
    enabled = true,
    auto_trigger = true,
    keymap = {
      accept = false,
      accept_word = false,
      accept_line = false,
      next = "<C-j>",
      prev = "<C-k>",
      dismiss = "<C-]>",
    },
  },
  panel = { enabled = false },
})

-- codex-complete.nvim | Inline completions through the ChatGPT Codex subscription
pack.add { { src = "https://github.com/joegoggin/codex-complete.nvim" } }
local codex_complete = require("codex_complete")
codex_complete.setup({
  auto_trigger = true,
  enabled = false,
  codex = {
    model = "gpt-6-luna",
    effort = "low",
  },
  keymaps = {
    accept = false,
    trigger = "<C-g>",
  },
  filetypes = {
    allow = {
      "bash", "c", "cmake", "cpp", "css", "cuda", "dart", "dockerfile",
      "elixir", "elm", "erlang", "fish", "go", "graphql", "haskell",
      "html", "java", "javascript", "javascriptreact", "json", "jsonc",
      "julia", "kotlin", "lua", "make", "nell", "nix", "objc", "ocaml",
      "perl", "php", "proto", "python", "r", "ruby", "rust", "scala",
      "scss", "sh", "solidity", "sql", "svelte", "swift", "terraform",
      "toml", "tsx", "typescript", "typescriptreact", "vim", "vue", "xml",
      "yaml", "zig", "zsh",
    },
  },
})

-- Troca entre copilot, codex-complete e desativado
local completion_mode = 1 -- 1: Copilot, 2: Codex, 0: Disabled
local copilot_suggestion = require("copilot.suggestion")

keymap.set("i", "<C-l>", function()
  if completion_mode == 1 then
    if copilot_suggestion.is_visible() then
      copilot_suggestion.accept()
      return
    end
  elseif completion_mode == 2 then
    if codex_complete.accept() then
      return
    end
  end

  local keys = vim.api.nvim_replace_termcodes("<C-l>", true, false, true)
  vim.api.nvim_feedkeys(keys, "n", false)
end, { silent = true, desc = "Accept active AI completion" })

local function switch_code_completion()
  completion_mode = (completion_mode + 1) % 3
  local copilot_enabled = completion_mode == 1
  local codex_enabled = completion_mode == 2

  if copilot_enabled then
    copilot_suggestion.setup()
  else
    if copilot_suggestion.is_visible() then
      copilot_suggestion.dismiss()
    end
    copilot_suggestion.teardown()
  end

  if codex_enabled then
    codex_complete.enable()
  else
    codex_complete.disable()
  end

  local mode_name = copilot_enabled and "Copilot"
    or codex_enabled and "Codex"
    or "Disabled"
  vim.notify("Code completion: " .. mode_name, vim.log.levels.INFO)
end

keymap.set("n", "<leader>scc", switch_code_completion, { desc = "Switch code completion" })

-- blink.cmp | Completion engine
pack.add { 'https://github.com/saghen/blink.lib', 'https://github.com/saghen/blink.cmp' }
pack.add { { src = "https://github.com/rafamadriz/friendly-snippets" } }

local cmp = require("blink.cmp")
-- macOS 27 dyld rejeita dylibs com LINKEDIT desalinhado; strip do rustc quebra o alinhamento (rust-lang/rust#157750)
vim.env.CARGO_PROFILE_RELEASE_STRIP = "none"
if not cmp.library_available() then
  cmp.build():pwait()
end
cmp.setup({
  keymap = {
    preset = "default",
  },
  appearance = { nerd_font_variant = "mono" },
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
  },
  completion = { trigger = { prefetch_on_insert = false } },
})

-- LSP | Language Server Protocol
vim.lsp.config.sourcekit = {
  capabilities = require("blink.cmp").get_lsp_capabilities(),
  on_attach = function(client, bufnr)
    local bufopt = { buffer = bufnr, silent = true, noremap = true }
    keymap.set("n", "K",       vim.lsp.buf.hover,          bufopt)
    keymap.set("n", "gd",      vim.lsp.buf.definition,     bufopt)
    keymap.set("n", "gD",      vim.lsp.buf.declaration,    bufopt)
    keymap.set("n", "gi",      vim.lsp.buf.implementation, bufopt)
    keymap.set("n", "gr",      vim.lsp.buf.references,     bufopt)
    keymap.set("n", "<F2>",    vim.lsp.buf.rename,         bufopt)
    keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, bufopt)
  end,
  cmd = { vim.trim(vim.fn.system("xcrun -f sourcekit-lsp")) },
}
vim.lsp.enable("sourcekit")

vim.diagnostic.config({
  virtual_text = false,
  virtual_lines = { 
    current_line = true
  },
})

-- Neogit | Git interface
pack.add { { src = "https://github.com/NeogitOrg/neogit" } }

require("neogit").setup {
  disable_line_numbers = true,
  disable_relative_line_numbers = true,
  kind = "floating",
  commit_editor = { kind = "floating" },
  commit_select_view = { kind = "floating" },
  commit_view = { kind = "floating" },
  log_view = { kind = "floating" },
  rebase_editor = { kind = "floating" },
  reflog_view = { kind = "floating" },
  merge_editor = { kind = "floating" },
  preview_buffer = { kind = "floating" },
  stash = { kind = "floating" },
  refs_view = { kind = "floating" },
  popup = { kind = "floating" },
  status = {
    recent_commit_count = 5,
  },
}

keymap.set("n", "<leader>gg", function()
    require("neogit").open({ kind = "floating" })
    vim.opt_local.wrap = true
    end, { desc = "Open Neogit" })

-- nvim-tmux-navigation | Navigate between nvim and tmux panes
pack.add { { src = "https://github.com/alexghergh/nvim-tmux-navigation" } }

local nvim_tmux_nav = require("nvim-tmux-navigation")
nvim_tmux_nav.setup {
  disable_when_zoomed = true,
}

keymap.set({ "n", "t" }, "<C-h>", nvim_tmux_nav.NvimTmuxNavigateLeft)
keymap.set({ "n", "t" }, "<C-j>", nvim_tmux_nav.NvimTmuxNavigateDown)
keymap.set({ "n", "t" }, "<C-k>", nvim_tmux_nav.NvimTmuxNavigateUp)
keymap.set({ "n", "t" }, "<C-l>", nvim_tmux_nav.NvimTmuxNavigateRight)

-- scrollBeforeEOF | Keep scrolloff at bottom of file
pack.add { { src = "https://github.com/emdrs/scrollBeforeEOF" } }
require("scrollBeforeEOF").setup()

-- multiple-cursors.nvim | Multiple cursors
pack.add { { src = "https://github.com/brenton-leighton/multiple-cursors.nvim" } }

require("multiple-cursors").setup {
    remove_in_opposite_direction = false,
}

keymap.set("n", "<A-Up>",    "<cmd>MultipleCursorsAddUp<CR>",            { desc = "Add cursor up" })
keymap.set("n", "<A-Down>",  "<cmd>MultipleCursorsAddDown<CR>",          { desc = "Add cursor down" })
keymap.set("n", "<leader>a", "<cmd>MultipleCursorsAddMatches<CR>",       { desc = "Select all matches" })
keymap.set("n", "<leader>n", "<cmd>MultipleCursorsAddJumpNextMatch<CR>", { desc = "Add cursor at next match" })
keymap.set("n", "<leader>p", "<cmd>MultipleCursorsAddJumpPrevMatch<CR>", { desc = "Add cursor at previous match" })

-- plenary.nvim | Dependency for telescope
pack.add { { src = "https://github.com/nvim-lua/plenary.nvim" } }

-- telescope.nvim | Fuzzy finder
pack.add { { src = "https://github.com/nvim-telescope/telescope.nvim" } }
pack.add { { src = "https://github.com/nvim-telescope/telescope-fzf-native.nvim" } }

local telescope = require("telescope")
telescope.setup {
    defaults = {
        prompt_prefix = " ",
        selection_caret = " ",
        entry_prefix = " ",
        initial_mode = "insert",
        selection_strategy = "reset",
        sorting_strategy = "ascending",
        layout_strategy = "horizontal",
        layout_config = {
            horizontal = {
                prompt_position = "top",
                preview_width = 0.55,
                results_width = 0.8,
            },
            width = 0.87,
            height = 0.80,
        },
        file_ignore_patterns = { "node_modules", ".git", "dist", "build" },
        path_display = { "truncate" },
        winblend = 0,
        border = {},
        borderchars = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
        colorize = true,
    },
}

telescope.load_extension("fzf")

keymap.set("n", "<leader>ff", "<cmd>Telescope find_files<CR>", { desc = "Find files" })
keymap.set("n", "<leader>fg", "<cmd>Telescope live_grep<CR>",  { desc = "Live grep" })
keymap.set("n", "<leader>fb", "<cmd>Telescope buffers<CR>",    { desc = "Buffers" })
keymap.set("n", "<leader>fh", "<cmd>Telescope help_tags<CR>",  { desc = "Help tags" })
keymap.set("n", "<leader>fr", "<cmd>Telescope oldfiles<CR>",   { desc = "Recent files" })
keymap.set("n", "<leader>fc", "<cmd>Telescope commands<CR>",   { desc = "Commands" })

-- vimtex | LaTeX editing
pack.add { { src = "https://github.com/lervag/vimtex" } }

vim.g.vimtex_view_method = "skim"
vim.g.vimtex_compiler_method = "latexmk"
vim.g.vimtex_compiler_latexmk = {
    out_dir = "build",
    options = {
        "-pdf",
        "-shell-escape",
        "-verbose",
        "-file-line-error",
        "-synctex=1",
        "-interaction=nonstopmode",
    },
}

-- compile-mode.nvim | Run compilation commands
pack.add { { src = "https://github.com/ej-shafran/compile-mode.nvim" } }

vim.g.compile_mode = {
    default_command = "",
    focus_compilation_buffer = true,
}

keymap.set("n", "<leader>cc", "<cmd>Compile<CR>", { desc = "Run compile command" })

-- tree-sitter-manager.nvim | Tree-sitter installation manager
pack.add { { src = "https://github.com/romus204/tree-sitter-manager.nvim" } }

require("tree-sitter-manager").setup()

keymap.set("n", "<leader>tm", "<cmd>TSManager<CR>", { desc = "Show TSManager" })

-- live-server-nvim | Live server for HTML/CSS/JS development
pack.add { { src = "https://github.com/ngtuonghy/live-server-nvim" } }

require("live-server-nvim").setup {
    custom = {
        "--port=8080",
        "--no-css-inject",
    },
 serverPath = vim.fn.stdpath("data") .. "/live-server/", --default
 open = "folder", -- folder|cwd     --default
}

keymap.set("n", "<leader>lt", "<cmd>LiveServerToggle<CR>", { desc = "Show TSManager" })

-- DAP | Debug tool

pack.add { { name="nio",    src="https://github.com/nvim-neotest/nvim-nio" } }
pack.add { { name="dap",    src="https://github.com/mfussenegger/nvim-dap" } }
pack.add { { name="dap-ui", src="https://github.com/rcarriga/nvim-dap-ui"  } }

local dap, dapui = require("dap"), require("dapui")

dapui.setup()

dap.listeners.after.event_initialized["dapui_config"] = dapui.open
dap.listeners.before.event_terminated["dapui_config"] = dapui.close
dap.listeners.before.event_exited    ["dapui_config"] = dapui.close

keymap.set("n", "<leader>dq", dapui.close)
keymap.set("n", "<leader>dc", dap.continue)
keymap.set("n", "<leader>dn", dap.step_over)
keymap.set("n", "<leader>di", dap.step_into)
keymap.set("n", "<leader>do", dap.step_out)
keymap.set("n", "<leader>db", dap.toggle_breakpoint)
keymap.set("n", "<leader>dT", dap.terminate)
keymap.set("n", "<Leader>lp", function() dap.set_breakpoint(nil, nil, vim.fn.input("Log point message: ")) end)
keymap.set("n", "<Leader>dr", dap.repl.open)
keymap.set("n", "<Leader>dl", dap.run_last)

dap.adapters.lldb = {
  type = "executable",
  command = "/opt/homebrew/opt/llvm/bin/lldb-dap", -- adjust as needed, must be absolute path
  name = "lldb"
}

local last_args = {}
local last_program = ""

dap.configurations.c = {
  {
    name = "Launch",
    type = "lldb",
    request = "launch",
    program = function()
        local default_text = vim.fn.getcwd() .. "/"
        last_program = vim.fn.input("Path to executable: ", last_program == "" and default_text or last_program, "file")
        return last_program
    end,
    cwd = "${workspaceFolder}",
    stopOnEntry = false,
    args = function()
        local default_text = table.concat(last_args, " ")
        local args_string = vim.fn.input('Arguments: ', default_text)

        last_args = args_string == "" and {} or vim.split(args_string, " ")

        return last_args
    end,
  },
}

dap.configurations.cpp = dap.configurations.c
dap.configurations.swift = dap.configurations.c
dap.configurations.objc = dap.configurations.c

pack.add {
    "https://github.com/wojciech-kulik/xcodebuild.nvim",
    "https://github.com/folke/snacks.nvim",
    "https://github.com/MunifTanjim/nui.nvim",
}

require("xcodebuild").setup({
    integrations = {
        pymobiledevice = {
            enabled = false,
        }
    }
})

require("snacks").setup {
    image = {
      enabled = true,
    }
}

keymap.set("n", "<leader>xb", "<cmd>XcodebuildBuild<CR>",        { desc = "Build"  })
keymap.set("n", "<leader>xr", "<cmd>XcodebuildBuildRun<CR>",     { desc = "Build"  })
keymap.set("n", "<leader>xs", "<cmd>XcodebuildSelectDevice<CR>", { desc = "Build"  })
keymap.set("n", "<leader>xt", "<cmd>XcodebuildTest<CR>",         { desc = "Test"   })
keymap.set("n", "<leader>xx", "<cmd>XcodebuildCancel<CR>",       { desc = "Cancel" })

pack.add { "https://github.com/vonr/align.nvim" }

vim.keymap.set(
    'x',
    'aw',
    function()
        require'align'.align_to_string({
            preview = true,
            regex = false,
        })
    end,
    NS
)
