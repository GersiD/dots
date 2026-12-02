return {
  {
    'echasnovski/mini.ai',
    version = false,
    dependencies = { 'folke/which-key.nvim', 'nvim-treesitter-textobjects' },
    opts = function()
      local ai = require('mini.ai')
      return {
        n_lines = 500,
        search_method = 'cover',
        custom_textobjects = {
          o = ai.gen_spec.treesitter({
            a = { '@block.outer', '@conditional.outer', '@loop.outer' },
            i = { '@block.inner', '@conditional.inner', '@loop.inner' },
          }, {}),
          f = ai.gen_spec.treesitter({ a = '@function.outer', i = '@function.inner' }, {}),
          c = ai.gen_spec.treesitter({ a = '@class.outer', i = '@class.inner' }, {}),
          g = function()
            local from = { line = 1, col = 1 }
            local to = {
              line = vim.fn.line('$'),
              col = math.max(vim.fn.getline('$'):len(), 1)
            }
            return { from = from, to = to }
          end
        },
      }
    end,
    config = function(_, opts)
      require('mini.ai').setup(opts)
      -- register all text objects with which-key
      ---@type table<string, string|table>
      vim.api.nvim_create_autocmd('User', {
        pattern = 'LazyLoad',
        once = true,
        callback = function()
          local objects = {
            { ' ', desc = 'whitespace' },
            { '"', desc = '" string' },
            { "'", desc = "' string" },
            { '(', desc = '() block' },
            { ')', desc = '() block with ws' },
            { '<', desc = '<> block' },
            { '>', desc = '<> block with ws' },
            { '?', desc = 'user prompt' },
            { 'U', desc = 'use/call without dot' },
            { '[', desc = '[] block' },
            { ']', desc = '[] block with ws' },
            { '_', desc = 'underscore' },
            { '`', desc = '` string' },
            { 'a', desc = 'argument' },
            { 'b', desc = ')]} block' },
            { 'c', desc = 'class' },
            { 'd', desc = 'digit(s)' },
            { 'e', desc = 'CamelCase / snake_case' },
            { 'f', desc = 'function' },
            { 'g', desc = 'entire file' },
            { 'i', desc = 'indent' },
            { 'o', desc = 'block, conditional, loop' },
            { 'q', desc = 'quote `"\'' },
            { 't', desc = 'tag' },
            { 'u', desc = 'use/call' },
            { '{', desc = '{} block' },
            { '}', desc = '{} with ws' },
          }

          local ret = { mode = { 'o', 'x' } }
          ---@type table<string, string>
          local mappings = vim.tbl_extend('force', {}, {
            around = 'a',
            inside = 'i',
            around_next = 'an',
            inside_next = 'in',
            around_last = 'al',
            inside_last = 'il',
          }, opts.mappings or {})
          mappings.goto_left = nil
          mappings.goto_right = nil

          for name, prefix in pairs(mappings) do
            name = name:gsub('^around_', ''):gsub('^inside_', '')
            ret[#ret + 1] = { prefix, group = name }
            for _, obj in ipairs(objects) do
              local desc = obj.desc
              if prefix:sub(1, 1) == 'i' then
                desc = desc:gsub(' with ws', '')
              end
              ret[#ret + 1] = { prefix .. obj[1], desc = obj.desc }
            end
          end
          require('which-key').add(ret, { notify = false })
        end,
      })
    end,
    keys = {
      { 'a', mode = { 'x', 'o' } },
      { 'i', mode = { 'x', 'o' } },
      { '[' },
      { ']' },
    },
  },
  {
    'nvim-treesitter/nvim-treesitter-textobjects',
    branch = 'main',
    dependencies = 'nvim-treesitter/nvim-treesitter'
  },
  {
    'echasnovski/mini.bufremove',
    keys = {
      {
        '<leader>bd',
        function()
          require('mini.bufremove').delete(0, true)
        end,
        desc = 'Delete Buffer',
      },
    },
  },
  {
    'echasnovski/mini.icons',
    lazy = true,
    opts = {
      file = {
        ['.keep'] = { glyph = '󰊢', hl = 'MiniIconsGrey' },
        ['devcontainer.json'] = { glyph = '', hl = 'MiniIconsAzure' },
      },
      filetype = {
        dotenv = { glyph = '', hl = 'MiniIconsYellow' },
      },
    },
    init = function()
      package.preload['nvim-web-devicons'] = function()
        require('mini.icons').mock_nvim_web_devicons()
        return package.loaded['nvim-web-devicons']
      end
    end,
  },
}
