param([int]$TimeoutHours = 6)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $repo
$statePath = Join-Path $repo 'results/independent_n50_seed3501_job_status.json'
$matlab = 'D:\Program Files\MATLAB\R2023a\bin\matlab.exe'
$prefixes = @('mfac_common','mfapc_common','mpc_23')
$deadline = (Get-Date).AddHours($TimeoutHours)
$readmeHash = (Get-FileHash -LiteralPath README.md -Algorithm SHA256).Hash
function Save-State([string]$phase, [object]$details) {
    [ordered]@{Phase=$phase; Updated=(Get-Date).ToString('o'); Details=$details} |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $statePath -Encoding utf8
}
try {
    do {
        $complete = $true
        $progress = foreach ($prefix in $prefixes) {
            $file = "results/${prefix}_independent_n50_seed3501_results.csv"
            $rows = @()
            if (Test-Path -LiteralPath $file) { $rows = @(Import-Csv -LiteralPath $file) }
            $done = @($rows | Where-Object { $_.Status -in @('success','failed') }).Count
            if ($rows.Count -ne 50 -or $done -ne 50) { $complete = $false }
            [ordered]@{Controller=$prefix; Completed=$done; Successful=@($rows | Where-Object Status -eq success).Count; Failed=@($rows | Where-Object Status -eq failed).Count}
        }
        Save-State 'simulating' @($progress)
        if ($complete) { break }
        if ((Get-Date) -gt $deadline) { throw 'Validation timed out; checkpoints retained.' }
        Start-Sleep -Seconds 30
    } while ($true)
    Save-State 'analyzing' @($progress)
    & $matlab -batch "addpath('scripts'); analyze_independent_validation;" -logfile results/ablation_worker_independent_analysis.log
    if ($LASTEXITCODE -ne 0) { throw 'R2023a statistical analysis failed; see analysis log.' }
    $summary = @(Import-Csv results/three_controller_independent_n50_seed3501_summary.csv)
    $effects = @(Import-Csv results/independent_n50_seed3501_effects.csv)
    $acceptance = @(Import-Csv results/independent_n50_seed3501_acceptance.csv)
    if ($summary.Count -ne 3 -or $effects.Count -ne 14 -or $acceptance.Count -ne 3) { throw 'Unexpected statistical output sizes.' }
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $lines = @('# Independent IID validation results', '',
        'Frozen study: 50 new IID cases, seed 3501, MATLAB R2023a. See [prespecified protocol](INDEPENDENT_VALIDATION.md).', '',
        '| Controller | Successful | Both-step pass | Mean IAE | Mean maximum overshoot (%) |',
        '|---|---:|---:|---:|---:|')
    foreach ($row in $summary) {
        $iae = ([double]$row.MeanIAE).ToString('F4',$culture)
        $overshoot = ([double]$row.MeanMaximumOvershootPct).ToString('F3',$culture)
        $lines += "| $($row.Controller) | $($row.Successful)/50 | $($row.BothStepPassed)/50 | $iae | $overshoot |"
    }
    $primary = $effects | Where-Object { $_.Comparison -eq 'MPC_2_3 minus MFAPC' -and $_.Metric -eq 'IAE' }
    $lines += @('', 'Primary endpoint (MPC minus MFAPC IAE):', '',
        "Mean paired difference: $($primary.MeanDifference) pu s; bootstrap 95% interval [$($primary.Bootstrap95Lower), $($primary.Bootstrap95Upper)]; paired finite N=$($primary.PairedFiniteN). Negative differences favor MPC.", '',
        'Continuous paired estimates condition on successful finite outcomes in both arms; failure and pass rates include all 50 attempts. Secondary intervals are exploratory and unadjusted. These results apply to the assumed synthetic distributions, not field failure probabilities.', '',
        '![Performance distributions](../figures/three_controller_independent_n50_seed3501_boxplots.png)', '',
        '![Acceptance and paired IAE intervals](../figures/independent_n50_seed3501_intervals.png)', '',
        '[Paired effects](../results/independent_n50_seed3501_effects.csv) · [Acceptance intervals and unsettled counts](../results/independent_n50_seed3501_acceptance.csv) · [Full summary](../results/three_controller_independent_n50_seed3501_summary.csv)')
    $report = 'docs/INDEPENDENT_VALIDATION_RESULTS.md'
    if (Test-Path -LiteralPath $report) { throw 'Result report already exists; review before replacing.' }
    [IO.File]::WriteAllText((Join-Path $repo $report),($lines -join "`n")+"`n",[Text.UTF8Encoding]::new($false))
    $paths = @($report)
    if ((Get-FileHash -LiteralPath README.md -Algorithm SHA256).Hash -eq $readmeHash) {
        $text = [IO.File]::ReadAllText((Join-Path $repo 'README.md'))
        $text += "`nIndependent IID validation is complete: see the [50-case results and confidence intervals](docs/INDEPENDENT_VALIDATION_RESULTS.md).`n"
        [IO.File]::WriteAllText((Join-Path $repo 'README.md'),$text,[Text.UTF8Encoding]::new($false))
        $paths += 'README.md'
    }
    foreach ($prefix in $prefixes) {
        foreach ($suffix in @('results.csv','results.mat','summary.csv')) {
            $paths += "results/${prefix}_independent_n50_seed3501_$suffix"
        }
    }
    $paths += @('results/mpc_independent_design_n50_seed3501.csv',
        'results/three_controller_independent_n50_seed3501.mat',
        'results/three_controller_independent_n50_seed3501_paired.csv',
        'results/three_controller_independent_n50_seed3501_summary.csv',
        'results/three_controller_independent_n50_seed3501_metric_stats.csv',
        'results/independent_n50_seed3501_effects.csv',
        'results/independent_n50_seed3501_acceptance.csv',
        'results/independent_n50_seed3501_statistics.mat',
        'figures/three_controller_independent_n50_seed3501_boxplots.png',
        'figures/three_controller_independent_n50_seed3501_disturbance_response.png',
        'figures/independent_n50_seed3501_intervals.png',
        'figures/independent_n50_seed3501_intervals.pdf')
    foreach ($path in $paths) { if (-not (Test-Path -LiteralPath $path)) { throw "Missing result: $path" } }
    & git diff --cached --quiet
    if ($LASTEXITCODE -ne 0) { throw 'Unrelated staged changes found; automatic commit stopped.' }
    & git add -- @paths
    if ($LASTEXITCODE -ne 0) { throw 'Could not stage validation outputs.' }
    & git diff --cached --check
    if ($LASTEXITCODE -ne 0) { throw 'Staged validation whitespace check failed.' }
    & git commit -m 'Report frozen independent 50-case validation with confidence intervals'
    if ($LASTEXITCODE -ne 0) { throw 'Validation commit failed.' }
    Save-State 'uploading' @($progress)
    & git push origin main
    if ($LASTEXITCODE -ne 0) { throw 'GitHub upload failed; local commit retained.' }
    $commit = (& git rev-parse HEAD)
    Save-State 'complete' @{Commit=$commit; Report=$report; Progress=@($progress)}
} catch {
    Save-State 'error' $_.Exception.Message
    throw
}
