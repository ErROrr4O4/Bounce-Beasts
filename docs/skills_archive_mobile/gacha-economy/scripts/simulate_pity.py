#!/usr/bin/env python3
"""Monte Carlo check of a soft/hard pity gacha.

Usage: simulate_pity.py --base 0.02 --soft 50 --hard 70 --step 0.06 [--featured 0.5]
Reports the effective top-rarity rate (the number to disclose with pity included), pulls per
top-rarity hit (mean, median, p90) and pulls per featured hit with a 50/50 guarantee.
"""
import argparse
import random
import statistics


def rate_at(pull, base, soft, hard, step):
    if pull >= hard:
        return 1.0
    if pull >= soft:
        return min(1.0, base + step * (pull - soft + 1))
    return base


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--base", type=float, required=True)
    p.add_argument("--soft", type=int, required=True)
    p.add_argument("--hard", type=int, required=True)
    p.add_argument("--step", type=float, required=True)
    p.add_argument("--featured", type=float, default=0.5)
    p.add_argument("--hits", type=int, default=200_000)
    p.add_argument("--seed", type=int, default=1)
    a = p.parse_args()
    rng = random.Random(a.seed)

    gaps, featured_gaps = [], []
    guaranteed, since_featured = False, 0
    for _ in range(a.hits):
        pull = 0
        while True:
            pull += 1
            if rng.random() < rate_at(pull, a.base, a.soft, a.hard, a.step):
                break
        gaps.append(pull)
        since_featured += pull
        if guaranteed or rng.random() < a.featured:
            featured_gaps.append(since_featured)
            since_featured, guaranteed = 0, False
        else:
            guaranteed = True

    gaps.sort()
    featured_gaps.sort()
    q = lambda xs, f: xs[int(f * (len(xs) - 1))]
    print(f"effective top-rarity rate: {len(gaps) / sum(gaps):.4%} (base {a.base:.2%})")
    print(f"pulls per top-rarity: mean {statistics.mean(gaps):.1f}, "
          f"median {q(gaps, .5)}, p90 {q(gaps, .9)}, max {gaps[-1]}")
    print(f"pulls per featured: mean {statistics.mean(featured_gaps):.1f}, "
          f"p90 {q(featured_gaps, .9)}, worst case {2 * a.hard}")


if __name__ == "__main__":
    main()
