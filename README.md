# vim-mdtable

A Vim plugin that aligns and compacts Markdown tables, and creates them from
CSV and TSV data.

- **Align**: line up the `|` characters so that tables are easy to read.
- **Compact**: remove extra spaces so that Git diffs stay small.
- **Convert**: turn CSV or TSV data into an aligned table.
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
| `:[range]MdTableFromCSV [sep]` | Convert CSV lines to a table (`sep` defaults to `,`) |
| `:[range]MdTableFromTSV` | Convert tab-separated lines to a table |

Without a range, the conversion commands work on the block of non-blank lines
around the cursor.

No key mappings are defined by default. Map the `<Plug>` mappings to keys of
your choice, for example:

```vim
nmap <leader>t <Plug>(mdtable-align)
nmap <leader>T <Plug>(mdtable-compact)
nmap <leader>c <Plug>(mdtable-from-csv)
xmap <leader>c <Plug>(mdtable-from-csv)
```

`<Plug>(mdtable-from-tsv)` works the same way for TSV.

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

CSV input:

```
Name,Price,Note
apple,100,"red, sweet"
"say ""hi""",5,a|b
banana,,
```

After `:MdTableFromCSV`:

```
| Name     | Price | Note       |
| -------- | ----- | ---------- |
| apple    | 100   | red, sweet |
| say "hi" | 5     | a\|b       |
| banana   |       |            |
```

## Limitations

- Tables inside blockquotes (`>`) and tables whose rows do not start with `|`
  are not recognized.
- Auto-align does not recognize fenced code blocks inside blockquotes or list
  items.
- Converting from CSV/TSV:
  - Quoted CSV fields that span lines are not supported (an error is shown
    and the buffer is left unchanged).
  - The first row is always the header.
  - Quotes in TSV have no special meaning.
  - Spaces and tabs at both ends of a field are stripped.

See `:help mdtable-limitations` for the full list.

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
- **CSV/TSV conversion**: quoted CSV fields that span lines (for example,
  turning the line breaks into `<br>`), and data without a header row.

## Acknowledgements

This plugin was developed with the assistance of Claude Code.

## License

MIT License. See [LICENSE](LICENSE).

