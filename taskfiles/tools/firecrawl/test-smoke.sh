#!/usr/bin/env bash
# Run offline text-PDF classification and Markdown extraction smoke test for pdf-inspector CLIs.
set -euo pipefail

command -v detect-pdf >/dev/null
command -v pdf2md >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

pdf="$tmp/sample.pdf"
printf '%%PDF-1.4\n' >"$pdf"
off1=$(wc -c <"$pdf" | tr -d ' ')
printf '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n' >>"$pdf"
off2=$(wc -c <"$pdf" | tr -d ' ')
printf '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n' >>"$pdf"
off3=$(wc -c <"$pdf" | tr -d ' ')
printf '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>\nendobj\n' >>"$pdf"
stream='BT /F1 12 Tf 72 720 Td (Hello PDF Inspector) Tj ET'
off4=$(wc -c <"$pdf" | tr -d ' ')
printf '4 0 obj\n<< /Length %d >>\nstream\n%s\nendstream\nendobj\n' "${#stream}" "$stream" >>"$pdf"
off5=$(wc -c <"$pdf" | tr -d ' ')
printf '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n' >>"$pdf"
xref_off=$(wc -c <"$pdf" | tr -d ' ')
printf 'xref\n0 6\n0000000000 65535 f \n%010d 00000 n \n%010d 00000 n \n%010d 00000 n \n%010d 00000 n \n%010d 00000 n \ntrailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' \
  "$off1" "$off2" "$off3" "$off4" "$off5" "$xref_off" >>"$pdf"

detect_out=$(detect-pdf --json -- "$pdf")
case "$detect_out" in
  *TextBased*) ;;
  *)
    echo "Expected TextBased classification from detect-pdf, got: $detect_out" >&2
    exit 1
    ;;
esac

md_out=$(pdf2md --raw -- "$pdf")
case "$md_out" in
  *"Hello PDF Inspector"*) ;;
  *)
    echo "Expected extracted text from pdf2md, got: $md_out" >&2
    exit 1
    ;;
esac
