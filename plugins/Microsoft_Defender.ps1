# plugins/Microsoft_Defender.ps1
param($WMIObject)

try {
    $status = Get-MpComputerStatus -ErrorAction Stop
    
    # 時間格式轉換
    $quickScanTime = "N/A"
    if ($status.QuickScanEndTime) {
        $quickScanTime = Get-Date $status.QuickScanEndTime -Format "yyyy-MM-dd HH:mm:ss"
    }

    $fullScanTime = "N/A"
    if ($status.FullScanEndTime) {
        $fullScanTime = Get-Date $status.FullScanEndTime -Format "yyyy-MM-dd HH:mm:ss"
    }

    $enabledState = "Enabled"
    if ($status.AntivirusEnabled -eq $false) { $enabledState = "Disabled" }
    elseif ($status.AMRunningMode -eq "Passive") { $enabledState = "Passive Mode" }

    [PSCustomObject]@{
        AV_Name             = "Microsoft Defender"
        Product_Version     = $status.AMProductVersion
        Engine_Version      = $status.AMEngineVersion
        Sig_Version         = $status.AntispywareSignatureVersion
        Sig_Update_Time     = $status.AntispywareSignatureLastUpdated.ToString("yyyy-MM-dd HH:mm:ss")
        Is_Enabled          = $enabledState
        Last_Quick_Scan     = $quickScanTime
        Last_Full_Scan      = $fullScanTime
        Note                = "Data retrieved via Get-MpComputerStatus"
    }
} catch {
    # 如果完全沒啟用 Defender 或 Server 未安裝 Feature
    [PSCustomObject]@{
        AV_Name             = "Microsoft Defender"
        Product_Version     = "N/A"
        Engine_Version      = "N/A"
        Sig_Version         = "N/A"
        Sig_Update_Time     = "N/A"
        Is_Enabled          = "Disabled/Not Installed"
        Last_Quick_Scan     = "N/A"
        Last_Full_Scan      = "N/A"
        Note                = "Defender service not accessible"
    }
}
