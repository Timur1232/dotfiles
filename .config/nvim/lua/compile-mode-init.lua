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
    baleia_setup = true,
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

map("n", "<leader>cc", ":Compile<CR>", {desc = "Compile Mode: Run [C]ompilation mode"})
map("n", "<leader>cr", ":Recompile<CR>", {desc = "Compile Mode: [R]ecompile project"})
map("n", "<leader>cn", ":NextError<CR>", {desc = "Compile Mode: Go to [N]ext error"})
map("n", "<leader>cp", ":PrevError<CR>", {desc = "Compile Mode: Go to [P]revious error"})
