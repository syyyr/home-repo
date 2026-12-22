local syyyr = require('syyyr')

local feedkey = function(key, mode)
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, true, true), mode, true)
end

vim.cmd('packadd! nvim-cmp')
vim.cmd('packadd! cmp-nvim-lsp')
vim.cmd('packadd! cmp-buffer')
vim.cmd('packadd! vim-vsnip')
vim.cmd('packadd! cmp-vsnip')
vim.cmd('packadd! cmp-path')

local cmp = require('cmp')
local cmp_types = require('cmp.types')

syyyr.inoremap('<c-b>', function() cmp.scroll_docs(-4) end)
syyyr.inoremap('<c-f>', function() cmp.scroll_docs(4) end)
syyyr.inoremap('<cr>', function()
    if cmp.confirm({select = false}) then
        return
    end

    feedkey('<cr>', 'n')
end)
syyyr.inoremap('<c-e>', function() cmp.abort() end)
syyyr.inoremap('<c-space>', function() cmp.complete() end)
syyyr.inoremap('<c-n>', function()
    if cmp.visible() then
        cmp.select_next_item({ behavior = cmp_types.cmp.SelectBehavior.Insert })
    else
        cmp.complete()
    end
end)
syyyr.inoremap('<c-p>', function()
    if cmp.visible() then
        cmp.select_prev_item({ behavior = cmp_types.cmp.SelectBehavior.Insert })
    else
        cmp.complete()
    end
end)
local jump_snippet_if_possible = function(offset)
    return function()
        if vim.fn['vsnip#jumpable'](offset) == 1 then
            if offset == 1 then
                feedkey('<plug>(vsnip-jump-next)', '')
            else
                feedkey('<plug>(vsnip-jump-prev)', '')
            end

            return
        end

        feedkey('<tab>', 'n')
    end
end
syyyr.inoremap('<tab>', jump_snippet_if_possible(1))
syyyr.snoremap('<tab>', jump_snippet_if_possible(1))
syyyr.inoremap('<s-tab>', jump_snippet_if_possible(-1))
syyyr.snoremap('<s-tab>', jump_snippet_if_possible(-1))

cmp.setup({
    sources = cmp.config.sources({
        {name = 'nvim_lsp'},
        {
            name = 'buffer',
            option = {
                get_bufnrs = function()
                    return vim.api.nvim_list_bufs()
                end
            }
        },
        {name = 'vsnip'},
        {name = 'path'}
    }),
    snippet = {
        expand = function(args)
            vim.fn['vsnip#anonymous'](args.body)
        end,
    },
})

vim.cmd('packadd! nvim-lspconfig')


vim.cmd('packadd! SchemaStore.nvim')
vim.cmd('packadd! rustaceanvim')
vim.cmd('packadd! clangd_extensions.nvim')

vim.lsp.inlay_hint.enable()
for _, lsp_def in ipairs({
    {'bashls'},
    {'clangd', { cmd = {'clangd', '--background-index', '-j=6', '--clang-tidy', '--header-insertion=never', '--completion-style=detailed'}}},
    {'cmake'},
    {'crates', {
        cmd = { '/usr/bin/crates-lsp' },
        filetypes = { 'toml' },
        root_markers = { 'Cargo.toml', '.git' },
        init_options = {
            up_to_date_hint = '',
            should_print_up_to_date = false,
        }
    }},
    {'denols'},
    {'dockerls'},
    {'home_assistant', {
        workspace_required = true
    }},
    {'jsonls', {
        settings = {
            json = {
                schemas = require('schemastore').json.schemas(),
                validate = { enable = true },
            },
        },
    }},
    {'lua_ls', {
        settings = {
            Lua = {
                runtime = {
                    version = 'LuaJIT'
                },
                diagnostics = {
                    globals = {'vim'},
                    disable = {
                        'empty-block',
                        'trailing-space'
                    }
                },
                workspace = {
                    -- Make the server aware of Neovim runtime files
                    library = vim.api.nvim_get_runtime_file("", true),
                },
            }
        }
    }},
    {'oxlint', {
        settings = {
            run = 'onSave',
        },
        before_init = function(init_params, config)
            local oxlint_base = assert(loadfile(vim.api.nvim_get_runtime_file("lsp/oxlint.lua", false)[1]))()
            oxlint_base.before_init(init_params, config)

            if init_params.capabilities.workspace then
                init_params.capabilities.workspace.diagnostics = nil
            end
        end,
    }},
    {'pylsp', {
        settings = {
            pylsp = {
                plugins = {
                    ruff = { enabled = true }
                }
            }
        }
    }},
    {'rust-analyzer', {
        settings = {
            ['rust-analyzer'] = {
                cargo = {
                    targetDir = true,
                }
            },
        },
    }, 'no-enable'},
    {'systemd_lsp'},
    {'qmlls', {
        filetypes = {'qml'},
        cmd = {'qmlls6', '-b', 'build'}
    }},
    {'termux_language_server'},
    {'ts_ls', {
        init_options = {
            plugins = {
                {
                    name = "@vue/typescript-plugin",
                    location = "/usr/lib/node_modules/@vue/language-server",
                    languages = {"javascript", "typescript", "vue"},
                },
            },
            preferences = {
                preferTypeOnlyAutoImports = true,
            }
        },
        settings = {
            javascript = {
                format = {
                    insertSpaceAfterOpeningAndBeforeClosingNonemptyBraces = false,
                }
            },
            typescript = {
                format = {
                    insertSpaceAfterOpeningAndBeforeClosingNonemptyBraces = false,
                }
            },
        },
        filetypes = {
            "javascript",
            "typescript",
            "vue",
        },
    }},
    {'vimls'},
    {'vue_ls'},
    {'yamlls', {
        settings = {
            redhat = {
                telemetry = {
                    enabled = false
                }
            },
            yaml = {
                customTags = {
                    '!include_dir_merge_named scalar',
                    '!input scalar',
                },
            }
        }
    }},
    {'yang_lsp'},
}) do
    if lsp_def[2] then
        vim.lsp.config(lsp_def[1], lsp_def[2])
    end

    if lsp_def[3] ~= 'no-enable' then
        vim.lsp.enable(lsp_def[1])
    end

end

vim.cmd('packadd! plenary.nvim')
vim.cmd('packadd! none-ls.nvim')
local null_ls = require('null-ls')
null_ls.setup({
    sources = {
        null_ls.builtins.diagnostics.actionlint,
        null_ls.builtins.diagnostics.checkmake,
        null_ls.builtins.diagnostics.clazy,
        null_ls.builtins.diagnostics.selene,
        null_ls.builtins.diagnostics.vint,

        null_ls.builtins.diagnostics.cmake_lint.with({
            extra_args = {
                '--disabled-codes',
                'C0103', -- invalid variable name
                'C0111', -- missing docstring
                'C0306', -- indentation
                'C0307', -- indentation
            }
        }),
        null_ls.builtins.diagnostics.gitlint.with({
            extra_args = {
                '--ignore',
                'body-is-missing,body-min-length,title-min-length',
            }
        }),
    },
})

cmp.setup.filetype('cpp', {
    sorting = {
        comparators = {
            require('clangd_extensions.cmp_scores'),
            cmp.config.compare.offset,
            cmp.config.compare.recently_used,
            cmp.config.compare.exact,
            cmp.config.compare.kind,
            cmp.config.compare.sort_text,
            cmp.config.compare.length,
            cmp.config.compare.order,
        },
    },
})

vim.cmd('packadd! lsp_signature.nvim')
require('lsp_signature').setup({
    bind = true,
    handler_opts = {
      border = "rounded"
    },
    hint_enable = false
})

vim.cmd('packadd! nvim-custom-diagnostic-highlight')
require('nvim-custom-diagnostic-highlight').setup({
    extra_patterns = {
        'code is inactive due to',
        'unreachable expression',
    }
})

vim.api.nvim_create_user_command('CF', function()
    vim.lsp.buf.code_action({
        filter = function (x)
            return x.disabled == nil
        end
    })
end, {nargs = 0})
vim.api.nvim_create_user_command('Cref', function() vim.lsp.buf.references() end, {nargs = 0})
vim.api.nvim_create_user_command('CQ', function() vim.diagnostic.setloclist({severity = vim.diagnostic.severity.ERROR}) end, {nargs = 0})
vim.api.nvim_create_user_command('CQA', function () vim.diagnostic.setqflist() end, {nargs = 0})

local function make_ignore_diagnostics(original_handler, ignore_message, ignore_codes)
    if ignore_codes == nil then
        ignore_codes = {}
    end
    return function(namespace, bufnr, diagnostics, opts)
        ---@param diagnostic { code: unknown, message: string }
        local filtered_diagnostics = vim.iter(diagnostics):filter(function(diagnostic)
            ---@param x string
            local passes_msg = vim.iter(ignore_message):all(function(x)
                return not string.find(string.lower(diagnostic.message), x)
            end)
            local passes_code = vim.iter(ignore_codes):all(function(x)
                if diagnostic.code == nil then
                    return true
                end

                return diagnostic.code ~= x
            end)
            return passes_msg and passes_code
        end):totable()
        original_handler(namespace, bufnr, filtered_diagnostics, opts)
    end
end

local unused_strings = {"unused", "not used", "never read", "never used"}
-- stable/nightly change - and _
local unused_codes = {"inactive-code", "inactive_code", "unused_variables"}

vim.diagnostic.handlers.underline.show = make_ignore_diagnostics(vim.diagnostic.handlers.underline.show, unused_strings, unused_codes)
vim.diagnostic.handlers.signs.show = make_ignore_diagnostics(vim.diagnostic.handlers.signs.show, unused_strings, unused_codes)
vim.diagnostic.handlers.virtual_text.show = make_ignore_diagnostics(vim.diagnostic.handlers.virtual_text.show, unused_strings, unused_codes)

syyyr.nnoremap('<c-space>', function()
    vim.b.skip_diagnostic_float = true
    vim.lsp.buf.hover()
end)

syyyr.nnoremap('<c-]>', function ()
    vim.lsp.buf.definition({
        loclist = true
    })
end)
syyyr.nnoremap('<c-[>', function ()
    vim.lsp.buf.type_definition({
        loclist = true
    })
end)
syyyr.nnoremap('<c-w><c-[>', '<c-w><c-v><c-[>')

vim.api.nvim_create_autocmd({'CursorHold', 'DiagnosticChanged'}, {
    callback = function()
        if vim.v.exiting ~= vim.NIL then
            return
        end
        if vim.b.skip_diagnostic_float then
            vim.b.skip_diagnostic_float = false
            return
        end
        if vim.api.nvim_buf_is_loaded(0) then
            vim.diagnostic.open_float({focus = false, scope = 'cursor'})
        end
    end,
    group = vim.api.nvim_create_augroup('LSPDiagnostic', {clear = true})
})

local function format_diagnostic(diagnostic)
    local res = diagnostic.message
    local code = diagnostic.code and diagnostic.code or 'unknown-code'
    return res .. ' (' .. code .. ')'
end

vim.diagnostic.config({
    virtual_text = {
        format = function(diagnostic)
            if diagnostic.severity == vim.diagnostic.severity.ERROR or diagnostic.message:find('fix available') then
                return format_diagnostic(diagnostic)
            end
            return (nil)--[[@as string]] -- The function does handle nil.
        end
    },
    severity_sort = true,
    float = {
        header = '',
        suffix = '',
        source = true,
        format = format_diagnostic
    },
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = '>>',
            [vim.diagnostic.severity.WARN] = '--',
            [vim.diagnostic.severity.INFO] = '--',
            [vim.diagnostic.severity.HINT] = '--'
        }
    }
})
