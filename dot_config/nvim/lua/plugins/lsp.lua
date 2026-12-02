---------------
-- LSP：lspm 提供二进制，lspconfig 提供默认参数
---------------
vim.pack.add({
	'https://github.com/neovim/nvim-lspconfig',
	'https://github.com/mason-org/mason.nvim',
})

-- bashls / pyright 仍然由 mason 提供，所以这里保留
require('mason').setup()

-- capabilities 取自 blink.cmp；init.lua 保证 plugins/cmp 先于本模块加载
local cmp = require('blink.cmp')

vim.lsp.config('*', {
	capabilities = cmp.get_lsp_capabilities(),
})

-- lspm 只回答「二进制在哪、带什么参数」；具体配置仍在下面各 server 里自己写。
-- 解析失败（没装 / lspm 不在 PATH）时返回 nil，自动回落到 lspconfig 的默认 cmd。
local LSPM = vim.fn.exepath('lspm')

local function lspm_config(name)
	if LSPM == '' then
		return nil
	end
	local out = vim.system({ LSPM, 'resolve', name }, { text = true }):wait()
	local ok, info = pcall(vim.json.decode, out.stdout or '')
	if not ok or type(info) ~= 'table' or not info.install_valid then
		return nil
	end

	local cmd = { info.bin_path }
	vim.list_extend(cmd, info.args or {})

	local cfg = { cmd = cmd }
	if info.env and next(info.env) ~= nil then
		cfg.cmd_env = info.env
	end
	return cfg
end

-- lspm 里的名字 → lspconfig 里的名字
for lspm_name, nvim_name in pairs({
	clangd = 'clangd',
	gopls = 'gopls',
	['lua-language-server'] = 'lua_ls',
	['rust-analyzer'] = 'rust_analyzer',
}) do
	local cfg = lspm_config(lspm_name)
	if cfg then
		vim.lsp.config(nvim_name, cfg)
	end
end

vim.lsp.config('lua_ls', {
	settings = {
		Lua = {
			workspace = { library = vim.api.nvim_get_runtime_file('', true), checkThirdParty = false },
			diagnostics = { globals = { 'vim' } },
			telemetry = { enable = false },
		},
	},
})

vim.lsp.config('rust_analyzer', {
	settings = {
		['rust-analyzer'] = {
			check = { command = 'clippy' },
			cargo = { allFeatures = true },
			procMacro = { enable = true },
		},
	},
})

vim.lsp.enable({ 'clangd', 'gopls', 'lua_ls', 'rust_analyzer', 'bashls', 'pyright' })
