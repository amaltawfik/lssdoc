# word_pdf.ps1 - convert .docx files to PDF through Microsoft Word.
#
# Usage (Windows PowerShell 5.1, from the repo root):
#   powershell -NoProfile -ExecutionPolicy Bypass -File `
#     dev/native-writers/word_pdf.ps1 `
#     -Docx "dev/a.docx|dev/b.docx" -Pdf "out/a.pdf|out/b.pdf" [-TimeoutSec 120]
#
# -Docx and -Pdf are lists separated by "|", of the same length: file i of
# -Docx is written to file i of -Pdf. One line per file is printed:
#   OK<TAB>pages<TAB>seconds<TAB>pdf        or   FAIL<TAB>message<TAB>docx
# The exit status is 0 when every file was converted, 1 otherwise.
# Called by compare_docx.R; it can also be used on its own.
#
# How it stays safe:
# - The script runs itself again as a child process (-Worker) and waits for
#   it at most TimeoutSec seconds per file (plus 30 s to start Word).
# - The worker starts its own hidden Word instance, records its process id
#   at once in a file, and closes or stops only that instance. Word
#   instances already running (the user's, or anybody else's) are never
#   touched, and no document is closed that this script did not open.
# - The process id is recorded only when exactly one automation Word
#   appeared at that moment. Otherwise no process is stopped by its id.
# - On timeout, the parent stops the recorded Word process and the worker,
#   and nothing else.
# - Files are opened read-only, repair refused, macros disabled, and Word
#   options are not changed (only properties of this instance: Visible,
#   DisplayAlerts, AutomationSecurity).
#
# Cause of the hang seen before (2026-12-23): a path built with Join-Path
# is a PSObject-wrapped string. Passed as such to
# Document.ExportAsFixedFormat, Word never returns (it uses the processor,
# shows no dialog). Every argument given to Word below is a plain [string]
# or [int], passed by late binding (InvokeMember).

param(
  [string]$Docx = "",
  [string]$Pdf = "",
  [int]$TimeoutSec = 120,
  [switch]$Worker,
  [string]$PidFile = ""
)

$invoke = [Reflection.BindingFlags]::InvokeMethod

function Invoke-Com($target, [string]$name, [object[]]$arguments) {
  [System.__ComObject].InvokeMember($name, $invoke, $null, $target,
    $arguments)
}

function Split-List([string]$s) {
  @($s.Split("|") | Where-Object { $_ -ne "" } |
      ForEach-Object { [string]$_ })
}

# Word processes launched for automation carry "Embedding" on their
# command line; a Word opened by a person does not.
function Get-AutomationWord {
  @(Get-CimInstance Win32_Process -Filter "Name = 'WINWORD.EXE'" |
      Where-Object { $_.CommandLine -like "*Embedding*" } |
      ForEach-Object { [int]$_.ProcessId })
}

if ($Worker) {
  # ---- worker: one hidden Word instance for all files ----
  $docs = @(Split-List $Docx)
  $pdfs = @(Split-List $Pdf)
  $before = @(Get-Process WINWORD -ErrorAction SilentlyContinue |
      ForEach-Object Id)
  $word = New-Object -ComObject Word.Application
  # The Word started just now is known only when exactly one automation
  # Word appeared. With none or several, no process is ever stopped by its
  # id: this instance is asked to quit, and that is all.
  $mine = @(Get-AutomationWord | Where-Object { $before -notcontains $_ })
  if ($mine.Count -ne 1) { $mine = @() }
  Set-Content -Path $PidFile -Value ($mine -join ",")
  $m = [Type]::Missing
  $failed = $false
  try {
    $word.Visible = $false
    $word.DisplayAlerts = 0
    $word.AutomationSecurity = 3
    for ($i = 0; $i -lt $docs.Count; $i++) {
      $in = [string]$docs[$i]
      $out = [string]$pdfs[$i]
      $t0 = Get-Date
      $doc = $null
      try {
        # FileName, ConfirmConversions, ReadOnly, AddToRecentFiles,
        # PasswordDocument, PasswordTemplate, Revert, WritePasswordDocument,
        # WritePasswordTemplate, Format, Encoding, Visible, OpenAndRepair
        $doc = Invoke-Com $word.Documents "Open" @($in, $false, $true,
          $false, $m, $m, $false, $m, $m, $m, $m, $false, $false)
        $pages = [int]$doc.ComputeStatistics(2)
        if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out }
        # OutputFileName, ExportFormat (17 = PDF), OpenAfterExport,
        # OptimizeFor (0 = print), Range (0 = whole document), From, To,
        # Item (0 = content), IncludeDocProps, KeepIRM, CreateBookmarks
        # (0 = none), DocStructureTags, BitmapMissingFonts, UseISO19005_1
        [void](Invoke-Com $doc "ExportAsFixedFormat" @($out, [int]17,
            $false, [int]0, [int]0, [int]1, [int]1, [int]0, $true, $true,
            [int]0, $true, $true, $false))
        if (-not (Test-Path -LiteralPath $out)) {
          throw "Word returned but wrote no PDF"
        }
        $sec = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
        Write-Output "OK`t$pages`t$sec`t$out"
      } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        $failed = $true
        Write-Output ("FAIL`t" + ($e.Message -replace "\s+", " ").Trim() +
          "`t$in")
      } finally {
        if ($null -ne $doc) {
          try { [void](Invoke-Com $doc "Close" @([int]0)) } catch { }
          [void][Runtime.InteropServices.Marshal]::ReleaseComObject($doc)
        }
      }
    }
  } finally {
    try { [void](Invoke-Com $word "Quit" @([int]0)) } catch { }
    [void][Runtime.InteropServices.Marshal]::ReleaseComObject($word)
    [GC]::Collect()
    for ($k = 0; $k -lt 20; $k++) {
      $alive = @($mine | Where-Object {
          Get-Process -Id $_ -ErrorAction SilentlyContinue })
      if ($alive.Count -eq 0) { break }
      Start-Sleep -Milliseconds 250
    }
    foreach ($id in $mine) {
      if (Get-Process -Id $id -ErrorAction SilentlyContinue) {
        Stop-Process -Id $id -Force -ErrorAction SilentlyContinue
      }
    }
  }
  if ($failed) { exit 1 } else { exit 0 }
}

# ---- parent: check the arguments, run the worker under a time limit ----
foreach ($d in (Split-List $Docx)) {
  if (-not (Test-Path -LiteralPath $d)) {
    Write-Output "FAIL`tfile not found`t$d"
    exit 1
  }
}
$docs = @(Split-List $Docx | ForEach-Object {
    [string](Resolve-Path -LiteralPath $_).ProviderPath
  })
$paths = $ExecutionContext.SessionState.Path
$pdfs = @(Split-List $Pdf | ForEach-Object {
    [string]$paths.GetUnresolvedProviderPathFromPSPath($_)
  })
if ($docs.Count -eq 0 -or $docs.Count -ne $pdfs.Count) {
  Write-Output "FAIL`t-Docx and -Pdf must list the same number of files`t"
  exit 1
}
foreach ($p in $pdfs) {
  $dir = Split-Path -Parent $p
  if (-not (Test-Path -LiteralPath $dir)) {
    [void](New-Item -ItemType Directory -Path $dir)
  }
}

$tmp = [IO.Path]::GetTempPath()
$tag = [guid]::NewGuid().ToString("N")
$pidFile = Join-Path $tmp "word_pdf_$tag.pid"
$outFile = Join-Path $tmp "word_pdf_$tag.out"
$errFile = Join-Path $tmp "word_pdf_$tag.err"
$self = [string]$PSCommandPath
$argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
  "`"$self`"", "-Worker", "-PidFile", "`"$pidFile`"",
  "-Docx", "`"$($docs -join '|')`"", "-Pdf", "`"$($pdfs -join '|')`"")
$child = Start-Process powershell -ArgumentList $argList -PassThru `
  -WindowStyle Hidden -RedirectStandardOutput $outFile `
  -RedirectStandardError $errFile
$limit = 1000 * (30 + $TimeoutSec * $docs.Count)
$status = 0
if (-not $child.WaitForExit($limit)) {
  # Only the Word process the worker recorded is stopped. When it recorded
  # none, its Word is left running and the message says so.
  $ids = @()
  if (Test-Path $pidFile) {
    $ids = @((Get-Content $pidFile) -split "," | Where-Object { $_ -ne "" })
  }
  foreach ($id in $ids) {
    Stop-Process -Id ([int]$id) -Force -ErrorAction SilentlyContinue
  }
  Start-Sleep -Seconds 1
  if (-not $child.HasExited) {
    Stop-Process -Id $child.Id -Force -ErrorAction SilentlyContinue
  }
  $what = if ($ids.Count -gt 0) {
    "own Word process stopped: " + ($ids -join ",")
  } else {
    "own Word process not identified, left running"
  }
  Write-Output ("FAIL`ttimeout after " + ($limit / 1000) + " s, $what`t")
  $status = 1
}
if (Test-Path $outFile) {
  $lines = @(Get-Content $outFile)
  $lines
  $ok = @($lines | Where-Object { $_ -like "OK`t*" })
  if ($ok.Count -ne $docs.Count) { $status = 1 }
} else {
  $status = 1
}
if (Test-Path $errFile) {
  $err = (Get-Content $errFile -Raw)
  if ($err) { Write-Output ("FAIL`tworker error: " + $err.Trim() + "`t") }
}
Remove-Item $pidFile, $outFile, $errFile -ErrorAction SilentlyContinue
exit $status
