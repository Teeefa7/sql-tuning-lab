# Builds the lab database, runs all five cases and draws the chart.
# Needs: SQL Server 2019+ reachable with the connection string below, the .NET 10 SDK, sqlcmd, Python with Pillow.
param(
  [string]$Server = "localhost,1433",
  [string]$User = "sa",
  [string]$Password = "TuningLab_Pass1",
  [int]$Runs = 5
)
$ErrorActionPreference = "Stop"
sqlcmd -S $Server -U $User -P $Password -C -i sql/01-create-database.sql
sqlcmd -S $Server -U $User -P $Password -C -d TuningLab -i sql/02-seed-data.sql
dotnet run --project bench -- "Server=$Server;Database=TuningLab;User Id=$User;Password=$Password;TrustServerCertificate=True" $Runs
python tools/make_chart.py
