# don-o-E.ps1 - Quet va don o E an toan
# Cach chay: chuot phai file -> "Run with PowerShell"
# hoac mo PowerShell va go:  powershell -ExecutionPolicy Bypass -File .\don-o-E.ps1
# Script KHONG xoa gi neu ban khong go "y" xac nhan tung muc.

$Drive = "E:\"
$Report = Join-Path $env:USERPROFILE "Desktop\bao-cao-o-E.txt"

function GB($b) { [math]::Round($b / 1GB, 2) }
function Ask($q) { (Read-Host "$q (y/n)") -eq "y" }

if (-not (Test-Path $Drive)) { Write-Host "Khong tim thay o E." -ForegroundColor Red; Read-Host "Enter de thoat"; exit }

$vol = Get-PSDrive E
Write-Host "`n=== O E: da dung $(GB $vol.Used) GB, con trong $(GB $vol.Free) GB ===`n" -ForegroundColor Cyan
Write-Host "Dang quet... (o lon co the mat vai phut)" -ForegroundColor Yellow

$files = Get-ChildItem $Drive -Recurse -File -Force -ErrorAction SilentlyContinue |
         Where-Object { $_.FullName -notlike "E:\System Volume Information*" }

# 1. Thu muc cap 1 nang nhat
$topDirs = $files | Group-Object { ($_.FullName -split '\\')[1] } |
    ForEach-Object { [pscustomobject]@{ ThuMuc = "E:\" + $_.Name; GB = GB (($_.Group | Measure-Object Length -Sum).Sum) } } |
    Sort-Object GB -Descending | Select-Object -First 15

# 2. 30 file lon nhat
$bigFiles = $files | Sort-Object Length -Descending | Select-Object -First 30 FullName, @{n='GB';e={GB $_.Length}}, LastWriteTime

# 3. File cai dat / anh dia cu
$installers = $files | Where-Object { $_.Extension -in '.exe','.msi','.iso','.img' -and $_.FullName -notmatch '\\(Program Files|Games|Steam|Epic)' }

# 4. File trung (cung kich thuoc > 50MB, roi so hash)
$dupes = $files | Where-Object Length -gt 50MB | Group-Object Length | Where-Object Count -gt 1 |
    ForEach-Object { $_.Group | Get-FileHash -Algorithm MD5 -ErrorAction SilentlyContinue } |
    Group-Object Hash | Where-Object Count -gt 1

# 5. Rac: thung rac o E, file tam, node_modules
$recycle  = Get-ChildItem "E:\`$RECYCLE.BIN" -Recurse -File -Force -ErrorAction SilentlyContinue
$tempFiles = $files | Where-Object { $_.Extension -in '.tmp','.temp','.log','.bak','.dmp' -or $_.Name -eq 'Thumbs.db' }
$nodeMods = Get-ChildItem $Drive -Recurse -Directory -Force -Filter node_modules -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch 'node_modules.+node_modules' }

# --- Bao cao ---
$out = @()
$out += "BAO CAO O E - $(Get-Date)"
$out += "`n== 15 thu muc nang nhat =="; $out += ($topDirs | Format-Table -AutoSize | Out-String)
$out += "== 30 file lon nhat ==";       $out += ($bigFiles | Format-Table -AutoSize | Out-String -Width 300)
$out += "== File cai dat/ISO: $($installers.Count) file, $(GB (($installers | Measure-Object Length -Sum).Sum)) GB =="
$out += ($installers | Sort-Object Length -Descending | Select-Object FullName, @{n='GB';e={GB $_.Length}} | Format-Table -AutoSize | Out-String -Width 300)
$out += "== File trung lap (>50MB) =="
foreach ($d in $dupes) { $out += "--- $(GB (Get-Item $d.Group[0].Path).Length) GB moi ban:"; $d.Group | ForEach-Object { $out += "   $($_.Path)" } }
$out += "`n== Thung rac o E: $(GB (($recycle | Measure-Object Length -Sum).Sum)) GB"
$out += "== File tam/log/bak: $($tempFiles.Count) file, $(GB (($tempFiles | Measure-Object Length -Sum).Sum)) GB"
$out += "== node_modules: $($nodeMods.Count) thu muc"; $nodeMods | ForEach-Object { $out += "   $($_.FullName)" }
$out | Out-File $Report -Encoding utf8
$out | Write-Host
Write-Host "`nDa luu bao cao: $Report" -ForegroundColor Green

# --- Don dep (chi khi ban dong y) ---
Write-Host "`n=== DON DEP - moi muc deu hoi truoc ===" -ForegroundColor Cyan

if ($recycle -and (Ask "Lam trong thung rac o E ($(GB (($recycle | Measure-Object Length -Sum).Sum)) GB)?")) {
    Clear-RecycleBin -DriveLetter E -Force -ErrorAction SilentlyContinue; Write-Host "Da lam trong." -ForegroundColor Green }

if ($tempFiles -and (Ask "Xoa $($tempFiles.Count) file tam/log/bak?")) {
    $tempFiles | Remove-Item -Force -ErrorAction SilentlyContinue; Write-Host "Da xoa." -ForegroundColor Green }

foreach ($n in $nodeMods) {
    if (Ask "Xoa $($n.FullName) (co the cai lai bang npm install)?") { Remove-Item $n.FullName -Recurse -Force -ErrorAction SilentlyContinue } }

foreach ($f in ($installers | Sort-Object Length -Descending)) {
    if (Ask "Xoa file cai dat $($f.FullName) ($(GB $f.Length) GB)?") { Remove-Item $f.FullName -Force -ErrorAction SilentlyContinue } }

foreach ($d in $dupes) {
    Write-Host "`nFile trung - giu ban dau, co the xoa cac ban con lai:" -ForegroundColor Yellow
    Write-Host "  GIU: $($d.Group[0].Path)"
    foreach ($x in ($d.Group | Select-Object -Skip 1)) {
        if (Ask "  Xoa ban trung $($x.Path)?") { Remove-Item $x.Path -Force -ErrorAction SilentlyContinue } } }

$vol = Get-PSDrive E
Write-Host "`n=== XONG. O E con trong: $(GB $vol.Free) GB ===" -ForegroundColor Cyan
Read-Host "Enter de thoat"
