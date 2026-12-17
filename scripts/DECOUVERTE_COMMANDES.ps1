# DECOUVERTE_COMMANDES : cherche les noms de commandes ShapeScript dans le dossier de TypeEdit.
# LECTURE SEULE : le script ne modifie, ne deplace et ne supprime aucun fichier,
# et il ne lance rien dans TypeEdit. Il ecrit un seul fichier sur le Bureau :
# DECOUVERTE_COMMANDES_RESULTAT.txt
#
# Methode :
#  A. Fichiers texte (exemples .txt .sme .sli .htm .js ...) : liste des appels "objet.Methode"
#     qui ne sont pas dans la liste des commandes deja confirmees.
#  B. Fichiers binaires (.dll .exe ...) : on repere les endroits ou plusieurs commandes CONNUES
#     sont ecrites cote a cote (table des commandes), puis on liste les noms voisins : ce sont
#     des commandes probables, a faire verifier ensuite.
param([string]$Dossier = 'C:\TypeEdit_V14-LaserType_V14')

$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms
if (-not (Test-Path -LiteralPath $Dossier)) {
    $fb = New-Object System.Windows.Forms.FolderBrowserDialog
    $fb.Description = 'Choisir le dossier de TypeEdit (celui qui contient ShapeScript)'
    if ($fb.ShowDialog() -ne 'OK') { exit }
    $Dossier = $fb.SelectedPath
}
$bureau = [Environment]::GetFolderPath('Desktop')
$sortie = Join-Path $bureau 'DECOUVERTE_COMMANDES_RESULTAT.txt'

# Commandes deja confirmees (notice du projet). Sert de reference et de points de repere.
$connuesTxt = @'
NewCurve MoveTo LineTo ArcTTo ArcHTo ClosePath SetColor ShowValue InputScriptBox SelectAll ChangeMode
CopySelection CutSelection PasteSelection Newdoc SetState DelVar GetDocument GetTravail GetVersionProduct
GetFontList GetFontName GetFontNumber IsFontExist GetCharList GetResourceString
AddCurveToReeditableObject CreatUnicReeditableObject GetAppRoot OpenDoc Import2 GetImpParams GetExpParams
ExportSelection2 Deplace GetApiMapping GetCount GetZone GetPtMinX GetPtMaxX GetPtMinY GetPtMaxY GetPtMinZ GetPtMaxZ
ScaleX ScaleY ScaleZ DoBoolJoin DoBoolSubtract DoBoolCommon DoBoolNotCommon
AlignLeft AlignRight AlignTop AlignBottom AlignCenterHoriz AlignCenterVert AlignCenterObject AlignCenterOnPlate
AlignHorizSpacing AlignVertSpacing AlignSameSize AlignSameWidth AlignSameHeight AlignBringToFront AlignSetToBack
GetNbCourbe GetCourbe CreateCourbe BezierTo GetContour CreateZone CreateZoneNoAdd CreateZoneName
AddZoneUndoable ReplaceUndoable DoBoolOffset SetName SetVisible SetProperty GetPropertyValue
SetPropertyToObjectAndChildren GetSelection GetCurrentLayer SetCurrentLayer BeginCmd CmdAdd CmdRemplace EndCmd
UpdateLayers DuplicateOnCurve GetPathName SetSupportDimension SetSupportMargeH SetSupportMargeL SetSupportMargeP
GetNbLayer AutoConnect MergeDistance LinkDistance MergedLayers MoveToOrigin NoUi FillSolid
AddEdit SetBoxSize DoModalDynamic GetValueEdit CleanListEdit DoModalHTML
GetProfileDbl GetProfileLong GetProfileString WriteProfileDbl WriteProfileLong WriteProfileString ExecuteGlobal
'@
$connues = @{}
foreach ($n in ($connuesTxt -split '\s+')) { if ($n.Length -gt 0) { $connues[$n] = $true } }
$reperes = @($connues.Keys | Where-Object { $_.Length -ge 8 })
# noms courts ou tres courants : connus, mais pas utilises comme reperes
foreach ($n in @('Move','Rotate','Scale','Stretch','Close','Combine','Import','Offset','Sleep','Length','MoveUndoable','RotateUndoable','ScaleUndoable','ScaleXUndoable','ScaleYUndoable','ScaleZUndoable','StretchUndoable','CreateObject','Echo','Count','Item')) { $connues[$n] = $true }

$out = New-Object System.Text.StringBuilder
function L([string]$s) { [void]$out.AppendLine($s) }

$extTexte = @('.txt', '.sme', '.sli', '.htm', '.html', '.js', '.vbs', '.xml', '.ini', '.cfg', '.csv', '.bas')
$extIgnore = @('.png', '.jpg', '.jpeg', '.bmp', '.gif', '.ico', '.wav', '.mp3', '.avi', '.pdf', '.chm', '.zip', '.spc', '.ttf', '.otf', '.fon', '.gvt', '.eps', '.dxf')

$fichiers = @(Get-ChildItem -LiteralPath $Dossier -Recurse -File -ErrorAction SilentlyContinue)
L ('DECOUVERTE_COMMANDES  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
L ('Dossier : ' + $Dossier + '   (' + $fichiers.Count + ' fichiers)')
L ''

# ---------- A. Fichiers texte ----------
L '=== A. APPELS TROUVES DANS LES FICHIERS TEXTE (exemples, scripts, pages) ==='
L 'format : Methode   (nb de fichiers)   exemple : fichier : ligne'
$vus = @{}
$rx = [regex]'\b([A-Za-z_][A-Za-z0-9_]*)\.([A-Z][A-Za-z0-9_]{2,45})\b'
$nbTexte = 0
foreach ($f in $fichiers) {
    $e = $f.Extension.ToLower()
    if ($extTexte -notcontains $e) { continue }
    if ($f.Length -gt 3MB) { continue }
    $nbTexte++
    $lignes = $null
    try { $lignes = [IO.File]::ReadAllLines($f.FullName, [Text.Encoding]::GetEncoding(28591)) } catch { continue }
    for ($i = 0; $i -lt $lignes.Count; $i++) {
        $ms = $rx.Matches($lignes[$i])
        foreach ($m in $ms) {
            $nom = $m.Groups[2].Value
            if ($connues.ContainsKey($nom)) { continue }
            if (-not $vus.ContainsKey($nom)) {
                $t = $lignes[$i].Trim(); if ($t.Length -gt 110) { $t = $t.Substring(0, 110) }
                $vus[$nom] = @{ n = 0; fichiers = @{}; ex = ($f.Name + ' : ' + $t) }
            }
            $vus[$nom].n++
            $vus[$nom].fichiers[$f.Name] = $true
        }
    }
}
$nbA = 0
foreach ($k in ($vus.Keys | Sort-Object)) {
    L ($k.PadRight(34) + ' (' + $vus[$k].fichiers.Count + ' fichier(s))   ' + $vus[$k].ex)
    $nbA++
}
L ''
L ('-> ' + $nbA + ' appels hors liste connue, dans ' + $nbTexte + ' fichiers texte lus.')
L ''

# ---------- B. Fichiers binaires ----------
L '=== B. TABLES DE COMMANDES DANS LES FICHIERS BINAIRES ==='
L 'On liste les noms voisins des commandes connues. Les noms marques "connu" sont deja confirmes.'
L 'Les autres sont des candidats : il faudra les faire verifier (ils peuvent aussi etre des noms internes).'
L ''
$latin = [Text.Encoding]::GetEncoding(28591)
$testRapide = @('CmdRemplace', 'DoBoolJoin', 'AlignCenterHoriz', 'GetPtMaxX', 'BeginCmd', 'GetSelection')
$rxAscii = [regex]'[A-Za-z_][A-Za-z0-9_]{3,45}'
$rxWide = [regex]'(?:[A-Za-z0-9_]\x00){4,45}'
$nbBin = 0; $nbTables = 0
foreach ($f in $fichiers) {
    $e = $f.Extension.ToLower()
    if ($extTexte -contains $e -or $extIgnore -contains $e) { continue }
    if ($f.Length -lt 4096 -or $f.Length -gt 120MB) { continue }
    $s = $null
    try { $s = $latin.GetString([IO.File]::ReadAllBytes($f.FullName)) } catch { continue }
    $ok = $false
    foreach ($t in $testRapide) {
        $w = ($t.ToCharArray() -join [string][char]0)
        if ($s.IndexOf($t, [StringComparison]::Ordinal) -ge 0 -or $s.IndexOf($w, [StringComparison]::Ordinal) -ge 0) { $ok = $true; break }
    }
    if (-not $ok) { continue }
    $nbBin++
    Write-Host ('Analyse : ' + $f.Name)
    # positions des reperes
    $pos = New-Object System.Collections.Generic.List[object]
    foreach ($r in $reperes) {
        foreach ($forme in @($r, ($r.ToCharArray() -join [string][char]0))) {
            $p = 0; $c = 0
            while ($c -lt 30) {
                $p = $s.IndexOf($forme, $p, [StringComparison]::Ordinal)
                if ($p -lt 0) { break }
                $pos.Add([pscustomobject]@{ p = $p; r = $r }); $p += $forme.Length; $c++
            }
        }
    }
    if ($pos.Count -eq 0) { continue }
    $tri = @($pos | Sort-Object p)
    # regroupement en fenetres : un repere a moins de 3000 octets du precedent reste dans la fenetre
    $fen = @(); $deb = $tri[0].p; $fin = $tri[0].p; $set = @{}; $set[$tri[0].r] = $true
    for ($i = 1; $i -lt $tri.Count; $i++) {
        if ($tri[$i].p - $fin -le 3000) { $fin = $tri[$i].p; $set[$tri[$i].r] = $true }
        else { $fen += [pscustomobject]@{ d = $deb; f = $fin; n = $set.Count }; $deb = $tri[$i].p; $fin = $tri[$i].p; $set = @{}; $set[$tri[$i].r] = $true }
    }
    $fen += [pscustomobject]@{ d = $deb; f = $fin; n = $set.Count }
    $fen = @($fen | Where-Object { $_.n -ge 3 })
    if ($fen.Count -eq 0) { continue }
    L ('--- ' + $f.FullName + '   (' + [math]::Round($f.Length / 1MB, 1) + ' Mo, ' + $fen.Count + ' table(s))')
    foreach ($w in $fen) {
        $nbTables++
        $a = [math]::Max(0, $w.d - 4000); $b = [math]::Min($s.Length - 1, $w.f + 4000)
        $morceau = $s.Substring($a, $b - $a + 1)
        $noms = New-Object System.Collections.Generic.List[string]
        $vu2 = @{}
        $tous = @()
        foreach ($m in $rxAscii.Matches($morceau)) { $tous += [pscustomobject]@{ i = $m.Index; v = $m.Value } }
        foreach ($m in $rxWide.Matches($morceau)) { $tous += [pscustomobject]@{ i = $m.Index; v = ($m.Value -replace "`0", '') } }
        foreach ($t in ($tous | Sort-Object i)) {
            $v = $t.v
            if ($v.Length -lt 4 -or $v.Length -gt 45) { continue }
            if ($v -cnotmatch '^[A-Z][A-Za-z0-9_]*[a-z][A-Za-z0-9_]*$') { continue }
            if ($vu2.ContainsKey($v)) { continue }
            $vu2[$v] = $true
            if ($connues.ContainsKey($v)) { $noms.Add($v + ' [connu]') } else { $noms.Add($v) }
        }
        L ('  table pres du decalage ' + $w.d + ' (' + $w.n + ' commandes connues autour) :')
        foreach ($n in $noms) { L ('    ' + $n) }
        L ''
    }
}
L ('-> ' + $nbBin + ' binaires contenant des commandes, ' + $nbTables + ' table(s) trouvee(s).')
L ''
L 'FIN. Envoie ce fichier a Claude.'

[IO.File]::WriteAllText($sortie, $out.ToString(), [Text.Encoding]::UTF8)
Write-Host ''
Write-Host ('Termine. Resultat : ' + $sortie)
Write-Host ('Fichiers texte lus : ' + $nbTexte + ' / binaires utiles : ' + $nbBin + ' / tables : ' + $nbTables)
