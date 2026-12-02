vim.keymap.set('n', '<leader>1', function()
  vim.cmd('VimtexView')
end, { desc = 'View Latex File', buffer = true })

vim.keymap.set('n', '<leader>lc', function()
  vim.cmd('VimtexCompile') -- This starts continous compilation
end, { desc = 'Compile Latex File', buffer = true })

vim.keymap.set('n', '<leader>lC', function()
  vim.cmd('VimtexClean')
  -- Delete the build folder if it exists
  vim.fn.delete(vim.fn.expand('%:p:h') .. '/build', 'rf')
end, { desc = 'Clean Latex Compilation Folder', buffer = true })

vim.keymap.set('n', '<leader>ls', function()
  vim.cmd('lsp enable ltex_plus')
  ---@diagnostic disable-next-line: missing-fields
  require('trouble').toggle({
    mode = 'diagnostics',
    filter = function(items)
      return vim.tbl_filter(function(item)
        -- vim.notify(item['item.source'], vim.log.levels.INFO, {}) -- Wow that took a while
        return item['item.source'] == 'LTeX'
      end, items)
    end,
  })
end, { desc = 'Ltex Spelling QFix', buffer = true })

-- Map 'tse' to the Toggle Star function
vim.keymap.set('n', 'tse', '<Plug>(vimtex-env-toggle-star)', { buffer = true, desc = "VimTeX: Toggle Star (Revert)" })

-- In LaTeX, we want section jumps, not matchit jumps
vim.keymap.set({ 'n', 'x', 'o' }, ']]', '<plug>(vimtex-]M)', { buffer = true, remap = true })
vim.keymap.set({ 'n', 'x', 'o' }, '[[', '<plug>(vimtex-[m)', { buffer = true, remap = true })

-- `dim` empties the $..$ around the cursor with mini.ai's $ object (the nearest $ on either side).
-- Not vimtex's i$: it can't pair $ while treesitter highlighting has the regex syntax off
vim.keymap.set('o', 'im', function()
  require('mini.ai').select_textobject('i', '$')
end, { buffer = true, desc = 'inner math' })

-- Enable soft wrapping and wrap at words instead of hard characters
vim.opt_local.wrap = true
vim.opt_local.linebreak = true
-- Disable automatic line breaking
vim.opt_local.formatoptions:remove('t') -- Don't auto-wrap text when typing

-- Move by visual line, but by real line with a count so `5j` matches the relative numbers
vim.keymap.set({ 'n', 'x' }, 'j', "v:count == 0 ? 'gj' : 'j'", { buffer = true, silent = true, expr = true })
vim.keymap.set({ 'n', 'x' }, 'k', "v:count == 0 ? 'gk' : 'k'", { buffer = true, silent = true, expr = true })

-- texlab's symbols are the document outline: sections, labels, environments
vim.keymap.set('n', '<leader>fs', function()
  require('fzf-lua').lsp_document_symbols()
end, { desc = 'Find Sections/Labels', buffer = true })

-- \begin{restatable}[title]{theorem}{fooThm} defines \fooThm, so teach 'define' about it and
-- definition search (:djump, [<C-d>) finds it, also through \input files.
-- vimtex overwrites 'define' after this file runs, hence its init event
vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('tex_restatable_define', { clear = true }),
  pattern = 'VimtexEventInitPost',
  desc = 'Add restatable to vimtex define',
  callback = function()
    if not vim.bo.define:find('restatable', 1, true) then
      vim.bo.define = vim.bo.define .. [=[|\\begin\{restatable\*?\}(\[[^]]*\])?\{[^}]*\}]=]
    end
  end,
})

-- gd tries 'define' first (restatables, \newcommand, ...), then the LSP
vim.keymap.set('n', 'gd', function()
  if not pcall(vim.cmd.djump, vim.fn.expand('<cword>')) then
    require('fzf-lua').lsp_definitions({ reuse_win = true })
  end
end, { desc = 'Definitions', buffer = true })

-- Shade every {} group enclosing the cursor (EnclosingBraces) and mark its braces.
-- Walks the treesitter tree, so escaped \{ and braces in comments are ignored
local enclosing_braces_ns = vim.api.nvim_create_namespace('enclosing_braces')
local enclosing_braces_group = vim.api.nvim_create_augroup('enclosing_braces', { clear = false })
local buf = vim.api.nvim_get_current_buf()
-- this file reruns whenever the filetype is set again, so don't stack autocmds
vim.api.nvim_clear_autocmds({ group = enclosing_braces_group, buffer = buf })
vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI', 'TextChanged', 'BufLeave' }, {
  group = enclosing_braces_group,
  buffer = buf,
  desc = 'Highlight the {} groups enclosing the cursor',
  callback = function(ev)
    vim.api.nvim_buf_clear_namespace(ev.buf, enclosing_braces_ns, 0, -1)
    if ev.event == 'BufLeave' then
      return
    end
    local ok, parser = pcall(vim.treesitter.get_parser, ev.buf, nil, { error = false })
    if not ok or not parser then
      return
    end
    -- the tree lags behind the last edit until the next redraw
    parser:parse()
    local node = vim.treesitter.get_node({ bufnr = ev.buf })
    while node do
      local open, close = node:child(0), node:child(node:child_count() - 1)
      if open and open:type() == '{' and close:type() == '}' then
        local sr, sc, er, ec = node:range()
        -- below the brace marks so they keep MatchParen
        vim.hl.range(ev.buf, enclosing_braces_ns, 'EnclosingBraces', { sr, sc }, { er, ec },
          { priority = vim.hl.priorities.user - 1 })
        vim.hl.range(ev.buf, enclosing_braces_ns, 'MatchParen', { sr, sc }, { sr, sc + 1 })
        vim.hl.range(ev.buf, enclosing_braces_ns, 'MatchParen', { er, ec - 1 }, { er, ec })
      end
      node = node:parent()
    end
  end,
})
