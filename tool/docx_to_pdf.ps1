# Saves Word files in docs/review/print as PDF. Needs Microsoft Word.
# usage: powershell -File tool/docx_to_pdf.ps1 [-Only '5-*']
param([string]$Only = '*')
$folder = Join-Path (Split-Path $PSScriptRoot) 'docs\review\print'
$word = New-Object -ComObject Word.Application
$word.Visible = $false
try {
  foreach ($file in Get-ChildItem -LiteralPath $folder -Filter "$Only.docx") {
    $document = $word.Documents.Open($file.FullName, $false, $true)
    $pdf = [IO.Path]::ChangeExtension($file.FullName, '.pdf')
    $document.SaveAs([ref]$pdf, [ref]17)
    '{0}: {1} pages' -f $file.BaseName, $document.ComputeStatistics(2)
    $document.Close([ref]$false)
  }
} finally {
  $word.Quit()
}
