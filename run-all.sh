#!/usr/bin/env bash
# Same as run-all.ps1 for Linux and macOS.
set -euo pipefail
SERVER="${SERVER:-localhost,1433}"; USER_NAME="${SQL_USER:-sa}"; PASSWORD="${SA_PASSWORD:-TuningLab_Pass1}"; RUNS="${RUNS:-5}"
sqlcmd -S "$SERVER" -U "$USER_NAME" -P "$PASSWORD" -C -i sql/01-create-database.sql
sqlcmd -S "$SERVER" -U "$USER_NAME" -P "$PASSWORD" -C -d TuningLab -i sql/02-seed-data.sql
dotnet run --project bench -- "Server=$SERVER;Database=TuningLab;User Id=$USER_NAME;Password=$PASSWORD;TrustServerCertificate=True" "$RUNS"
python3 tools/make_chart.py
