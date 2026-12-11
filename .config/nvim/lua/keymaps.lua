-- <F5>: save and run the current file in a tmux pane below nvim.
-- Reuses the pane it opened earlier if it's still alive.

local runners = {
  python = 'python3 %s',
  lua = 'lua %s',
  sh = 'bash %s',
  bash = 'bash %s',
  zsh = 'zsh %s',
  javascript = 'node %s',
  typescript = 'npx tsx %s',
  go = 'go run %s',
  ruby = 'ruby %s',
  perl = 'perl %s',
  php = 'php %s',
  rust = 'cargo run',
  c = 'gcc %s -o /tmp/nvim_run_out && /tmp/nvim_run_out',
  cpp = 'g++ %s -o /tmp/nvim_run_out && /tmp/nvim_run_out',
  java = 'java %s',
}

local tmux_pane -- id of the tmux pane we opened (e.g. "%5")

local function tmux(args)
  local cmd = vim.list_extend({ 'tmux' }, args)
  local out = vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  return vim.trim(out)
end

local function pane_alive(id)
  if not id then
    return false
  end
  local out = tmux { 'list-panes', '-a', '-F', '#{pane_id}' }
  return out ~= nil and vim.tbl_contains(vim.split(out, '\n'), id)
end

local function run_current()
  local tmpl = runners[vim.bo.filetype]
  if not tmpl then
    vim.notify('No runner configured for filetype "' .. vim.bo.filetype .. '"', vim.log.levels.WARN)
    return
  end
  if vim.bo.buftype == 'terminal' then
    return
  end
  if vim.bo.modified and vim.bo.buftype == '' and vim.api.nvim_buf_get_name(0) ~= '' then
    vim.cmd 'write'
  end
  local file = vim.fn.expand '%:p'
  if file == '' then
    vim.notify('Buffer has no file', vim.log.levels.WARN)
    return
  end

  local cmd = tmpl:find('%%s') and tmpl:format(vim.fn.shellescape(file)) or tmpl
  local dir = vim.fn.shellescape(vim.fn.expand '%:p:h')

  if vim.env.TMUX == nil or vim.env.TMUX == '' then
    vim.notify('Not running inside tmux', vim.log.levels.WARN)
    return
  end

  local line = 'clear; cd ' .. dir .. ' && ' .. cmd
  if not pane_alive(tmux_pane) then
    -- new pane below, without stealing focus from nvim
    tmux_pane = tmux { 'split-window', '-d', '-v', '-l', '15', '-c', vim.fn.expand '%:p:h', '-P', '-F', '#{pane_id}' }
    if not tmux_pane then
      vim.notify('Failed to open tmux pane', vim.log.levels.ERROR)
      return
    end
  end
  -- If the pane is scrolled back (copy-mode), send-keys would be interpreted as
  -- copy-mode commands (search, jump, ...). Cancel it first; errors if not in a mode.
  tmux { 'send-keys', '-t', tmux_pane, '-X', 'cancel' }
  tmux { 'send-keys', '-t', tmux_pane, line, 'Enter' }
end

vim.keymap.set({ 'n', 'i' }, '<F5>', function()
  vim.cmd 'stopinsert'
  run_current()
end, { desc = 'Run current file in tmux pane' })
