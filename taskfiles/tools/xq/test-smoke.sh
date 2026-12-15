#!/usr/bin/env bash
# Run offline sibprogrammer/xq XML formatting, XPath, HTML CSS selector, and attribute smoke tests.
set -euo pipefail

formatted=$(printf '<root><item>hello</item></root>\n' | xq --no-pager --no-color)
case "$formatted" in
  *"<item>hello</item>"*) ;;
  *)
    printf 'unexpected xq formatted XML output: %s\n' "$formatted" >&2
    exit 1
    ;;
esac

title=$(printf '<catalog><book id="1"><title>XML Guide</title></book></catalog>\n' | xq --no-pager -x '//book/title')
test "$title" = "XML Guide"

href=$(printf '<html><body><a class="doc" href="https://example.org">Docs</a></body></html>\n' | xq --no-pager --html -q 'a.doc' -a href)
test "$href" = "https://example.org"
