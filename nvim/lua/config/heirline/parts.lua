local prequire = require('utils').prequire

local common      = prequire('hardline.common')
local dark_theme  = prequire('config.heirline.zekus_theme')
local light_theme = prequire('config.heirline.zekus_theme_light')
local conditions  = prequire('heirline.conditions')

local fmt = string.format

local M = {}

local vim = vim

local function current_theme()
  return vim.o.background == 'light' and light_theme or dark_theme
end

M.get_filename = function()
  return vim.fn.expand('%:~:.')
end

M.get_tabline_filename = function(tabnr)
  local buflist = vim.fn.tabpagebuflist(tabnr)
  local winnr = vim.fn.tabpagewinnr(tabnr)
  local bufnr = buflist[winnr]

  local file = vim.fn.bufname(bufnr)
  local buftype = vim.fn.getbufvar(bufnr, '&buftype')
  local filetype = vim.fn.getbufvar(bufnr, '&filetype')

  local retval = ""
  if buftype == 'help' then
    retval = 'help:' .. vim.fn.fnamemodify(file, ':t:r')
  elseif buftype == 'quickfix' then
    retval = 'quickfix'
  elseif filetype == 'TelescopePrompt' then
    retval = 'Telescope'
  elseif filetype == 'git' then
    retval = 'Git'
  elseif filetype == 'fugitive' then
    retval = 'Fugitive'
  elseif file:sub(file:len()-2, file:len()) == 'FZF' then
    retval = 'FZF'
  elseif buftype == 'terminal' then
    local _, mtch = string.match(file, 'term:(.*):(%a+)')
    retval = mtch ~= nil and mtch or vim.fn.fnamemodify(vim.env.SHELL, ':t')
  elseif file == '' then
    retval = '[No Name]'
  else
    if #buflist > 1 then
      retval = fmt('buffers (%s)', #buflist)
    else
      retval = vim.fn.pathshorten(vim.fn.fnamemodify(file, ':p:~:t'))
    end
  end
  return fmt(' [%s] %s ', tabnr, retval)
end

M.get_dirname = function()
  return vim.fn.fnamemodify(vim.fn.getcwd(), ':~')
end

M.get_readonly = function()
  if vim.bo.readonly then
    return '[RO]'
  end
  return ''
end

M.get_modified = function()
  if vim.bo.modified then
    return '[+]'
  end
  if not vim.bo.modifiable then
    return '[-]'
  end
  return ''
end

M.create_part = function(item_fn, class)
  return {
    provider = function()
      local item = item_fn()
      if item == '' then
        return item
      end
      return fmt(' %s ', item)
    end,
    init = function(self)
      self.mode = common.modes[vim.fn.mode()] or common.modes['?']
    end,
    hl = function(self)
      local theme = current_theme()
      local state = 'active'
      if class == 'mode' then
        state = self.mode.state
      end
      if conditions.is_active() then
        return {
          fg = theme[class][state]['guifg'],
          bg = theme[class][state]['guibg'],
        }
      else
        return {
          fg = theme[class]['inactive']['guifg'],
          bg = theme[class]['inactive']['guibg'],
        }
      end
    end
  }
end

local missing = {}
vim.api.nvim_create_autocmd({ 'BufEnter', 'FileType', 'DirChanged' }, {
  callback = function() missing = {} end,
})
vim.api.nvim_create_autocmd({ 'LspAttach', 'LspDetach' }, {
  callback = function() vim.schedule(vim.cmd.redrawstatus) end,
})

local function lsp_states()
  local states = { ready = {}, starting = {}, missing = {}, idle = {} }
  local active = {}
  -- Include clients waiting for the server's initialize response.
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0, _uninitialized = true })) do
    active[client.name] = client.initialized and 'ready' or active[client.name] or 'starting'
  end
  for name, state in pairs(active) do
    table.insert(states[state], name)
  end

  -- Either Nix server is sufficient; Python's ty and ruff are complementary.
  if vim.bo.filetype == 'nix' and (active.nil_ls or active.nixd) then
    return states
  end
  for _, config in ipairs(vim.lsp.get_configs({ enabled = true, filetype = vim.bo.filetype })) do
    if not active[config.name] then
      if missing[config.name] == nil then
        missing[config.name] = type(config.cmd) == 'table' and vim.fn.executable(config.cmd[1]) == 0
      end
      table.insert(missing[config.name] and states.missing or states.idle, config.name)
    end
  end
  return states
end

local function lsp_group(state, icon, class, group_state)
  return {
    provider = function(self)
      local names = self.servers[state]
      if #names == 0 then return '' end
      table.sort(names)
      return fmt(' %s %s ', icon, table.concat(names, ','))
    end,
    hl = function()
      local color = current_theme()[class][group_state]
      return { fg = color.guifg, bg = color.guibg }
    end,
  }
end

M.lsp = {
  condition = function() return vim.bo.buftype == '' and vim.bo.filetype ~= '' end,
  init = function(self) self.servers = lsp_states() end,
  lsp_group('ready', '●', 'high', 'active'),
  lsp_group('starting', '◐', 'high', 'inactive'),
  lsp_group('idle', '○', 'high', 'inactive'),
  lsp_group('missing', '○', 'warning', 'active'),
}

local function get_diagnostic(prefix, severity)
  local count = vim.diagnostic.count(0)[severity] or 0
  return count > 0 and fmt('%s:%d', prefix, count) or ''
end

M.get_lsp_errors = function()
  return get_diagnostic('E', vim.diagnostic.severity.ERROR)
end

M.get_lsp_warnings = function()
  return get_diagnostic('W', vim.diagnostic.severity.WARN)
end

return M
