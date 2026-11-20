$ErrorActionPreference = 'Stop'

$repo = 'Crabby15/k-kof'
$issueFile = Join-Path $PSScriptRoot '..\docs\release-candidate\github-issues.json'
$issues = Get-Content -Raw -LiteralPath $issueFile | ConvertFrom-Json

gh auth status --hostname github.com
if ($LASTEXITCODE -ne 0) {
  throw 'GitHub CLI belum login. Jalankan gh auth login lalu ulangi script ini.'
}

foreach ($label in @('bug', 'enhancement', 'release-candidate')) {
  $labelColor = if ($label -eq 'bug') { 'd73a4a' } elseif ($label -eq 'enhancement') { 'a2eeef' } else { '1d76db' }
  gh label create $label --repo $repo --force --color $labelColor
  if ($LASTEXITCODE -ne 0) { throw "Gagal menyiapkan label $label" }
}

foreach ($issue in $issues) {
  $args = @('issue', 'create', '--repo', $repo, '--title', $issue.title, '--body', $issue.body)
  foreach ($label in $issue.labels) { $args += @('--label', $label) }
  & gh @args
  if ($LASTEXITCODE -ne 0) { throw "Gagal membuat issue: $($issue.title)" }
}
