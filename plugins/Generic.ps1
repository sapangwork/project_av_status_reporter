# plugins/Generic.ps1
param($WMIObject, $ManualName)

$name = if ($WMIObject) { $WMIObject.displayName } else { $ManualName }
$enabled = if ($WMIObject) { "State Code: " + $WMIObject.productState } else { "Unknown" }

[PSCustomObject]@{
    AV_Name             = $name
    Product_Version     = "N/A"
    Engine_Version      = "N/A (Generic)"
    Sig_Version         = "N/A"
    Sig_Update_Time     = "N/A"
    Is_Enabled          = $enabled
    Last_Quick_Scan     = "N/A"
    Last_Full_Scan      = "N/A"
    Note                = "No specific plugin found."
}
