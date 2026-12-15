#!/usr/bin/env bash
# Run functional stanc Stan-to-C++ translation smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/bernoulli.stan" <<'EOF'
data {
  int<lower=0> N;
  array[N] int<lower=0, upper=1> y;
}
parameters {
  real<lower=0, upper=1> theta;
}
model {
  theta ~ beta(1, 1);
  y ~ bernoulli(theta);
}
EOF

stanc --o="$tmp/bernoulli.hpp" "$tmp/bernoulli.stan"
test -s "$tmp/bernoulli.hpp"
grep -q 'bernoulli_model' "$tmp/bernoulli.hpp"
