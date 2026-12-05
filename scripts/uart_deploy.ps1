param(
    [string]$ComPort = "",
    [int]$BaudRate = 115200,
    [string]$ProjDir = (Split-Path -Parent $PSScriptRoot),
    [string]$User = "xilinx",
    [string]$Password = "xilinx",
    [switch]$SkipUpload,
    [string]$Dataset = "",
    [switch]$NoInit,
    [switch]$Builtin
)

$ErrorActionPreference = "Stop"

$bitPath = Join-Path $ProjDir "output\neural_spike_hdmi.bit"
$hwhPath = Join-Path $ProjDir "output\neural_spike_hdmi.hwh"
$pyPath  = Join-Path $ProjDir "scripts\pynq_run.py"

if (-not $SkipUpload) {
    foreach ($f in @($bitPath, $hwhPath, $pyPath)) {
        if (-not (Test-Path $f)) {
            throw "Required file missing: $f"
        }
    }
}

function Open-Port([string]$portName, [int]$baud) {
    $sp = New-Object System.IO.Ports.SerialPort $portName, $baud, 'None', 8, 'One'
    $sp.ReadTimeout = 500
    $sp.WriteTimeout = 2000
    $sp.DtrEnable = $true
    $sp.RtsEnable = $true
    $sp.NewLine = "`n"
    $sp.Open()
    return $sp
}

function Read-Available($sp, [int]$waitMs = 300) {
    Start-Sleep -Milliseconds $waitMs
    $sb = New-Object System.Text.StringBuilder
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $waitMs + 100) {
        $chunk = $sp.ReadExisting()
        if ($chunk.Length -gt 0) {
            [void]$sb.Append($chunk)
            $sw.Restart()
        } else {
            Start-Sleep -Milliseconds 30
        }
    }
    return $sb.ToString()
}

function Wait-ForPattern($sp, [string]$pattern, [int]$timeoutSec = 20) {
    $buf = ""
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $timeoutSec) {
        $chunk = $sp.ReadExisting()
        if ($chunk.Length -gt 0) {
            $buf += $chunk
            if ($buf -match $pattern) {
                return $buf
            }
        }
        Start-Sleep -Milliseconds 50
    }
    return $buf
}

function Send-ShellCommand($sp, [string]$cmd, [int]$timeoutSec = 30) {
    $marker = "__DONE_$(Get-Random -Minimum 10000 -Maximum 99999)__"
    $sp.DiscardInBuffer()
    $sp.Write("$cmd ; echo $marker`$?`n")
    $out = Wait-ForPattern $sp "$marker\d+" $timeoutSec
    return $out
}

function Upload-FileOverUart($sp, [string]$localFile, [string]$remoteFile, [bool]$gzipCompress) {
    $bytes = [System.IO.File]::ReadAllBytes($localFile)
    if ($gzipCompress) {
        $ms = New-Object System.IO.MemoryStream
        $gz = New-Object System.IO.Compression.GZipStream($ms, [System.IO.Compression.CompressionLevel]::Optimal)
        $gz.Write($bytes, 0, $bytes.Length)
        $gz.Close()
        $payload = $ms.ToArray()
        $remoteTarget = "$remoteFile.gz"
    } else {
        $payload = $bytes
        $remoteTarget = $remoteFile
    }

    $b64 = [Convert]::ToBase64String($payload)
    $shaLocal = ([System.BitConverter]::ToString(([System.Security.Cryptography.SHA256]::Create()).ComputeHash($bytes)) -replace '-', '').ToLower()
    Write-Host ("Uploading {0} ({1} bytes raw, {2} bytes wire, {3} b64 chars) -> {4}" -f (Split-Path -Leaf $localFile), $bytes.Length, $payload.Length, $b64.Length, $remoteTarget)

    [void](Send-ShellCommand $sp "rm -f $remoteTarget.b64 $remoteTarget" 10)

    $chunkSize = 512
    $total = [Math]::Ceiling($b64.Length / $chunkSize)
    $sp.DiscardInBuffer()
    $sp.Write("stty -echo; cat > $remoteTarget.b64 << '__B64_EOF__'`n")
    Start-Sleep -Milliseconds 200
    [void]$sp.ReadExisting()
    for ($i = 0; $i -lt $b64.Length; $i += $chunkSize) {
        $len = [Math]::Min($chunkSize, $b64.Length - $i)
        $line = $b64.Substring($i, $len)
        $sp.Write("$line`n")
        $idx = [Math]::Floor($i / $chunkSize) + 1
        if (($idx % 50) -eq 0 -or $idx -eq $total) {
            Write-Host ("  chunk {0}/{1} ({2:P0})" -f $idx, $total, ($idx / $total))
        }
        Start-Sleep -Milliseconds 55
    }
    $sp.Write("__B64_EOF__`n")
    Start-Sleep -Milliseconds 300
    [void](Send-ShellCommand $sp "stty echo" 10)

    if ($gzipCompress) {
        $decOut = Send-ShellCommand $sp "base64 -d $remoteTarget.b64 | gzip -dc > $remoteFile && rm -f $remoteTarget.b64 && sha256sum $remoteFile" 60
    } else {
        $decOut = Send-ShellCommand $sp "base64 -d $remoteTarget.b64 > $remoteFile && rm -f $remoteTarget.b64 && sha256sum $remoteFile" 30
    }

    if ($decOut -notmatch $shaLocal) {
        throw "SHA256 mismatch for $remoteFile! Expected $shaLocal, got:`n$decOut"
    }
    Write-Host "  Verified SHA256: $shaLocal"
}

$portsToTry = if ($ComPort -ne "") { @($ComPort) } else { @("COM5", "COM6", "COM7", "COM3") }
$activePort = $null
$sp = $null

foreach ($p in $portsToTry) {
    try {
        Write-Host "Probing $p at $BaudRate baud..."
        $cand = Open-Port $p $BaudRate
        $cand.DiscardInBuffer()
        $cand.Write("`n")
        $resp = Read-Available $cand 800
        if ($resp -match "login:|Password:|xilinx@|root@|pynq|:\~#|\$") {
            $activePort = $p
            $sp = $cand
            Write-Host "Detected Linux console on $p"
            break
        }
        $cand.Close()
    } catch {
        if ($cand) { try { $cand.Close() } catch {} }
    }
}

if (-not $sp) {
    throw "No active PYNQ Linux serial console found on ($($portsToTry -join ', ')). Ensure SW6 = 1:ON, 2:OFF, 3:OFF, 4:OFF, board is powered ON, and PYNQ has booted."
}

try {
    $sp.Write("`n")
    $prompt = Read-Available $sp 600
    if ($prompt -match "login:") {
        Write-Host "Logging in as $User..."
        $sp.Write("$User`n")
        $pwPrompt = Wait-ForPattern $sp "Password:" 8
        $sp.Write("$Password`n")
        [void](Wait-ForPattern $sp "(\$|#|xilinx@|pynq)" 10)
    }

    $destDir = "`$HOME/neural_spike_hdmi"
    [void](Send-ShellCommand $sp "mkdir -p $destDir" 10)

    if (-not $SkipUpload) {
        Upload-FileOverUart $sp $pyPath "$destDir/pynq_run.py" $false
        Upload-FileOverUart $sp $hwhPath "$destDir/neural_spike_hdmi.hwh" $true
        Upload-FileOverUart $sp $bitPath "$destDir/neural_spike_hdmi.bit" $true
    }

    $extraArgs = ""
    if ($NoInit) { $extraArgs += " --no-init" }
    if ($Builtin) { $extraArgs += " --source builtin" }
    if ($Dataset -ne "") {
        $dsResolved = (Resolve-Path $Dataset).Path
        $dsLeaf = Split-Path -Leaf $dsResolved
        $dsRemote = "$destDir/$dsLeaf"
        Upload-FileOverUart $sp $dsResolved $dsRemote $true
        $extraArgs += " --dataset $dsRemote"
    }

    Write-Host "Running pynq_run.py on ZCU104..."
    $runOut = Send-ShellCommand $sp "echo $Password | sudo -S -E /usr/local/share/pynq-venv/bin/python3 $destDir/pynq_run.py $destDir/neural_spike_hdmi.bit$extraArgs" 90
    Write-Host $runOut
} finally {
    if ($sp -and $sp.IsOpen) {
        try { [void](Send-ShellCommand $sp "stty echo" 2) } catch {}
        $sp.Close()
    }
}
