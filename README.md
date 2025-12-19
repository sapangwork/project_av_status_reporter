# AV Status Report Tool for Windows

[![PowerShell](https://img.shields.io/badge/Language-PowerShell-blue.svg)](https://microsoft.com/powershell)
[![Platform](https://img.shields.io/badge/Platform-Windows-orange.svg)](https://www.microsoft.com/windows)
[![License](https://img.shields.io/badge/License-MIT-green.svg)]()

這是一個基於 PowerShell 開發的高效能防毒軟體合規盤點工具，專為 **資安檢測人員** 與 **系統管理員** 設計。

本工具透過混合偵測技術 (Hybrid Detection)，自動化收集 Windows 環境中的防毒軟體詳細資訊。具備 **跨環境自動適應**、**深度檔案檢測**、**插件式架構**以及**合規數據標準化**功能。掃描完成後，會自動生成包含精確版本號、特徵碼日期與掃描歷史的標準化 JSON 報告，解決傳統 WMI 偵測資訊不全的痛點。

## 🚀 主要功能 (Features)

* **混合偵測引擎 (Hybrid Detection Engine)**: 結合 **WMI 查詢**、**登錄檔 (Registry) 解析** 與 **實體檔案 (File System) 檢測**，有效繞過廠商的版本隱藏機制 (如 PC-cillin UniClient 架構)。
* **跨平台自動適應**: 自動偵測作業系統版本。針對 **Windows Server** (無 SecurityCenter2) 自動切換為服務與登錄檔偵測模式；針對 **Windows Client** 優先使用 WMI。
* **合規性專注 (Compliance Focused)**: 特別針對 ISO/SOC 稽核需求，抓取 **「上一次掃描結束時間 (Last Scan Time)」** 與 **「特徵碼更新時間」**，而非單純的執行耗時。
* **插件式架構 (Plugin Architecture)**: 採用獨立的 `.ps1` 模組設計 (如 `TrendMicro.ps1`, `Defender.ps1`)，可輕鬆擴充新廠牌支援而不影響核心邏輯。
* **標準化 JSON 輸出**: 無論防毒軟體廠牌為何 (Symantec, McAfee, Trend Micro, Defender)，統一輸出嚴格定義的 JSON 格式，便於與 SIEM 或資產管理平台整合。

## 📋 前置需求 (Prerequisites)

1. **作業系統**: Windows 10 / 11 / Server 2016 / 2019 / 2022。
2. **PowerShell**: 建議使用 PowerShell 5.1 或以上版本。
3. **執行權限**: 必須以 **系統管理員 (Administrator)** 身分執行，以讀取 System Registry 與 Program Files 目錄。

## ⚙️ 系統設定 (Configuration)

在執行程式前，請確保 PowerShell 執行策略允許執行腳本：

1. 以系統管理員身分開啟 PowerShell。
2. 輸入以下指令以暫時放寬執行權限 (僅對當前視窗有效)：
    ```powershell
    Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
    ```

## 🚀 使用說明 (Usage)

### 1. 部署工具
將專案資料夾下載或複製至目標 Windows 主機：

```text
C:\Temp\project_av_status_reporter\
```

### 2. 啟動程式

```powershell
cd C:\Temp\project_av_status_reporter
.\Get-AVstatus.ps1
```

### 3. 匯出報告
若需要將結果儲存為檔案以利後續分析，請使用管線 (Pipeline) 導出：

```powershell
.\Get-AVstatus.ps1 | Out-File -Encoding utf8 report.json
```

## 📂 輸出檔案結構
工具採用模組化結構，主程式會自動載入 `plugins/` 下的腳本：

```
project_av_status_reporter/
├── Get-AVstatus.ps1              # 主程式核心 (Entry Point)
├── README.md                   # 說明文件
└── plugins/                    # 廠商專屬模組
    ├── Microsoft_Defender.ps1  # Native API 支援
    ├── TrendMicro.ps1          # 混合偵測 (Uninstall Key + File Inspection)
    ├── Symantec.ps1            # Registry 解析 (public-opstate)
    ├── McAfee.ps1              # DAT 版本擷取
    └── Generic.ps1             # WMI 通用備案
```

### JSON 輸出範例

```json
[
  {
    "AV_Name": "Trend Micro Apex One",
    "Product_Version": "14.0.1106",
    "Engine_Version": "7.7.1052",
    "Sig_Version": "File: lpt$vpn.987",
    "Sig_Update_Time": "2025-12-18 10:00:00",
    "Is_Enabled": "Enabled/Running (Corp)",
    "Last_Quick_Scan": "N/A",
    "Last_Full_Scan": "2025-12-17 03:00:00",
    "Note": "Hybrid detection: Uninstall Key (Ver) + File (Eng) + Reg (ScanTime)"
  }
]
```

## 🔌 插件開發指南 (Plugin Development)

本工具採用開放式架構，您可以透過撰寫 PowerShell 腳本 (.ps1) 來擴充對其他防毒軟體（如 Kaspersky, Sophos, ESET）的支援。

1. **檔案命名與存放路徑**:  
   所有插件必須存放於 `plugins/` 資料夾中。  
   命名: 建議使用 `廠商名稱.ps1` (例如 `Kaspersky.ps1`)。

2. **輸入參數 (Input Parameters)**  
   所有插件腳本必須在首行宣告接收 `$WMIObject` 參數，即使您的偵測邏輯不依賴 WMI。

   ```powershell
   param($WMIObject)
   ```

3. **輸出規範 (Output Schema)**  
   插件執行完畢後，必須回傳一個 `PSCustomObject` 物件，並包含下列固定欄位。若無法取得某項資訊，請填寫 "N/A"。

   | 欄位名稱         | 資料類型 | 說明                     | 範例值                      |
   |------------------|----------|--------------------------|-----------------------------|
   | AV_Name          | String   | 防毒軟體顯示名稱         | "Kaspersky Endpoint Security" |
   | Product_Version  | String   | 應用程式主版本號         | "11.6.0.394"               |
   | Engine_Version   | String   | 掃描引擎核心版本         | "1.0.2.3"                  |
   | Sig_Version      | String   | 特徵碼/病毒碼版本        | "2025.12.18.001"           |
   | Sig_Update_Time  | String   | 特徵碼更新時間 (YYYY-MM-DD HH:mm:ss) | "2025-12-18 09:30:00" |
   | Is_Enabled       | String   | 運作狀態描述             | "Enabled/Running"          |
   | Last_Quick_Scan  | String   | 最近一次快速掃描結束時間 | "2025-12-18 12:00:00"      |
   | Last_Full_Scan   | String   | 最近一次完整掃描結束時間 | "2025-12-15 02:00:00"      |
   | Note             | String   | 資料來源或偵測備註       | "Data retrieved from Registry" |

4. **程式碼範本 (Template)**  
   您可以複製以下範本來開始開發新的插件：

   ```powershell
   # plugins/NewVendor.ps1
   param($WMIObject)

   # 初始化預設值
   $info = @{
       Name = "New Vendor AV"; ProdVer = "N/A"; EngVer = "N/A";
       SigVer = "N/A"; SigDate = "N/A"; Status = "Unknown";
       Quick = "N/A"; Full = "N/A"
   }

   # TODO: 在此實作您的偵測邏輯
   # 1. 讀取 Registry: Get-ItemProperty "HKLM:\SOFTWARE\Vendor..."
   # 2. 檢查檔案: Get-Item "C:\Program Files\Vendor\engine.dll"
   # 3. 檢查服務: Get-Service "VendorService"

   # 回傳標準物件
   [PSCustomObject]@{
       AV_Name             = $info.Name
       Product_Version     = $info.ProdVer
       Engine_Version      = $info.EngVer
       Sig_Version         = $info.SigVer
       Sig_Update_Time     = $info.SigDate
       Is_Enabled          = $info.Status
       Last_Quick_Scan     = $info.Quick
       Last_Full_Scan      = $info.Full
       Note                = "Custom plugin for New Vendor"
   }
   ```

5. **註冊插件 (Registration)**  
   完成插件撰寫後，請編輯主程式 `Get-AVstatus.ps1`，在 **步驟 2 (Dispatch Phase)** 的 `if/elseif` 判斷區塊中加入新廠商的關鍵字對應：

   ```powershell
   elseif ($avName -match "Kaspersky" -or $avName -match "KES") {
       $scriptName = "Kaspersky.ps1"
   }
   ```

⚠️ **免責聲明 (Disclaimer)**  
本工具僅供安全性評估、資產盤點與合規稽核用途。在企業網絡中執行掃描前，請確保您已取得相關授權。作者不對因使用本工具造成的任何系統中斷或數據遺失負責。

---

## 📝 版本紀錄 (Version History)

**v1.0.0 (Current) - 2025-12-18**  
- [發布] 初始版本發布。  
- [新增] 支援 Microsoft Defender, Trend Micro, Symantec, McAfee 四大主流廠牌。  
- [新增] 混合偵測邏輯：解決 Trend Micro 雲端版 (UniClient) 版本隱藏問題。  
- [新增] 掃描時間解析：支援從 Registry Scheduler 解析排程掃描紀錄。  
- [優化] 欄位標準化：統一輸出欄位。

---

## 👥 作者 (Authors)

- **Sapang** - 專案開發與核心邏輯 (Core Developer)  
- **Gemini** - AI 協作助手與程式優化 (AI Assistant)
