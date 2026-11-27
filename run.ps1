Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Work = $PSScriptRoot
. (Join-Path $Work 'config.ps1')
foreach ($dir in 'out','backups','logs') {
    New-Item -ItemType Directory -Force -Path (Join-Path $Work $dir) | Out-Null
}
$Log = Join-Path $Work 'logs\run.log'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
function Write-Log([string]$Level,[string]$Message) {
    "$(Get-Date -Format o) [$Level] $Message" | Add-Content -LiteralPath $Log -Encoding UTF8
}
function Invoke-Db([string]$Query) {
    & $Client -S $ServerInstance -E -d $Database -b -r 1 -Q $Query
    if ($LASTEXITCODE -ne 0) { throw "sqlcmd exit=$LASTEXITCODE" }
}
function Backup-Db([string]$File) {
    Invoke-Db "BACKUP DATABASE [$Database] TO DISK=N'$File' WITH INIT,CHECKSUM;" | Out-Null
}
function Invoke-Task {
    $File = Join-Path $Work "backups\$($Database)_log_$Stamp.trn"
    Invoke-Db @"
SELECT name,recovery_model_desc,log_reuse_wait_desc FROM sys.databases WHERE name=DB_NAME();
DBCC SQLPERF(LOGSPACE);
IF DATABASEPROPERTYEX(DB_NAME(),'Recovery')='SIMPLE'
    CHECKPOINT;
ELSE
    BACKUP LOG [$Database] TO DISK=N'$File' WITH INIT,CHECKSUM;
DBCC SQLPERF(LOGSPACE);
"@ | Set-Content -LiteralPath (Join-Path $Work 'out\transaction-log.txt') -Encoding UTF8
    Write-Log INFO 'log measurement and permitted reuse action completed'
}
try {
    Write-Log INFO "START db=$Database"
    $Timer = [System.Diagnostics.Stopwatch]::StartNew()
Invoke-Task
$Timer.Stop()
Write-Log INFO "elapsed_ms=$($Timer.ElapsedMilliseconds)"
    Write-Log INFO 'END result=OK'
    exit 0
} catch {
    Write-Log ERROR $_.Exception.Message
    exit 1
}