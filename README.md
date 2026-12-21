# SQL Server Tuning Lab

Five slow queries that show up again and again in real .NET + SQL Server apps, each with a measured fix.
The database has 200,000 customers, 1,000,000 orders and about 2.1 million order lines of generated data, so the problems are visible at realistic scale.

| # | Problem | Fix |
| --- | --- | --- |
| 1 | Monthly report filters with `YEAR(OrderDate) = 2026 AND MONTH(OrderDate) = 6`, no index | Date-range predicate + covering index on `(Status, OrderDate)` |
| 2 | App sends a string parameter as `NVARCHAR` against a `VARCHAR` column, so the index can't seek | Match the parameter type (`DbString { IsAnsi = true }` in Dapper, `IsUnicode(false)` in EF Core) |
| 3 | Scalar function called once per row on a "top customers" screen | Set-based `CROSS APPLY` |
| 4 | Nightly cursor updates order totals one row at a time | One set-based `UPDATE ... OUTER APPLY` |
| 5 | Catch-all search procedure `(@p IS NULL OR col = @p)` scans the table | `OPTION (RECOMPILE)` (or dynamic SQL with `sp_executesql`) |

## Results

Measured on SQL Server 2022 Developer edition (16.0.4335.5), median of 5 warm runs:

| Case | Before | After | Faster |
| --- | ---: | ---: | ---: |
| 1. Date filter + missing index | 107.7 ms | 9.4 ms | 91% |
| 2. Parameter type mismatch | 21.9 ms | 1.0 ms | 96% |
| 3. Scalar function per row | 601.8 ms | 51.8 ms | 91% |
| 4. Row-by-row cursor update (28,353 orders) | 14.2 s | 0.33 s | 98% |
| 5. Catch-all search procedure | 26.8 ms | 2.6 ms | 90% |

![Before and after chart](results/chart.png)

Full table with logical reads: [results/results.md](results/results.md). Each fixed query was checked to return the same rows or totals as the original. Actual execution plans for every before and after are saved in `results/plans/` (open them in SSMS or Azure Data Studio).

## Run it

1. Start SQL Server 2019 or later. With Docker: create a `.env` file containing `ACCEPT_EULA=Y` (this accepts the SQL Server EULA) and run `docker compose up -d`.
2. Install the [.NET 10 SDK](https://dotnet.microsoft.com/download), `sqlcmd` and Python with `pip install pillow`.
3. Run `./run-all.ps1` on Windows or `./run-all.sh` on Linux/macOS.

The bench runs each query once to warm up, then 5 times, and reports the median time and the logical reads from `SET STATISTICS IO`.

## How each case file works

Every file in `cases/` has sections the bench reads in order: `@@reset` (puts the database back to the slow state), `@@before` (the slow query), `@@fix-sql` (index or schema change, if any) and `@@after` (the fixed query). You can also paste any section into SSMS and run it by hand.

## Notes

- Reads inside scalar functions are not reported by `SET STATISTICS IO`, which is why case 3 is judged on time. This is a common trap when tuning.
- `tools/Validate` checks that every script parses, using Microsoft's T-SQL parser (ScriptDom).

See also: [OpsDesk](https://github.com/Teeefa7/opsdesk), an ASP.NET Core + Angular admin and reporting portal.
