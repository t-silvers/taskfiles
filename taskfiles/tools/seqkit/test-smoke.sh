#!/usr/bin/env bash
# Run offline FASTA manipulation smoke test with seqkit on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/reads.fa" <<'EOF'
>seq1 first record
AACCGGTTAA
>seq2 second record
GGGGCCCC
>seq3 third record
ATATATATATAT
EOF

stats_out=$(seqkit stats --tabular "$tmp/reads.fa")
case "$stats_out" in
  *$'\t'3$'\t'30$'\t'*) ;;
  *)
    echo "unexpected seqkit stats output: $stats_out" >&2
    exit 1
    ;;
esac

rc_out=$(seqkit seq --reverse --complement --line-width 0 "$tmp/reads.fa" | seqkit grep --pattern seq1)
case "$rc_out" in
  *TTAACCGGTT*) ;;
  *)
    echo "unexpected seqkit seq/grep output: $rc_out" >&2
    exit 1
    ;;
esac

tab_out=$(seqkit fx2tab --name --only-id --length --gc "$tmp/reads.fa")
case "$tab_out" in
  *seq2$'\t'8$'\t'100*) ;;
  *)
    echo "unexpected seqkit fx2tab output: $tab_out" >&2
    exit 1
    ;;
esac

sub_out=$(seqkit subseq --region 1:4 "$tmp/reads.fa" | seqkit grep --pattern seq1)
case "$sub_out" in
  *AACC*) ;;
  *)
    echo "unexpected seqkit subseq output: $sub_out" >&2
    exit 1
    ;;
esac

sample_count=$(seqkit sample --proportion 1 --rand-seed 11 "$tmp/reads.fa" | grep -c '^>')
test "$sample_count" -eq 3
