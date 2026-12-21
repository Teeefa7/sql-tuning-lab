# Results

Measured 2026-12-21 09:28 on `16.0.4335.5 Developer Edition (64-bit)`. Median of 5 warm runs per query.

| Case | Before (ms) | After (ms) | Faster | Logical reads before | Logical reads after |
| --- | ---: | ---: | ---: | ---: | ---: |
| Date filter + missing index | 107.7 | 9.4 | 91% | 6,171 | 118 |
| Parameter type mismatch | 21.9 | 1.0 | 96% | 554 | 9 |
| Scalar function per row | 601.8 | 51.8 | 91% | 2,416 | 7,746 |
| Row-by-row cursor update | 14,206.4 | 330.3 | 98% | 284,226 | 355,609 |
| Catch-all search procedure | 26.8 | 2.6 | 90% | 5,244 | 3 |

Logical reads come from SET STATISTICS IO. Reads done inside scalar functions are not counted there, so case 3 is judged on time. In case 4 the set-based UPDATE reads about as many pages as the cursor; the gain comes from one statement instead of 28,353 separate SELECT and UPDATE round trips.

All fixed queries were checked to return the same rows (cases 1 and 3) or the same totals (case 4) as the originals.
