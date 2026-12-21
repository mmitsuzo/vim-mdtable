# vim-mdtable

A Vim plugin that aligns and compacts Markdown tables.

- **Align**: line up the `|` characters so that tables are easy to read.
- **Compact**: remove extra spaces so that Git diffs stay small.
- **Auto-align**: align the table when leaving Insert mode (opt-in).

Full-width characters (such as Japanese) are aligned correctly.

## Requirements

Vim 8.2 or later, or Neovim. No external commands or other plugins are needed.

## Installation

With Vim's built-in packages:

```sh
git clone https://github.com/mmitsuzo/vim-mdtable.git ~/.vim/pack/plugins/start/vim-mdtable
vim -u NONE -c 'helptags ~/.vim/pack/plugins/start/vim-mdtable/doc' -c q
```

Or with a plugin manager, for example [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'mmitsuzo/vim-mdtable'
```

## Usage

| Command | Behavior |
|---|---|
| `:MdTableAlign` | Align the table under the cursor |
| `:MdTableCompact` | Compact the table under the cursor |

No key mappings are defined by default. Map the `<Plug>` mappings to keys of
your choice, for example:

```vim
nmap <leader>t <Plug>(mdtable-align)
nmap <leader>T <Plug>(mdtable-compact)
```

To align tables automatically when leaving Insert mode in Markdown buffers:

```vim
let g:mdtable_auto_align = 1
```

See `:help mdtable` for the details.

## Example

Input:

```
| 名前 | 値 | 備考 |
|:--|:-:|--:|
| りんご | 1 |  |
| b | 100000 | a \| b |
| c |
```

After `:MdTableAlign`:

```
| 名前   |   値   |   備考 |
| :----- | :----: | -----: |
| りんご |   1    |        |
| b      | 100000 | a \| b |
| c      |        |        |
```

After `:MdTableCompact` on the input:

```
| 名前 | 値 | 備考 |
| :-- | :-: | --: |
| りんご | 1 |  |
| b | 100000 | a \| b |
| c |
```

## Running the tests

The tests use Vim's built-in `assert_*()` functions. Each command runs them on
Vim, and on Neovim if it is installed, and exits with a non-zero status if any
test fails.

```sh
sh test/run.sh                  # Unix
powershell -File test/run.ps1   # Windows
```

## Future tasks

- **Blockquotes and lists**: tables inside blockquotes (`>`) are not
  recognized yet, and auto-align does not recognize fenced code blocks inside
  blockquotes or list items. For example, a table inside a fence that is
  indented four spaces under a list item may be auto-aligned.
- Tables whose rows do not start with `|`.
- Real-time formatting on each `|` typed.
- Moving between cells, and cell text objects.
- Adding, deleting or swapping columns.
- Converting from CSV.

## Acknowledgements

This plugin was developed with the assistance of Claude Code.

