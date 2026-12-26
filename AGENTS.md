# vim-mdtable

A Vim plugin that aligns and compacts Markdown tables, and creates them from CSV and TSV data. This file is the maintenance guide.

- The behavior is specified in `doc/mdtable.txt`. Keep it in sync with the code.
- The tests in `test/` pin that behavior down, including the input and output examples.

## Constraints

- Write legacy Vim script that runs on Vim 8.2 or later and on Neovim. Do not use Vim9 script or Lua.
- Do not depend on external commands (such as `column`) or on other plugins.
- Do not define any default key mappings. Only provide `<Plug>` mappings.

## Language

- Everything in the repository is written in English, also when the
  conversation is in another language: code, identifiers, comments, messages
  shown to the user, documentation and file names. The same applies to commit
  messages, branch names, and pull request titles and descriptions.
- Exception: test data may contain Japanese or other non-ASCII text where a
  test needs it, e.g. for column alignment.
- Reply to the user in the language they use.

## Layout

```
plugin/mdtable.vim      Commands, <Plug> mappings and autocmds only
autoload/mdtable.vim    Implementation
doc/mdtable.txt         Help file for :help (the specification)
test/run.vim            Test runner; test/run.ps1 and test/run.sh wrap it
test/test_*.vim         Tests
README.md
```

## Tests

Run all tests on Vim, and on Neovim if it is installed:

```
powershell -NoProfile -ExecutionPolicy Bypass -File test/run.ps1   # Windows
sh test/run.sh                                                    # Unix
```

- The command exits with a non-zero status if any test fails. If Neovim is not installed, report that Neovim is untested.
- Use Vim's built-in `assert_*()` functions. Do not use an external test framework.
- Do not use `assert_fails()`: the error it records makes `vim -es` exit non-zero even when every test passes. Catch the exception with `try` instead.
- The runner calls every `Test_*()` function in `test/test_*.vim`, with `SetUp()` and `TearDown()` around each one if the file defines them.
- Write a test for every behavior change. Keep the property tests passing: aligning and compacting are idempotent, and compacting then aligning equals aligning directly. The output of a CSV/TSV conversion must also satisfy them.

## Design decisions

These are not obvious from the code or the help file.

- Keep the parser (`mdtable#parse_row()`, `mdtable#parse()`) in its own functions so that the out-of-scope features can reuse it.
- `mdtable#align_lines()`, `mdtable#compact_lines()`, `mdtable#csv_to_lines()` and `mdtable#tsv_to_lines()` work on lists of lines and never touch the buffer. All buffer writes go through `s:replace()`.
- A `|` right after `\` never separates cells, even in `\\|`. This follows the rule literally and may differ from strict GFM.
- A delimiter row needs at least one cell: a second line of just `|` is not a delimiter row.
- Errors and warnings use `echohl` with `echomsg`, not `:echoerr`, so that each is a single line.
- The `<Plug>` mappings use `<Cmd>` on Vim 8.2.1978 or later and on Neovim, and `:<C-u>` before that. The fallback is untested. The Visual mode ones send `<Esc>` before `<Cmd>` so that the `'<` and `'>` marks are set.
- `s:replace()` can change the number of lines (conversion skips blank lines). Without its cursor argument it still needs the same number of lines, to keep the cursor in its cell.
- CSV/TSV conversion builds compact rows and passes them through `mdtable#align_lines()`, so its output always satisfies the align properties.
- The CSV parser reports errors by throwing `'mdtable: ...'`, which the command catches and shows with `echohl`.
- Auto-align:
  - The autocmds check `g:mdtable_auto_align` and `&filetype ==# 'markdown'` on each event, so the option can change at any time and the autoload file is not loaded while auto-align is off. A combined filetype such as `markdown.pandoc` does not count.
  - In a `nomodifiable` buffer it does nothing silently. The one-line error is only for the commands.
  - The alignment joins the Insert mode change's undo block (`undojoin`) only if `b:changedtick` changed during Insert mode. Otherwise it is its own undo step.
  - Fenced code blocks are found by scanning from line 1 with CommonMark rules. Fences inside list items or blockquotes are not recognized.

## Working rules

- If something is not covered by `doc/mdtable.txt`, or the documentation contradicts itself or the code, ask instead of guessing.
- Commit only when the user asks.
- Never commit directly to `main`. Make every change on a new branch and open a pull request. Merge it only when the owner asks for it.
- End every commit message you write with a `Co-Authored-By:` trailer for Claude.

## Out of scope for now

Do not implement these until asked. Keep the "Future tasks" section of `README.md` in sync with this list.

- Real-time formatting on each `|` typed
- Moving between cells, and cell text objects
- Adding, deleting or swapping columns
- CSV/TSV conversion: quoted CSV fields that span lines, and data without a header row
- Tables inside blockquotes (`>`), and tables whose rows do not start with `|`
- Fenced code blocks inside blockquotes or list items, for auto-align
