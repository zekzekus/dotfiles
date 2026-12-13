local map = vim.keymap.set
local silent = { silent = true }

-- Files and buffers
map('n', { '<leader>ff', '<leader><space>', 'ff' }, '<cmd>Telescope find_files theme=dropdown previewer=false<cr>', silent)
map('n', '<leader>fj', '<cmd>Telescope find_files theme=dropdown cwd=~/.cache/junkfile prompt_title=Junkfiles<cr>', silent)
map('n', '<leader>fs', '<cmd>w<cr>', silent)
map('n', '<leader>fW', [[<cmd>%s/\s\+$//<cr>:let @/=''<cr>]], silent)
map('n', '<leader>ft', '<cmd>Neotree left toggle<cr>', silent)
map('n', '<leader>fT', '<cmd>TagbarToggle<cr>', silent)
map('n', '<leader>op', '<cmd>Neotree float toggle<cr>', silent)
map('n', '<leader>bb', '<cmd>Telescope buffers theme=dropdown previewer=false<cr>', silent)
map('n', '<leader>bd', '<cmd>bdelete<cr>', silent)
map('n', { '<leader><tab>', '<leader>`' }, '<cmd>b#<cr>', silent)
map('n', '<leader>qq', '<cmd>SmartClose<cr>', silent)

-- Version control
map('n', '<leader>gg', '<cmd>Neogit<cr>', silent)
map('n', '<leader>jj', '<cmd>Neojj<cr>', silent)

-- Search and navigation
map('n', '<leader>/', ':Zgrep<space>')
map('n', '<leader>*', ':Zgrep<space><c-r><c-w><cr>', silent)
map('n', '<leader>ss', '<cmd>Telescope ctags_outline outline<cr>', silent)
map('n', '<leader>sS', '<cmd>Telescope lsp_document_symbols<cr>', silent)
map('n', '<leader>sl', '<cmd>Telescope current_buffer_fuzzy_find previewer=false<cr>', silent)
map('n', 'gd', '<cmd>Telescope lsp_definitions<cr>', silent)
map('n', '<leader>dd', '<cmd>Telescope diagnostics bufnr=0 previewer=false<cr>', silent)
map('n', '<leader>dD', '<cmd>Telescope diagnostics<cr>', silent)
map('n', 'n', 'nzzzv', silent)
map('n', 'N', 'Nzzzv', silent)
map('n', '<bs>', function()
  vim.cmd.nohlsearch()
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace('nvim.multicursor'), 0, -1)
end, silent)
map('n', '<leader>V', 'V`]', silent)

map('c', '<c-n>', '<down>')
map('c', '<c-p>', '<up>')
