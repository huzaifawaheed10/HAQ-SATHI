# Read-only preflight. Successful completion does not authorize cleanup.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$expected = @{
  PGHOST = 'aws-1-eu-west-1.pooler.supabase.com'; PGPORT = '5432'
  PGDATABASE = 'postgres'; PGUSER = 'postgres.sobgiohswfmnifhkynbu'; PGSSLMODE = 'verify-full'
}
foreach ($key in $expected.Keys) {
  if ([Environment]::GetEnvironmentVariable($key) -cne $expected[$key]) { throw "Unexpected $key." }
}
if ($env:PGHOSTADDR) { throw 'PGHOSTADDR must be unset.' }
if (-not (Test-Path -LiteralPath $env:PGSSLROOTCERT -PathType Leaf)) { throw 'CA file missing.' }
if (-not (Test-Path -LiteralPath $env:PGPASSFILE -PathType Leaf)) { throw 'Password file missing.' }
$psql = Join-Path $root 'supabase\.temp\native-tools\pgsql-client\bin\psql.exe'
$diagnostics = Join-Path $root 'supabase\diagnostics'
$baseline = Join-Path $diagnostics 'cleanup_schema_baseline_output.txt'
if (-not (Test-Path -LiteralPath $baseline -PathType Leaf)) { throw 'Reviewed catalog baseline missing.' }
$migrationHashes = @{
  '20261214132350_core_schema_security.sql' = 'C0CE8D7D9773EE626BF0668E8C4A087E49F55C500BA5D39C445364498FE0B138'
  '20261214154137_auth_directory_security.sql' = '04EAD07D57EDE32009314FF495E9F2398CDABF11332659D8554AA9D7FFF17207'
  '20261214154139_request_case_workflows.sql' = '4CCC487AD663B622C92D1796D1E7A76888E9EA1CD9B0CD01C2996C66F13E45CA'
  '20261214154141_admin_moderation_audit.sql' = '686ACDA8DF07C009EC7E188DAB34BE6283E4CB42B89EBFADF9AE074CFC15845C'
}
$migrationDir = Join-Path $root 'supabase\migrations'
if (@(Get-ChildItem -LiteralPath $migrationDir -Filter '*.sql' -File).Count -ne 4) { throw 'Migration file count differs.' }
foreach ($name in $migrationHashes.Keys) {
  if ((Get-FileHash -LiteralPath (Join-Path $migrationDir $name) -Algorithm SHA256).Hash -cne $migrationHashes[$name]) {
    throw "Migration hash differs: $name"
  }
}
& $psql -X -w -P pager=off -c '\conninfo' -o (Join-Path $diagnostics 'cleanup_preflight_connection_output.txt')
if ($LASTEXITCODE -ne 0) { throw "Connection check failed: psql exit $LASTEXITCODE." }
& $psql -X -w -P pager=off -v ON_ERROR_STOP=1 -f (Join-Path $PSScriptRoot 'concurrency_fixture_cleanup_preview.sql') -o (Join-Path $diagnostics 'cleanup_preflight_preview_output.txt')
if ($LASTEXITCODE -ne 0) { throw "Read-only preview failed: psql exit $LASTEXITCODE." }
$current = Join-Path $diagnostics 'cleanup_schema_pre_execution_output.txt'
& $psql -X -w -qAt -v ON_ERROR_STOP=1 -f (Join-Path $PSScriptRoot 'concurrency_cleanup_schema_fingerprint.sql') -o $current
if ($LASTEXITCODE -ne 0) { throw "Catalog check failed: psql exit $LASTEXITCODE." }
if ((Get-FileHash -LiteralPath $baseline -Algorithm SHA256).Hash -cne (Get-FileHash -LiteralPath $current -Algorithm SHA256).Hash) {
  throw 'Catalog fingerprint differs from the reviewed baseline; stop and investigate.'
}
Write-Output 'PASS: connection, read-only fixture guard, migration hashes and catalog baseline. Cleanup remains separately gated.'
