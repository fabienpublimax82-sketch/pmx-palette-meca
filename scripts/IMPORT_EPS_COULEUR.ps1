# Compagnon de IMPORT_EPS_COULEUR.txt : choisit un EPS CorelDRAW et le traduit en commandes de dessin.
param([string]$out)
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Filter = 'EPS (*.eps)|*.eps'
$d.Title = 'Import EPS couleur'
if ($d.ShowDialog() -ne 'OK') { exit }
$ci = [Globalization.CultureInfo]::InvariantCulture
$k = 0.000352777778
function F([string]$s) { ([double]::Parse($s, $ci) * $k).ToString('0.0000000', $ci) }
function Fv([double]$v) { ($v * $k).ToString('0.0000000', $ci) }
$sb = New-Object System.Text.StringBuilder
$corps = $false; $ouvert = $false
# Trait "aller-retour" (A -> B -> A, ou 2 points fermes) : on ne dessine qu'un seul passage, en trait ouvert.
$sub = New-Object System.Collections.ArrayList
$pts = New-Object System.Collections.ArrayList
$sc = $false; $closed = $false; $nbFix = 0
function Pm($p, $q) { ([math]::Abs($p[0] - $q[0]) -le 10) -and ([math]::Abs($p[1] - $q[1]) -le 10) }
function VideSub {
  if ($script:sub.Count -eq 0) { return }
  $n = $script:pts.Count
  $demi = 0
  if (-not $script:sc) {
    if ($script:closed -and $n -eq 2 -and -not (Pm ($script:pts[0]) ($script:pts[1]))) {
      $demi = 2
    } elseif ($n -ge 3 -and (Pm ($script:pts[0]) ($script:pts[$n - 1]))) {
      $ok = $true
      for ($i = 1; $i -lt [math]::Floor($n / 2); $i++) {
        if (-not (Pm ($script:pts[$i]) ($script:pts[$n - 1 - $i]))) { $ok = $false; break }
      }
      if ($ok) { $demi = [int][math]::Ceiling($n / 2) }
    }
    if ($demi -gt 0 -and (Pm ($script:pts[0]) ($script:pts[$demi - 1]))) { $demi = 0 }
  }
  if ($demi -gt 0) {
    $q = $script:pts
    [void]$script:sb.AppendLine("M $(Fv $q[0][0]),$(Fv $q[0][1])")
    for ($i = 1; $i -lt $demi; $i++) { [void]$script:sb.AppendLine("L $(Fv $q[$i][0]),$(Fv $q[$i][1])") }
    $script:nbFix = $script:nbFix + 1
  } else {
    foreach ($x in $script:sub) { [void]$script:sb.AppendLine($x) }
    if ($script:closed) { [void]$script:sb.AppendLine('C') }
  }
  $script:sub.Clear()
  $script:pts.Clear()
  $script:sc = $false
  $script:closed = $false
}
$oc = $null; $fc = $null
# TEST : le noir (decoupe) devient la couleur meca COMP3 (dibond 3 mm) = 128,0,192. Mettre '0,0,0' pour desactiver.
$noirVers = '128,0,192'
function Fin {
  if ($script:ouvert) {
    VideSub
    $c = $script:oc; if ($c -eq $null) { $c = $script:fc }; if ($c -eq $null) { $c = '0,0,0' }
    if ($c -eq '0,0,0') { $c = $script:noirVers }
    [void]$script:sb.AppendLine("E $c"); $script:ouvert = $false
  }
}
foreach ($raw in [IO.File]::ReadAllLines($d.FileName, [Text.Encoding]::GetEncoding(28591))) {
  $l = $raw.Trim()
  if (-not $corps) { if ($l.StartsWith('%%Page:')) { $corps = $true }; continue }
  if ($l.Length -eq 0) { continue }
  $t = $l -split '\s+'
  $n = $t.Length
  $op = $t[$n - 1]
  if ($op -ceq 'm' -and $n -eq 3) {
    VideSub
    if (-not $ouvert) { [void]$sb.AppendLine('Z'); $ouvert = $true }
    [void]$sub.Add("M $(F $t[0]),$(F $t[1])")
    [void]$pts.Add(@([double]::Parse($t[0], $ci), [double]::Parse($t[1], $ci)))
  } elseif (($op -eq 'L') -and $n -eq 3 -and $ouvert) {
    [void]$sub.Add("L $(F $t[0]),$(F $t[1])")
    [void]$pts.Add(@([double]::Parse($t[0], $ci), [double]::Parse($t[1], $ci)))
  } elseif (($op -eq 'c') -and $n -eq 7 -and $ouvert) {
    [void]$sub.Add("B $(F $t[0]),$(F $t[1]),$(F $t[2]),$(F $t[3]),$(F $t[4]),$(F $t[5])")
    [void]$pts.Add(@([double]::Parse($t[4], $ci), [double]::Parse($t[5], $ci)))
    $sc = $true
  } elseif ($l -eq '@c') {
    if ($ouvert) { $closed = $true; VideSub }
  } elseif ($l.StartsWith('@rax')) {
    Fin; $oc = $null; $fc = $null
  } elseif ($l.Contains('create_spot_color') -and $l -match '\[\s*([\d.]+)\s+([\d.]+)\s+([\d.]+)(\s+([\d.]+))?\s*\]') {
    # ton direct (ex. CutContour) : on prend sa couleur de remplacement
    $a = [double]::Parse($Matches[1],$ci); $b = [double]::Parse($Matches[2],$ci); $g = [double]::Parse($Matches[3],$ci)
    if ($Matches[5]) {
      $kk = 1 - [double]::Parse($Matches[5],$ci)
      $c = '{0},{1},{2}' -f [int](255*(1-$a)*$kk), [int](255*(1-$b)*$kk), [int](255*(1-$g)*$kk)
    } else {
      $c = '{0},{1},{2}' -f [int]($a*255), [int]($b*255), [int]($g*255)
    }
    if ($op -eq 'set_outline') { $oc = $c } else { $fc = $c }
  } elseif ($l.Contains('create_rgb_color') -and $n -ge 5) {
    $c = '{0},{1},{2}' -f [int]([double]::Parse($t[0],$ci)*255), [int]([double]::Parse($t[1],$ci)*255), [int]([double]::Parse($t[2],$ci)*255)
    if ($op -eq 'set_outline') { $oc = $c } else { $fc = $c }
  } elseif ($l.Contains('create_cmyk_color') -and $n -ge 6) {
    $kk = 1 - [double]::Parse($t[3],$ci)
    $c = '{0},{1},{2}' -f [int](255*(1-[double]::Parse($t[0],$ci))*$kk), [int](255*(1-[double]::Parse($t[1],$ci))*$kk), [int](255*(1-[double]::Parse($t[2],$ci))*$kk)
    if ($op -eq 'set_outline') { $oc = $c } else { $fc = $c }
  }
}
Fin
[void]$sb.AppendLine("nbFix = $nbFix")
[IO.File]::WriteAllText($out, $sb.ToString(), [Text.Encoding]::ASCII)
