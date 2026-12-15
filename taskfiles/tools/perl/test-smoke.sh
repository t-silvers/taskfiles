#!/usr/bin/env bash
# Run offline Perl expression evaluation, syntax check, and core module smoke tests on PATH.
set -euo pipefail

out=$(perl -Mstrict -Mwarnings -e 'print 6 * 7')
test "$out" = 42

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/smoke.pl" <<'EOF'
use strict;
use warnings;
use File::Spec;

my $joined = File::Spec->catfile('alpha', 'beta');
$joined =~ s/beta/gamma/;
print "$joined\n";
EOF

perl -c -- "$tmp/smoke.pl" >/dev/null 2>&1
result=$(perl -- "$tmp/smoke.pl")
test "$result" = "alpha/gamma"
