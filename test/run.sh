#!/bin/sh
# test/run.sh - Run all tests on Vim, and on Neovim if it is installed.
# Usage: sh test/run.sh
# Exits with a non-zero status if any test fails.

cd "$(dirname "$0")/.." || exit 1
status=0

if command -v vim >/dev/null 2>&1; then
  vim -N -u NONE -i NONE -es -S test/run.vim || status=1
else
  echo 'Vim not found: Vim is untested.'
  status=1
fi

if command -v nvim >/dev/null 2>&1; then
  nvim -u NONE -i NONE -es -S test/run.vim || status=1
else
  echo 'Neovim not found: Neovim is untested.'
fi

exit $status
