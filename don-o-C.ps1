# don-o-C.ps1 - Quet va don o C an toan
# Cach chay: chuot phai PowerShell -> "Run as administrator", roi go:
#   powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Desktop\don-o-C.ps1"
# Script KHONG dung vao thu muc Windows he thong va Program Files.
# Mac dinh: tu dong xoa rac an toan, khong hoi.
# Muon duoc hoi tung muc thi chay them:  -Hoi

param([switch]$Hoi)

function GB($b) { if (-not $b) { return 0 }; [math]::Round($b / 1GB, 2) }
function SizeOf($path) {
    if (-not (Test-Path $path)) { return 0 }
    (Get-ChildItem $path -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
}
function Ask($q) { if (-not $Hoi) { Write-Host "$q -> tu dong: CO" -ForegroundColor DarkGray; return $true }; (Read-Host "$q (y/n)") -eq "y" }
function AskAlways($q) { if (-not $Hoi) { return $false }; (Read-Host "$q (y/n)") -eq "y" }
function Empty-Folder($path) {
    Get-ChildItem $path -Force -ErrorAction SilentlyContinue |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Nen chay PowerShell bang 'Run as administrator' de don duoc het." -ForegroundColor Yellow
    Write-Host "(Van tiep tuc, nhung mot so muc se bo qua.)`n"
}

$freeBefore = (Get-PSDrive C).Free
Write-Host "=== O C: da dung $(GB (Get-PSDrive C).Used) GB, con trong $(GB $freeBefore) GB ===`n" -ForegroundColor Cyan
Write-Host "Dang quet..." -ForegroundColor Yellow

$U = $env:USERPROFILE
$L = $env:LOCALAPPDATA
$targets = [ordered]@{
    "File tam cua ban (%TEMP%)"            = @($env:TEMP)
    "File tam cua Windows (C:\Windows\Temp)" = @("C:\Windows\Temp")
    "Bo dem Windows Update"                 = @("C:\Windows\SoftwareDistribution\Download")
    "Bao cao loi / crash dump"              = @("$L\CrashDumps", "C:\ProgramData\Microsoft\Windows\WER", "C:\Windows\Minidump")
    "Bo dem Chrome"                         = @("$L\Google\Chrome\User Data\Default\Cache", "$L\Google\Chrome\User Data\Default\Code Cache")
    "Bo dem Edge"                           = @("$L\Microsoft\Edge\User Data\Default\Cache", "$L\Microsoft\Edge\User Data\Default\Code Cache")
    "Bo dem Coc Coc"                        = @("$L\CocCoc\Browser\User Data\Default\Cache")
    "Bo dem anh thu nho (thumbnail)"        = @("$L\Microsoft\Windows\Explorer")
    "Bo dem npm / pip"                      = @("$L\npm-cache", "$env:APPDATA\npm-cache", "$L\pip\Cache")
}

$sizes = [ordered]@{}
foreach ($k in $targets.Keys) { $sizes[$k] = ($targets[$k] | ForEach-Object { SizeOf $_ } | Measure-Object -Sum).Sum }

$recycle = SizeOf 'C:\$Recycle.Bin'

# File lon trong thu muc nguoi dung (chi liet ke, khong tu xoa)
$bigUser = Get-ChildItem $U -Recurse -File -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Length -gt 300MB -and $_.FullName -notlike "$L\*" } |
    Sort-Object Length -Descending | Select-Object -First 25
$downloads = SizeOf "$U\Downloads"

# Bao cao
$out = @("BAO CAO O C - $(Get-Date)", "")
$out += "== Rac co the don =="
foreach ($k in $sizes.Keys) { $out += ("{0,-45} {1,8} GB" -f $k, (GB $sizes[$k])) }
$out += ("{0,-45} {1,8} GB" -f "Thung rac", (GB $recycle))
$hib = Get-Item C:\hiberfil.sys -Force -ErrorAction SilentlyContinue
if ($hib) { $out += ("{0,-45} {1,8} GB" -f "File ngu dong (hiberfil.sys)", (GB $hib.Length)) }
$out += "", "== Thu muc Downloads: $(GB $downloads) GB =="
$out += "", "== 25 file lon nhat trong thu muc nguoi dung (>300MB) - tu xem va xoa bang tay =="
$out += ($bigUser | Select-Object @{n='GB';e={GB $_.Length}}, LastWriteTime, FullName | Format-Table -AutoSize | Out-String -Width 300)
$report = Join-Path $U "Desktop\bao-cao-o-C.txt"
$out | Out-File $report -Encoding utf8
$out | Write-Host
Write-Host "Da luu bao cao: $report`n" -ForegroundColor Green

# Don dep
Write-Host "=== DON DEP ===" -ForegroundColor Cyan
foreach ($k in $targets.Keys) {
    if ($sizes[$k] -lt 10MB) { continue }
    if (Ask "Xoa '$k' ($(GB $sizes[$k]) GB)?") {
        if ($k -eq "Bo dem Windows Update") { Stop-Service wuauserv, bits -Force -ErrorAction SilentlyContinue }
        if ($k -like "Bo dem anh thu nho*") {
            Get-ChildItem "$L\Microsoft\Windows\Explorer" -Filter "thumbcache_*.db" -Force -ErrorAction SilentlyContinue |
                Remove-Item -Force -ErrorAction SilentlyContinue
        } else {
            $targets[$k] | ForEach-Object { if (Test-Path $_) { Empty-Folder $_ } }
        }
        if ($k -eq "Bo dem Windows Update") { Start-Service wuauserv, bits -ErrorAction SilentlyContinue }
        Write-Host "  Xong." -ForegroundColor Green
    }
}

if ($recycle -gt 10MB -and (Ask "Lam trong thung rac ($(GB $recycle) GB)?")) {
    Clear-RecycleBin -DriveLetter C -Force -ErrorAction SilentlyContinue; Write-Host "  Xong." -ForegroundColor Green }

if ($isAdmin -and (Ask "Don ban cap nhat Windows cu bang DISM? (an toan, mat 5-15 phut)")) {
    Dism.exe /Online /Cleanup-Image /StartComponentCleanup }

if ($isAdmin -and $hib -and (AskAlways "Tat che do ngu dong (Hibernate) de xoa hiberfil.sys $(GB $hib.Length) GB? (mat tinh nang Hibernate/Fast Startup)")) {
    powercfg /hibernate off; Write-Host "  Xong." -ForegroundColor Green }

if ($isAdmin -and (AskAlways "Mo Disk Cleanup cua Windows de don them (chon 'Clean up system files')?")) {
    Start-Process cleanmgr.exe -ArgumentList "/d C:" }

$freeAfter = (Get-PSDrive C).Free
Write-Host "`n=== XONG. Giai phong duoc $(GB ($freeAfter - $freeBefore)) GB. O C con trong $(GB $freeAfter) GB ===" -ForegroundColor Cyan
Write-Host "Xem them danh sach file lon trong $report de tu quyet dinh xoa." -ForegroundColor Yellow
Read-Host "Enter de thoat"
