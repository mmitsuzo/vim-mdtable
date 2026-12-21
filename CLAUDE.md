# vim-mdtable

A Vim plugin that aligns and compacts Markdown tables. This file is both the specification and the work plan.

## Goals

- Align: line up the `|` characters so that tables are easy to read.
- Compact: remove extra spaces so that Git diffs stay small.
- Auto-align: align the table when leaving Insert mode (opt-in).

## Constraints

- Write legacy Vim script that runs on Vim 8.2 or later and on Neovim. Do not use Vim9 script or Lua.
- Do not depend on external commands (such as `column`) or on other plugins.
- Write code comments, messages, `doc/`, `README.md` and commit messages in English.

## Layout

```
plugin/mdtable.vim      Commands, <Plug> mappings and autocmds only
autoload/mdtable.vim    Implementation
doc/mdtable.txt         Help file for :help
test/                   Tests and the test runner
README.md
```

## Public interface

| Kind | Name | Behavior |
|---|---|---|
| Command | `:MdTableAlign` | Align the table under the cursor |
| Command | `:MdTableCompact` | Compact the table under the cursor |
| Mapping | `<Plug>(mdtable-align)` | Align (Normal mode) |
| Mapping | `<Plug>(mdtable-compact)` | Compact (Normal mode) |
| Variable | `g:mdtable_auto_align` | Set to `1` to enable auto-align. Default: `0` |

Do not define any default key mappings. Show this example in the README:

```vim
nmap <leader>t <Plug>(mdtable-align)
nmap <leader>T <Plug>(mdtable-compact)
```

## Specification

### Table range

- A table is the block of contiguous lines around the cursor that match `^\s*|`.
- If the cursor is not on a table, show a warning and leave the buffer unchanged.
- Give every line the indentation of the first line.

### Parsing

- Only a `|` that is not immediately preceded by `\` is a delimiter. Keep `\|` as cell content.
- An unescaped `|` inside a code span is also a delimiter (same as GFM).
- Strip only ASCII spaces and tabs from both ends of a cell. Do not change consecutive spaces inside a cell, or full-width spaces.
- The second line is the delimiter row if all of its cells match `^:\?-\+:\?$`. Treat `---` on the third line or later as ordinary cell content.
- Add the trailing `|` if it is missing.

### Rows with a different number of cells

- When aligning, add empty cells to body rows that are shorter than the header.
- Never delete cells from rows that are longer than the header, and do not add columns to other rows to match them.
- Never change the number of cells in the header row or the delimiter row.
- When compacting, never add or remove cells.

### Align output

- Measure column width with `strdisplaywidth()`, with a minimum width of 3. Columns must line up even when cells contain full-width characters.
- Do not count the delimiter row's own dashes when calculating column width.
- Extend the dashes in the delimiter row to the full column width, and keep the position of each `:`.
- Apply left, center and right alignment to the header and body cells. Use left alignment when none is specified.
- When centering leaves an odd number of spaces, put the extra space on the right.
- If there is no delimiter row, align the table with every column left-aligned.

### Compact output

- Put exactly one space on each side of every delimiter `|`. An empty cell becomes two spaces (`|  |`).
- Shorten each delimiter row cell to `---`, `:--`, `:-:` or `--:`.

### Buffer handling

- If the result is identical to the original, do not write to the buffer (do not set `modified`).
- A single `u` must undo a change made by a command.
- Keep the cursor on the same character of the same cell.
- In a `nomodifiable` buffer, show a one-line error message and do nothing else.
- Do not change the user's registers, search pattern or options.

### Auto-align

- Run on `InsertLeave` in buffers whose `filetype` is `markdown`.
- Only process tables whose second line is a valid delimiter row. Do not run inside fenced code blocks.
- When the cursor is not on such a table, do nothing and show no warning.

## Input and output examples

The Japanese cells are intentional: they test full-width character handling.

Input:

```
| 名前 | 値 | 備考 |
|:--|:-:|--:|
| りんご | 1 |  |
| b | 100000 | a \| b |
| c |
```

After aligning:

```
| 名前   |   値   |   備考 |
| :----- | :----: | -----: |
| りんご |   1    |        |
| b      | 100000 | a \| b |
| c      |        |        |
```

After compacting the input directly:

```
| 名前 | 値 | 備考 |
| :-- | :-: | --: |
| りんご | 1 |  |
| b | 100000 | a \| b |
| c |
```

## Tests

- Use Vim's built-in `assert_*()` functions. Do not use an external test framework.
- Provide a script that runs all tests with one command and exits with a non-zero status on failure.
- Cover the examples above, and write at least one test for each item in the specification.
- Also verify these properties:
  - Aligning twice gives the same result as aligning once, and compacting twice gives the same result as compacting once.
  - Compacting and then aligning gives the same result as aligning directly.
- If Neovim is installed, run the tests on Neovim as well. If it is not, report that Neovim is untested.

## Work plan

Implement in this order. At the end of each step, make sure all tests pass, report the results, and get the user's confirmation before starting the next step.

1. Core parsing, aligning and compacting, with tests
2. Commands, `<Plug>` mappings and cursor preservation
3. Auto-align
4. `doc/mdtable.txt` and `README.md`

- If something is not covered by the specification, or the specification contradicts itself, ask instead of guessing.
- Commit only when the user asks.
- End every commit message you write with a `Co-Authored-By:` trailer for Claude.

## Out of scope for now

Do not implement these until asked. Do keep the parser in its own function so that it can be reused for them later.

- Real-time formatting on each `|` typed
- Moving between cells, and cell text objects
- Adding, deleting or swapping columns
- Converting from CSV
- Tables inside blockquotes (`>`), and tables whose rows do not start with `|`
