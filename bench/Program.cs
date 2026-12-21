// TuningLab.Bench: runs each case's "before" and "after" SQL, measures elapsed time and logical reads,
// saves the actual execution plans, and writes results/results.md and results/results.csv.
//
// Usage: dotnet run -- "Server=localhost,1433;Database=TuningLab;User Id=sa;Password=...;TrustServerCertificate=True" [runs=5]
using System.Diagnostics;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;

var connStr = args.Length > 0 ? args[0] : Environment.GetEnvironmentVariable("TUNINGLAB_CONN")
    ?? throw new ArgumentException("Pass a connection string or set TUNINGLAB_CONN.");
var runs = args.Length > 1 ? int.Parse(args[1]) : 5;
var root = FindRoot();
var outDir = Path.Combine(root, "results");
Directory.CreateDirectory(Path.Combine(outDir, "plans"));

var results = new List<Result>();
foreach (var file in Directory.GetFiles(Path.Combine(root, "cases"), "case*.sql").Order())
{
    var c = Case.Parse(file);
    Console.WriteLine($"\n== {c.Id}: {c.Title}");
    await using var conn = new SqlConnection(connStr);
    await conn.OpenAsync();
    long reads = 0;
    conn.InfoMessage += (_, e) =>
    {
        foreach (Match m in Regex.Matches(e.Message, @"logical reads (\d+)")) reads += long.Parse(m.Groups[1].Value);
    };
    conn.FireInfoMessageEventOnUserErrors = true;

    await Exec(conn, c.Reset);
    var before = await Measure(conn, c.Before, () => reads, v => reads = v, runs);
    await SavePlan(conn, c.Before, Path.Combine(outDir, "plans", $"{c.Id}-before.sqlplan"));
    await Exec(conn, c.FixSql);
    var after = await Measure(conn, c.After, () => reads, v => reads = v, runs);
    await SavePlan(conn, c.After, Path.Combine(outDir, "plans", $"{c.Id}-after.sqlplan"));

    var r = new Result(c, before.Ms, after.Ms, before.Reads, after.Reads);
    results.Add(r);
    Console.WriteLine($"   before {r.BeforeMs:N1} ms, {r.BeforeReads:N0} reads | after {r.AfterMs:N1} ms, {r.AfterReads:N0} reads | {r.TimeGainPct:N0}% faster");
}

await File.WriteAllTextAsync(Path.Combine(outDir, "results.csv"),
    "case,title,before_ms,after_ms,before_reads,after_reads,time_gain_pct\n" +
    string.Join("\n", results.Select(r => string.Join(",", r.Case.Id, $"\"{r.Case.Title}\"",
        F(r.BeforeMs), F(r.AfterMs), r.BeforeReads, r.AfterReads, F(r.TimeGainPct)))) + "\n");

var md = new StringBuilder();
md.AppendLine($"# Results\n\nMeasured {DateTime.Now:yyyy-MM-dd HH:mm} on `{await ServerVersion(connStr)}`. Median of {runs} warm runs per query.\n");
md.AppendLine("| Case | Before (ms) | After (ms) | Faster | Logical reads before | Logical reads after |");
md.AppendLine("| --- | ---: | ---: | ---: | ---: | ---: |");
foreach (var r in results)
    md.AppendLine($"| {r.Case.Title} | {r.BeforeMs:N1} | {r.AfterMs:N1} | {r.TimeGainPct:N0}% | {r.BeforeReads:N0} | {r.AfterReads:N0} |");
md.AppendLine("\nLogical reads come from SET STATISTICS IO. Reads done inside scalar functions are not counted there, so case 3 is judged on time.");
await File.WriteAllTextAsync(Path.Combine(outDir, "results.md"), md.ToString());
Console.WriteLine($"\nWrote {Path.Combine(outDir, "results.md")}");

static string F(double v) => v.ToString("0.0", CultureInfo.InvariantCulture);

static async Task Exec(SqlConnection conn, string sql)
{
    foreach (var batch in Case.SplitGo(sql))
    {
        await using var cmd = new SqlCommand(batch, conn) { CommandTimeout = 600 };
        await using var rd = await cmd.ExecuteReaderAsync();
        do { while (await rd.ReadAsync()) { } } while (await rd.NextResultAsync());
    }
}

static async Task<(double Ms, long Reads)> Measure(SqlConnection conn, string sql, Func<long> getReads, Action<long> setReads, int runs)
{
    await Exec(conn, "SET STATISTICS IO OFF;");
    await Exec(conn, sql); // warm-up: plan compile and data in cache
    await Exec(conn, "SET STATISTICS IO ON;");
    var times = new List<double>();
    long reads = 0;
    for (int i = 0; i < runs; i++)
    {
        setReads(0);
        var sw = Stopwatch.StartNew();
        await Exec(conn, sql);
        sw.Stop();
        times.Add(sw.Elapsed.TotalMilliseconds);
        reads = getReads();
    }
    await Exec(conn, "SET STATISTICS IO OFF;");
    times.Sort();
    return (times[times.Count / 2], reads);
}

static async Task SavePlan(SqlConnection conn, string sql, string path)
{
    await Exec(conn, "SET STATISTICS XML ON;");
    string? plan = null;
    foreach (var batch in Case.SplitGo(sql))
    {
        await using var cmd = new SqlCommand(batch, conn) { CommandTimeout = 600 };
        await using var rd = await cmd.ExecuteReaderAsync();
        do
        {
            while (await rd.ReadAsync())
                if (rd.FieldCount == 1 && rd.GetName(0).StartsWith("Microsoft SQL Server") && rd.GetValue(0) is string s) plan = s;
        } while (await rd.NextResultAsync());
    }
    await Exec(conn, "SET STATISTICS XML OFF;");
    if (plan is not null) await File.WriteAllTextAsync(path, plan);
}

static async Task<string> ServerVersion(string cs)
{
    await using var c = new SqlConnection(cs);
    await c.OpenAsync();
    await using var cmd = new SqlCommand("SELECT CAST(SERVERPROPERTY('ProductVersion') AS varchar(20)) + ' ' + CAST(SERVERPROPERTY('Edition') AS varchar(60))", c);
    return (string)(await cmd.ExecuteScalarAsync())!;
}

static string FindRoot()
{
    var d = new DirectoryInfo(AppContext.BaseDirectory);
    while (d is not null && !Directory.Exists(Path.Combine(d.FullName, "cases"))) d = d.Parent;
    return d?.FullName ?? throw new DirectoryNotFoundException("Run from inside the sql-tuning-lab folder.");
}

record Result(Case Case, double BeforeMs, double AfterMs, long BeforeReads, long AfterReads)
{
    public double TimeGainPct => BeforeMs <= 0 ? 0 : (1 - AfterMs / BeforeMs) * 100;
}

record Case(string Id, string Title, string Problem, string Fix, string Reset, string Before, string FixSql, string After)
{
    public static Case Parse(string path)
    {
        var text = File.ReadAllText(path);
        string Meta(string k) => Regex.Match(text, $@"^-- @@{k} (.+)$", RegexOptions.Multiline).Groups[1].Value.Trim();
        string Section(string k)
        {
            var m = Regex.Match(text, $@"^-- @@{k}\s*$\n(.*?)(?=^-- @@|\z)", RegexOptions.Multiline | RegexOptions.Singleline);
            return m.Success ? m.Groups[1].Value.Trim() : "";
        }
        return new Case(Path.GetFileNameWithoutExtension(path).Split('-')[0], Meta("title"), Meta("problem"), Meta("fix"),
            Section("reset"), Section("before"), Section("fix-sql"), Section("after"));
    }

    public static IEnumerable<string> SplitGo(string sql) =>
        Regex.Split(sql, @"^\s*GO\s*$", RegexOptions.Multiline | RegexOptions.IgnoreCase).Where(b => !string.IsNullOrWhiteSpace(b));
}
