-- <F5>: save and run the current file in a terminal split below.
-- Reuses an existing terminal window in the current tab if there is one.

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

local function find_term_win()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == 'terminal' then
      local chan = vim.bo[buf].channel
      -- skip terminals whose job has exited
      if chan > 0 and vim.fn.jobwait({ chan }, 0)[1] == -1 then
        return win, chan
      end
    end
  end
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
  local origin = vim.api.nvim_get_current_win()

  local win, chan = find_term_win()
  if win then
    vim.api.nvim_win_call(win, function()
      vim.cmd 'normal! G' -- keep the terminal following output
    end)
  else
    vim.cmd 'belowright 15split'
    vim.cmd 'terminal'
    win = vim.api.nvim_get_current_win()
    chan = vim.bo.channel
  end

  vim.fn.chansend(chan, 'clear; cd ' .. dir .. ' && ' .. cmd .. '\n')
  vim.api.nvim_win_call(win, function()
    vim.cmd 'normal! G'
  end)
  if vim.api.nvim_win_is_valid(origin) then
    vim.api.nvim_set_current_win(origin)
  end
end

vim.keymap.set({ 'n', 'i' }, '<F5>', function()
  vim.cmd 'stopinsert'
  run_current()
end, { desc = 'Run current file in terminal split' })
