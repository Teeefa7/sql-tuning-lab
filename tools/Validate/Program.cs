using Microsoft.SqlServer.TransactSql.ScriptDom;
int bad = 0;
foreach (var f in args)
{
    var parser = new TSql160Parser(true);
    using var r = new StreamReader(f);
    parser.Parse(r, out var errors);
    foreach (var e in errors) { Console.WriteLine($"{Path.GetFileName(f)}:{e.Line}:{e.Column} {e.Message}"); bad++; }
}
// Also parse the strings run through EXEC(...) in the cases.
Console.WriteLine(bad == 0 ? "All scripts parse." : $"{bad} parse errors");
return bad == 0 ? 0 : 1;
