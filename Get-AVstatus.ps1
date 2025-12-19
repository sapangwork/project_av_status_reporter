# Get-AVstatus.ps1
# 跨平台防毒資訊收集器 - 主控端

$PluginDir = Join-Path $PSScriptRoot "plugins"

Write-Host "[*] Starting Antivirus Inventory Scan..." -ForegroundColor Cyan

# --- 步驟 1: 偵測安裝了哪些防毒軟體 (Discovery Phase) ---
$detectedAVs = @()

# 1.1 嘗試 WMI (Client 端有效)
try {
    $wmiAVs = Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntivirusProduct -ErrorAction Stop
    foreach ($av in $wmiAVs) {
        $detectedAVs += @{ Name = $av.displayName; Source = "WMI"; WMIObj = $av }
    }
} catch {
    # Server 端通常沒有 SecurityCenter2，忽略錯誤
}

# 1.2 嘗試 Service 關鍵字 (Server 端補救)
$knownServices = @{
    "TrendMicro"  = "ntrtscan";         # Apex One / OfficeScan
    "TrendMicro2" = "Amsp";             # PC-cillin / UniClient
    "Symantec"    = "SepMasterService"; 
    "McAfee"      = "McShield";
    "CrowdStrike" = "CSFalconService"
}

foreach ($key in $knownServices.Keys) {
    if (Get-Service $knownServices[$key] -ErrorAction SilentlyContinue) {
        # 避免重複加入
        if (-not ($detectedAVs.Name -match $key)) {
            $detectedAVs += @{ Name = $key; Source = "Service"; WMIObj = $null }
        }
    }
}

# 1.3 總是加入 Defender
if (-not ($detectedAVs.Name -like "*Defender*")) {
    $detectedAVs += @{ Name = "Microsoft Defender"; Source = "Native"; WMIObj = $null }
}

# --- 步驟 2: 動態呼叫對應插件 (Dispatch Phase) ---
$finalReport = @()

foreach ($item in $detectedAVs) {
    $avName = $item.Name
    Write-Host "    [+] Found: $avName" -ForegroundColor Green

    # 簡單的名稱對應邏輯
    $scriptName = "Generic.ps1" 
    
    if ($avName -match "Defender") { 
        $scriptName = "Microsoft_Defender.ps1" 
    }
    elseif ($avName -match "Trend" -or $avName -match "PC-cillin") { 
        $scriptName = "TrendMicro.ps1" 
    }
    elseif ($avName -match "Symantec" -or $avName -match "SEP"){ 
        $scriptName = "Symantec.ps1" 
    }
    elseif ($avName -match "McAfee" -or $avName -match "Trellix")  { 
        $scriptName = "McAfee.ps1" 
    }

    $scriptPath = Join-Path $PluginDir $scriptName

    # 呼叫插件並接收結果
    if (Test-Path $scriptPath) {
        $pluginResult = & $scriptPath -WMIObject $item.WMIObj
        $finalReport += $pluginResult
    } else {
        # Fallback
        $pluginResult = & (Join-Path $PluginDir "Generic.ps1") -WMIObject $item.WMIObj -ManualName $avName
        $finalReport += $pluginResult
    }
}

# --- 步驟 3: 輸出標準化結果 (確保欄位順序) ---
$finalReport | Select-Object AV_Name, Product_Version, Engine_Version, Sig_Version, Sig_Update_Time, Is_Enabled, Last_Quick_Scan, Last_Full_Scan, Note | ConvertTo-Json -Depth 2
