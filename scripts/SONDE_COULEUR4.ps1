param([string]$out)
# SONDE_COULEUR4.ps1 : enregistre le contenu du presse-papiers (copie TypeEdit) dans le dossier $out.
$ErrorActionPreference = 'Continue'
if (-not (Test-Path $out)) { New-Item -ItemType Directory -Path $out -Force | Out-Null }
$log = Join-Path $out 'log.txt'
function L($s) { Add-Content -Path $log -Value $s }
L ('SONDE4 ' + (Get-Date))
try {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
} catch { L ('assemblies : ' + $_) }
$src = @"
using System;
using System.Runtime.InteropServices;
public class CB4 {
  [DllImport("user32.dll")] public static extern bool OpenClipboard(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetClipboardData(uint f);
  [DllImport("user32.dll")] public static extern bool CloseClipboard();
  [DllImport("gdi32.dll")] public static extern uint GetEnhMetaFileBits(IntPtr h, uint n, byte[] b);
}
"@
try { Add-Type -TypeDefinition $src } catch { L ('Add-Type : ' + $_) }
$d = [System.Windows.Forms.Clipboard]::GetDataObject()
if ($d -eq $null) { L 'presse-papiers vide'; exit }
L ('formats : ' + (($d.GetFormats()) -join ', '))
try {
  if ([CB4]::OpenClipboard([IntPtr]::Zero)) {
    $h = [CB4]::GetClipboardData(14)
    if ($h -ne [IntPtr]::Zero) {
      $n = [CB4]::GetEnhMetaFileBits($h, 0, $null)
      $b = New-Object byte[] $n
      [void][CB4]::GetEnhMetaFileBits($h, $n, $b)
      [IO.File]::WriteAllBytes((Join-Path $out 't.emf'), $b)
      L ('t.emf : ' + $n + ' octets')
    } else { L 'pas de CF_ENHMETAFILE' }
    [void][CB4]::CloseClipboard()
  } else { L 'OpenClipboard refuse' }
} catch { L ('emf : ' + $_) }
foreach ($f in @('TypeEditZone', 'TypeEditZoneVersion')) {
  try {
    $o = $d.GetData($f)
    if ($o -eq $null) { L ($f + ' : null') }
    else {
      if ($o -is [byte[]]) { $bytes = $o }
      elseif ($o -is [IO.MemoryStream]) { $bytes = $o.ToArray() }
      elseif ($o -is [IO.Stream]) { $ms = New-Object IO.MemoryStream; $o.CopyTo($ms); $bytes = $ms.ToArray() }
      else { $bytes = [Text.Encoding]::UTF8.GetBytes([string]$o) }
      [IO.File]::WriteAllBytes((Join-Path $out ($f + '.bin')), $bytes)
      L ($f + ' : ' + $bytes.Length + ' octets, type ' + $o.GetType().FullName)
    }
  } catch { L ($f + ' : ' + $_) }
}
try {
  $img = $d.GetImage()
  if ($img -ne $null) { $img.Save((Join-Path $out 't.png'), [System.Drawing.Imaging.ImageFormat]::Png); L 't.png ok' }
} catch { L ('png : ' + $_) }
L 'fin'
