<#
.SYNOPSIS
  Copia o setup do Claude Code (.claude/ e o template de CLAUDE.md) para um projeto.

.EXAMPLE
  .\install.ps1 -Target C:\projetos\meu-app
  .\install.ps1 -Target C:\projetos\meu-app -Force
#>
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$source = $PSScriptRoot

if (-not (Test-Path $Target -PathType Container)) {
  throw "Pasta de destino nao encontrada: $Target"
}
$Target = (Resolve-Path $Target).Path

$copied = 0; $skipped = 0
$sourceClaude = Join-Path $source '.claude'

Get-ChildItem $sourceClaude -Recurse -File |
  Where-Object { $_.Name -notlike 'settings.local.json' } |
  ForEach-Object {
    $relative = $_.FullName.Substring($source.Length).TrimStart('\', '/')
    $dest = Join-Path $Target $relative
    if ((Test-Path $dest) -and -not $Force) {
      Write-Host "  ignorado (ja existe): $relative" -ForegroundColor Yellow
      $script:skipped++
      return
    }
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
    Copy-Item $_.FullName $dest -Force
    Write-Host "  copiado: $relative" -ForegroundColor Green
    $script:copied++
  }

$claudeMd = Join-Path $Target 'CLAUDE.md'
if (Test-Path $claudeMd) {
  Write-Host "  CLAUDE.md ja existe; nao foi alterado. Compare com templates/CLAUDE.md." -ForegroundColor Yellow
} else {
  Copy-Item (Join-Path $source 'templates\CLAUDE.md') $claudeMd
  Write-Host "  copiado: CLAUDE.md (template - preencha!)" -ForegroundColor Green
  $copied++
}

Write-Host ""
Write-Host "Concluido: $copied copiado(s), $skipped ignorado(s). Use -Force para sobrescrever."
