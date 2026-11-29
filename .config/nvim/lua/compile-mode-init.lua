-- Took from https://github.com/ej-shafran/compile-mode.nvim
-- `spec` directory is also from there
--
-- LICENCE:
--
-- This is free and unencumbered software released into the public domain.
--
-- Anyone is free to copy, modify, publish, use, compile, sell, or
-- distribute this software, either in source code form or as a compiled
-- binary, for any purpose, commercial or non-commercial, and by any
-- means.
--
-- In jurisdictions that recognize copyright laws, the author or authors
-- of this software dedicate any and all copyright interest in the
-- software to the public domain. We make this dedication for the benefit
-- of the public at large and to the detriment of our heirs and
-- successors. We intend this dedication to be an overt act of
-- relinquishment in perpetuity of all present and future rights to this
-- software under copyright law.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
-- EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
-- MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
-- IN NO EVENT SHALL THE AUTHORS BE LIABLE FOR ANY CLAIM, DAMAGES OR
-- OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
-- ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
-- OTHER DEALINGS IN THE SOFTWARE.
--
-- For more information, please refer to <https://unlicense.org>
--

vim.pack.add {
    gh "nvim-lua/plenary.nvim",
    { src = gh "m00qek/baleia.nvim", tag = "v1.3.0" },
}

require("baleia").setup {}

vim.g.compile_mode = {
    default_command = "",
    baleia_setup = false,
    error_regexp_table = {
        odin = {
            regex = "^\\(.\\{-}\\)(\\([0-9]\\+\\):\\([0-9]\\+\\)) \\(.\\{-}\\):",
            filename = 1,
            row = 2,
            col = 3,
            type = { 4 },
        },
    },
    input_word_completion = true,
}

-- From plugin/command.lua

local command = vim.api.nvim_create_user_command
local compile_mode = require("compile-mode")

command("Compile", compile_mode.compile, {
	nargs = "?",
	bang = true,
	count = true,
	complete = function(_, cmdline)
		local cmd = cmdline:gsub("Compile%s+", "")
		local results = vim.fn.getcompletion(("!%s"):format(cmd), "cmdline")
		return results
	end,
})
command("Recompile", compile_mode.recompile, { bang = true, count = true })
command("NextError", compile_mode.next_error, { count = 1 })
command("PrevError", compile_mode.prev_error, { count = 1 })
command("CurrentError", compile_mode.current_error, {})
command("FirstError", compile_mode.first_error, { count = 1 })
command("QuickfixErrors", function()
	compile_mode.send_to_qflist()
	vim.cmd("botright copen")
end, {})
command("NextErrorFollow", compile_mode.next_error_follow, {})

-- From ftplugin/compilation.lua

local compile_mode = require("compile-mode")
local config = require("compile-mode.config.internal")
local log = require("compile-mode.log")

local bufnr = vim.api.nvim_get_current_buf()

local matchadd = vim.fn.matchadd

---@param cmd string
---@param expr string|function
---@param opts vim.api.keyset.user_command|nil
local function command(cmd, expr, opts)
	vim.api.nvim_buf_create_user_command(bufnr, cmd, expr, opts or {})
end

---@param mode string
---@param key string
---@param expr string|function
---@param opts vim.keymap.set.Opts|nil
local function set(mode, key, expr, opts)
	vim.keymap.set(mode, key, expr, vim.tbl_extend("force", { silent = true }, opts or {}, { buffer = bufnr }))
end

---@param event string|string[]
---@param opts vim.api.keyset.create_autocmd
local function autocmd(event, opts)
	vim.api.nvim_create_autocmd(
		event,
		vim.tbl_extend("force", {
			group = vim.api.nvim_create_augroup("compile-mode.nvim", { clear = false }),
		}, opts)
	)
end

vim.g.compilation_buffer = bufnr

matchadd("CompileModeInfo", "^Compilation \\zsfinished\\ze.*")
matchadd(
	"CompileModeError",
	"^Compilation \\zs\\(exited abnormally\\|interrupted\\|killed\\|terminated\\|segmentation fault\\)\\ze"
)
matchadd("CompileModeError", "^Compilation .* with code \\zs[0-9]\\+\\ze")
matchadd("CompileModeOutputFile", " --\\?o\\(utfile\\|utput\\)\\?[= ]\\zs\\(\\S\\+\\)\\ze")
matchadd(
	"CompileModeCheckTarget",
	"^[Cc]hecking \\([Ff]or \\|[Ii]f \\|[Ww]hether \\(to\\)\\?\\)\\?\\zs\\(.\\+\\)\\ze\\.\\.\\."
)
matchadd(
	"CompileModeCheckResult",
	"^[Cc]hecking \\([Ff]or \\|[Ii]f \\|[Ww]hether \\(to\\)\\?\\)\\?\\(.\\+\\)\\.\\.\\. *\\((cached) *\\)\\?\\zs.*\\ze"
)
matchadd(
	"CompileModeInfo",
	"^[Cc]hecking \\([Ff]or \\|[Ii]f \\|[Ww]hether \\(to\\)\\?\\)\\?\\(.\\+\\)\\.\\.\\. *\\((cached) *\\)\\?\\zsyes\\( .\\+\\)\\?\\ze$"
)
matchadd(
	"CompileModeError",
	"^[Cc]hecking \\([Ff]or \\|[Ii]f \\|[Ww]hether \\(to\\)\\?\\)\\?\\(.\\+\\)\\.\\.\\. *\\((cached) *\\)\\?\\zsno\\ze$"
)
for _, matcher in ipairs(config.directory_change_matchers) do
	matchadd("CompileModeDirectoryMessage", matcher.regex)
end

command("CompileGotoError", compile_mode.goto_error)
command("CompileDebugError", compile_mode.debug_error)
command("CompileInterrupt", compile_mode.interrupt)
command("CompileCloseBuffer", compile_mode.close_buffer)
command("CompileNextError", compile_mode.move_to_next_error, { count = 1 })
command("CompileNextFile", compile_mode.move_to_next_file, { count = 1 })
command("CompilePrevError", compile_mode.move_to_prev_error, { count = 1 })
command("CompilePrevFile", compile_mode.move_to_prev_file, { count = 1 })

set("n", "<cr>", "<cmd>CompileGotoError<cr>")
set("n", "<LeftMouse>", "<LeftMouse><cmd>CompileGotoError<cr>")
set("n", "<C-/>", "<cmd>CompileDebugError<cr>")
set("n", "<C-c>", "<cmd>CompileInterrupt<cr>")
set("n", "q", "<cmd>CompileCloseBuffer<cr>")
set("n", "<C-q>", "<cmd>QuickfixErrors<cr>")
set("n", "<C-r>", "<cmd>Recompile<cr>")
set("n", "<Tab>", "<cmd>CompileNextError<cr>")
set("n", "<S-Tab>", "<cmd>CompilePrevError<cr>")
set("n", "<C-g>n", "<cmd>CompileNextError<cr>")
set("n", "<C-g>p", "<cmd>CompilePrevError<cr>")
set("n", "<C-g>]", "<cmd>CompileNextFile<cr>")
set("n", "<C-g>[", "<cmd>CompilePrevFile<cr>")
set("n", "gf", compile_mode._gf)
set("n", "<C-w>f", compile_mode._CTRL_W_f)
set("n", "<C-g>f", "<cmd>NextErrorFollow<cr>")

autocmd("CursorMoved", {
	desc = "Next Error Follow",
	buffer = bufnr,
	callback = compile_mode._follow_cursor,
})

if not vim.b[bufnr].compilation_main_buffer then
	compile_mode._parse_errors(bufnr, 0, -1)

	autocmd({ "TextChanged", "TextChangedI" }, {
		desc = "Error Parsing",
		buffer = bufnr,
		callback = function()
			compile_mode._parse_errors(bufnr, 0, -1)
		end,
	})
end

-- From plugin/complition.vim
vim.cmd([[
function! CompileInputComplete(ArgLead, CmdLine, CursorPos)
	let HasNoSpaces = a:CmdLine =~ '^\S\+$'
	let Results = getcompletion('!' . a:CmdLine, 'cmdline')
	let TransformedResults = map(Results, 'HasNoSpaces ? v:val : a:CmdLine[:strridx(a:CmdLine, " ") - 1] . " " . v:val')
	return TransformedResults
endfunction

function! CompileInputCompleteWord(ArgLead, CmdLine, CursorPos)
	let Results = getcompletion('!' . a:CmdLine, 'cmdline')
	return Results
endfunction
]])
-- From plugin/highlights.vim
vim.cmd([[
function! s:CompileModeLoadColors()
	highlight default CompileModeMessage guifg=NONE gui=underline
	highlight default CompileModeMessageRow guifg=Magenta
	highlight default CompileModeMessageCol guifg=Cyan

	highlight default CompileModeError guifg=Red
	highlight default CompileModeWarning guifg=DarkYellow
	highlight default CompileModeInfo guifg=Green

	highlight default CompileModeCommandOutput guifg=#6699ff
	highlight default CompileModeDirectoryMessage guifg=#6699ff
	highlight default CompileModeOutputFile guifg=#9966cc
	highlight default CompileModeCheckResult cterm=bold gui=bold guifg=#ff9966
	highlight default CompileModeCheckTarget guifg=#ff9966

	highlight default link CompileModeErrorLocus Visual
endfunction

call s:CompileModeLoadColors()

autocmd ColorScheme * call s:CompileModeLoadColors()
]])
-- From plugin/statusline.vim
vim.cmd([[
function! CompileModeStatusline(Colors)
	return v:lua.require('compile-mode').statusline(a:Colors)
endfunction
]])


-- My stuff

map("n", "<leader>cc", ":Compile<CR>", {desc = "Compile Mode: Run [C]ompilation mode"})
map("n", "<leader>cr", ":Recompile<CR>", {desc = "Compile Mode: [R]ecompile project"})
map("n", "<leader>cn", ":NextError<CR>", {desc = "Compile Mode: Go to [N]ext error"})
map("n", "<leader>cp", ":PrevError<CR>", {desc = "Compile Mode: Go to [P]revious error"})
