# Fenetre de saisie de REPERES_PERCAGE_V3.txt : une ligne par taille de cercle
# -> nouveau diametre, couleur (liste deroulante avec apercu), repere de centre (case a cocher).
# Entree : fichier de groupes ("diametre|nombre|r,v,b" par ligne, r,v,b = couleur actuelle lue, "-" si inconnue). Sortie : une ligne par taille
# "diametre|r|v|b|repere" (r,v,b vides = couleur inchangee), puis "OK".
param([string]$fichierIn, [string]$fichierOut)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$ci = [Globalization.CultureInfo]::InvariantCulture

$lignes = @([IO.File]::ReadAllLines($fichierIn, [Text.Encoding]::ASCII) | Where-Object { $_.Trim().Length -gt 0 })
$nt = $lignes.Count
if ($nt -lt 1) { exit }

# Palette meca (PRESET_MASTER) + couleurs simples. Null = inchangee ou saisie libre.
$pal = [ordered]@{
  '(inchangee)'          = $null
  'PVC3 (cyan clair)'    = @(152,255,255)
  'PVC5 (bleu-vert clair)' = @(178,230,230)
  'PVC10 (olive)'        = @(128,128,0)
  'PVC19 (gris-bleu)'    = @(126,178,178)
  'PVC30 (bleu-vert)'    = @(100,152,152)
  'PMMA3 (orange)'       = @(255,128,0)
  'PMMA5 (sable)'        = @(230,200,100)
  'PMMA15 (jaune)'       = @(255,204,0)
  'PMMA30 (ocre)'        = @(230,178,74)
  'COMP3 (violet)'       = @(128,0,192)
  'Rainurage (cyan)'     = @(0,255,255)
  'Textes (gris)'        = @(192,192,192)
  'Chutes (jaune vif)'   = @(255,255,0)
  'Rouge'                = @(255,0,0)
  'Vert'                 = @(0,255,0)
  'Bleu'                 = @(0,0,255)
  'Magenta'              = @(255,0,255)
  'Noir'                 = @(0,0,0)
  'Blanc'                = @(255,255,255)
  'Autre...'             = $null
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Reperes de percage'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 10)
$form.StartPosition = 'CenterScreen'
$form.TopMost = $true
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$hPanel = [Math]::Min(34 * $nt + 10, 520)
$form.ClientSize = New-Object System.Drawing.Size(880, ($hPanel + 110))

function NouveauLabel($texte, $x, $y, $w) {
  $l = New-Object System.Windows.Forms.Label
  $l.Text = $texte
  $l.Location = New-Object System.Drawing.Point($x, $y)
  $l.Size = New-Object System.Drawing.Size($w, 24)
  return $l
}

# en-tetes
$form.Controls.Add((NouveauLabel 'Taille actuelle' 10 10 170))
$form.Controls.Add((NouveauLabel 'Couleur actuelle' 185 10 120))
$form.Controls.Add((NouveauLabel 'Nouveau D (mm)' 320 10 100))
$form.Controls.Add((NouveauLabel 'Nouvelle couleur' 430 10 130))
$form.Controls.Add((NouveauLabel 'Repere' 770 10 80))

$panel = New-Object System.Windows.Forms.Panel
$panel.Location = New-Object System.Drawing.Point(0, 36)
$panel.Size = New-Object System.Drawing.Size(880, $hPanel)
$panel.AutoScroll = $true
$form.Controls.Add($panel)

# choix d'une couleur dans la liste d'une ligne
$onCombo = {
  param($s, $e)
  $pnl = $s.Tag.Pnl
  $lbl = $s.Tag.Lbl
  $nom = [string]$s.SelectedItem
  if ($nom -eq 'Autre...') {
    $dlg = New-Object System.Windows.Forms.ColorDialog
    $dlg.FullOpen = $true
    if ($dlg.ShowDialog($script:form) -eq 'OK') {
      $c = $dlg.Color
      $pnl.Tag = @([int]$c.R, [int]$c.G, [int]$c.B)
    } else {
      $s.SelectedIndex = 0
      return
    }
  } else {
    $pnl.Tag = $script:pal[$nom]
  }
  $rgb = $pnl.Tag
  if ($rgb) {
    $pnl.BackColor = [System.Drawing.Color]::FromArgb([int]$rgb[0], [int]$rgb[1], [int]$rgb[2])
    $lbl.Text = ('{0},{1},{2}' -f $rgb[0], $rgb[1], $rgb[2])
  } else {
    $pnl.BackColor = [System.Drawing.SystemColors]::Control
    $lbl.Text = ''
  }
}

$rows = @()
for ($i = 0; $i -lt $nt; $i++) {
  $p = $lignes[$i].Split('|')
  $y = 5 + 34 * $i

  $lab = NouveauLabel ('{0} mm  ({1})' -f $p[0], $p[1]) 10 ($y + 4) 170

  $cur = $null
  if ($p.Count -ge 3 -and $p[2] -match '^(\d+),(\d+),(\d+)$') { $cur = @([int]$Matches[1], [int]$Matches[2], [int]$Matches[3]) }
  $cpn = New-Object System.Windows.Forms.Panel
  $cpn.Location = New-Object System.Drawing.Point(185, ($y + 2))
  $cpn.Size = New-Object System.Drawing.Size(26, 26)
  $cpn.BorderStyle = 'FixedSingle'
  $clb = NouveauLabel '?' 216 ($y + 4) 95
  if ($cur) {
    $cpn.BackColor = [System.Drawing.Color]::FromArgb($cur[0], $cur[1], $cur[2])
    $clb.Text = ('{0},{1},{2}' -f $cur[0], $cur[1], $cur[2])
  } else {
    $cpn.BackColor = [System.Drawing.SystemColors]::Control
  }

  $tb = New-Object System.Windows.Forms.TextBox
  $tb.Text = $p[0]
  $tb.Location = New-Object System.Drawing.Point(320, ($y + 2))
  $tb.Size = New-Object System.Drawing.Size(95, 26)

  $cb = New-Object System.Windows.Forms.ComboBox
  $cb.DropDownStyle = 'DropDownList'
  $cb.Location = New-Object System.Drawing.Point(430, ($y + 2))
  $cb.Size = New-Object System.Drawing.Size(190, 26)
  foreach ($nom in $pal.Keys) { [void]$cb.Items.Add($nom) }

  $pnl = New-Object System.Windows.Forms.Panel
  $pnl.Location = New-Object System.Drawing.Point(630, ($y + 2))
  $pnl.Size = New-Object System.Drawing.Size(30, 26)
  $pnl.BorderStyle = 'FixedSingle'
  $pnl.BackColor = [System.Drawing.SystemColors]::Control
  $pnl.Tag = $null

  $lbl = NouveauLabel '' 662 ($y + 4) 100

  $chk = New-Object System.Windows.Forms.CheckBox
  $chk.Text = 'repere'
  $chk.Checked = $false
  $chk.Location = New-Object System.Drawing.Point(770, ($y + 2))
  $chk.Size = New-Object System.Drawing.Size(90, 26)

  $cb.Tag = @{ Pnl = $pnl; Lbl = $lbl }
  $cb.SelectedIndex = 0
  $cb.Add_SelectedIndexChanged($onCombo)

  $panel.Controls.AddRange(@($lab, $cpn, $clb, $tb, $cb, $pnl, $lbl, $chk))
  $rows += [pscustomobject]@{ Tb = $tb; Pnl = $pnl; Chk = $chk }
}

$yb = 36 + $hPanel + 12
$all = New-Object System.Windows.Forms.CheckBox
$all.Text = 'Repere de centre sur toutes les tailles'
$all.Location = New-Object System.Drawing.Point(10, $yb)
$all.Size = New-Object System.Drawing.Size(330, 28)
$all.Add_CheckedChanged({
  param($s, $e)
  foreach ($r in $script:rows) { $r.Chk.Checked = $s.Checked }
})
$form.Controls.Add($all)

$btnOk = New-Object System.Windows.Forms.Button
$btnOk.Text = 'OK'
$btnOk.Location = New-Object System.Drawing.Point(660, $yb)
$btnOk.Size = New-Object System.Drawing.Size(90, 32)
$btnOk.Add_Click({
  $res = New-Object System.Collections.Generic.List[string]
  foreach ($r in $script:rows) {
    $t = ($r.Tb.Text.Trim() -replace ',', '.') -replace '\s', ''
    $d = 0.0
    if (-not [double]::TryParse($t, [Globalization.NumberStyles]::Float, $script:ci, [ref]$d) -or $d -le 0) {
      [void][System.Windows.Forms.MessageBox]::Show('Diametre invalide : ' + $r.Tb.Text, 'Reperes de percage')
      return
    }
    $c = $r.Pnl.Tag
    if ($c) { $col = '{0}|{1}|{2}' -f $c[0], $c[1], $c[2] } else { $col = '||' }
    $rep = 0
    if ($r.Chk.Checked) { $rep = 1 }
    $res.Add(('{0}|{1}|{2}' -f $d.ToString('0.#####', $script:ci), $col, $rep))
  }
  $res.Add('OK')
  [IO.File]::WriteAllText($script:fichierOut, ($res -join "`r`n"), [Text.Encoding]::ASCII)
  $script:form.DialogResult = 'OK'
  $script:form.Close()
})
$form.Controls.Add($btnOk)
$form.AcceptButton = $btnOk

$btnAn = New-Object System.Windows.Forms.Button
$btnAn.Text = 'Annuler'
$btnAn.Location = New-Object System.Drawing.Point(760, $yb)
$btnAn.Size = New-Object System.Drawing.Size(100, 32)
$btnAn.DialogResult = 'Cancel'
$form.Controls.Add($btnAn)
$form.CancelButton = $btnAn

[void]$form.ShowDialog()
