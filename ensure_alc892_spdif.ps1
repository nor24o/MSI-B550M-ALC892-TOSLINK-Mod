# Self-healing S/PDIF Optical Unlock for Realtek ALC892 (MSI B550M PRO-VDH / MS-7C95)
# Dynamically locates the current DriverKey (000x) for HDAUDIO\FUNC_01&VEN_10EC&DEV_0892
# and ensures Node 0x1E (Pin 48 SPDIF-OUT) is configured as 0x01451150 (Optical Rear, always plugged in).

$ErrorActionPreference = 'Stop'
$logPath = Join-Path $PSScriptRoot 'last_run.log'

function Write-Log {
    param([string]$Message)
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    "$ts | $Message" | Out-File -FilePath $logPath -Append -Encoding utf8
}

function Compare-ByteArrays {
    param([byte[]]$A, [byte[]]$B)
    if ($null -eq $A -or $null -eq $B -or $A.Length -ne $B.Length) { return $false }
    for ($i = 0; $i -lt $A.Length; $i++) {
        if ($A[$i] -ne $B[$i]) { return $false }
    }
    return $true
}

try {
    "---" | Out-File -FilePath $logPath -Append -Encoding utf8

    # 1. Locate the Realtek ALC892 HDA device
    $dev = Get-PnpDevice | Where-Object {
        $_.InstanceId -match '^HDAUDIO\\FUNC_01&VEN_10EC&DEV_0892' -and $_.Status -ne 'Unknown'
    } | Select-Object -First 1

    if (-not $dev) {
        Write-Log "ERROR: ALC892 device (VEN_10EC&DEV_0892) not found. Is HD Audio Controller enabled in BIOS?"
        exit 1
    }

    $driverKeyRel = (Get-PnpDeviceProperty -InstanceId $dev.InstanceId -KeyName 'DEVPKEY_Device_Driver').Data
    if (-not $driverKeyRel) {
        Write-Log "ERROR: Could not resolve DEVPKEY_Device_Driver for $($dev.InstanceId)"
        exit 1
    }

    $baseReg = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$driverKeyRel"
    $drvInfo = Get-ItemProperty -Path $baseReg
    Write-Log "Found ALC892 at $driverKeyRel (Driver=$($drvInfo.Driver), Desc=$($drvInfo.DriverDesc))"

    if ($drvInfo.Driver -notmatch 'HdAudio\.sys') {
        Write-Log "WARNING: Device is using $($drvInfo.Driver) instead of Microsoft HdAudio.sys. PinConfigOverrideVerbs may be ignored by vendor driver."
    }

    # Extract Codec Address (CAd) from InstanceId trailing 4 hex digits (e.g. 0001 -> CAd 0)
    $cad = 0
    if ($dev.InstanceId -match '\\[^\\]+&([0-9A-Fa-f]{2})[0-9A-Fa-f]{2}$') {
        $cad = [Convert]::ToInt32($Matches[1], 16) -band 0xF
    }
    $highByte = [byte](($cad -shl 4) -bor 0x01) # CAd (4 bits) | NID high nibble (0x1 for 0x1E)

    # Target verbs for Node 0x1E = 0x01451150 (Assoc 5, Seq 0, Black, JackDetectOverride=1, SPDIF Out, Optical, Rear Jack)
    $targetVerbs = @{
        0x1C = [byte[]]@(0x50, 0x1C, 0xE7, $highByte)
        0x1D = [byte[]]@(0x11, 0x1D, 0xE7, $highByte)
        0x1E = [byte[]]@(0x45, 0x1E, 0xE7, $highByte)
        0x1F = [byte[]]@(0x01, 0x1F, 0xE7, $highByte)
    }

    $verbsReg  = Join-Path $baseReg 'PinConfigOverrideVerbs'
    $globalReg = Join-Path $baseReg 'GlobalSettings'
    if (-not (Test-Path $verbsReg))  { New-Item -Path $verbsReg -Force | Out-Null }
    if (-not (Test-Path $globalReg)) { New-Item -Path $globalReg -Force | Out-Null }

    $changed = $false
    $verbProps = Get-ItemProperty -Path $verbsReg
    $numVerbsBytes = $verbProps.NumVerbs
    $numVerbs = 0
    if ($numVerbsBytes -is [byte[]] -and $numVerbsBytes.Length -ge 4) {
        $numVerbs = [BitConverter]::ToInt32($numVerbsBytes, 0)
    } elseif ($numVerbsBytes -is [int]) {
        $numVerbs = $numVerbsBytes
    }

    # Find existing verb slots for Node 0x1E (verb 0x71C..0x71F)
    $foundSlots = @{}
    for ($i = 0; $i -lt $numVerbs; $i++) {
        $name = '{0:D4}' -f $i
        $val = $verbProps.$name
        if ($val -is [byte[]] -and $val.Length -eq 4) {
            if ($val[2] -eq 0xE7 -and $val[3] -eq $highByte -and $targetVerbs.ContainsKey([int]$val[1])) {
                $foundSlots[[int]$val[1]] = $name
            }
        }
    }

    # Update or append the 4 Node 0x1E verbs
    foreach ($verbLo in @(0x1C, 0x1D, 0x1E, 0x1F)) {
        $desired = $targetVerbs[$verbLo]
        if ($foundSlots.ContainsKey($verbLo)) {
            $slotName = $foundSlots[$verbLo]
            $current = $verbProps.$slotName
            if (-not (Compare-ByteArrays $current $desired)) {
                Set-ItemProperty -Path $verbsReg -Name $slotName -Value $desired -Type Binary
                Write-Log "Updated PinConfigOverrideVerbs\$slotName -> $(($desired | ForEach-Object { '{0:X2}' -f $_ }) -join ' ')"
                $changed = $true
            }
        } else {
            $slotName = '{0:D4}' -f $numVerbs
            Set-ItemProperty -Path $verbsReg -Name $slotName -Value $desired -Type Binary
            Write-Log "Appended PinConfigOverrideVerbs\$slotName -> $(($desired | ForEach-Object { '{0:X2}' -f $_ }) -join ' ')"
            $numVerbs++
            $changed = $true
        }
    }

    # Ensure NumVerbs matches count
    $desiredNumBytes = [BitConverter]::GetBytes([int]$numVerbs)
    if (-not (Compare-ByteArrays $numVerbsBytes $desiredNumBytes)) {
        Set-ItemProperty -Path $verbsReg -Name 'NumVerbs' -Value $desiredNumBytes -Type Binary
        Write-Log "Updated NumVerbs -> $numVerbs"
        $changed = $true
    }

    # Ensure GlobalSettings flags are set
    $globalProps = Get-ItemProperty -Path $globalReg
    $oneBytes  = [byte[]]@(1, 0, 0, 0)
    $zeroBytes = [byte[]]@(0, 0, 0, 0)

    if (-not (Compare-ByteArrays $globalProps.SendFakePcxCfgDefVerbs $oneBytes)) {
        Set-ItemProperty -Path $globalReg -Name 'SendFakePcxCfgDefVerbs' -Value $oneBytes -Type Binary
        Write-Log "Set GlobalSettings\SendFakePcxCfgDefVerbs = 1"
        $changed = $true
    }
    if (-not (Compare-ByteArrays $globalProps.SpdifOutputEchosRearRenderWhenNoAc3 $zeroBytes)) {
        Set-ItemProperty -Path $globalReg -Name 'SpdifOutputEchosRearRenderWhenNoAc3' -Value $zeroBytes -Type Binary
        Write-Log "Set GlobalSettings\SpdifOutputEchosRearRenderWhenNoAc3 = 0"
        $changed = $true
    }

    if ($changed) {
        Write-Log "Changes applied - restarting ALC892 device..."
        Disable-PnpDevice -InstanceId $dev.InstanceId -Confirm:$false
        Start-Sleep -Seconds 1
        Enable-PnpDevice -InstanceId $dev.InstanceId -Confirm:$false
        Write-Log "ALC892 restarted successfully. Digital Audio (S/PDIF) unlocked."
    } else {
        Write-Log "OK: ALC892 S/PDIF override already intact. No changes needed."
    }
} catch {
    Write-Log "EXCEPTION: $($_.Exception.Message)"
    exit 1
}
