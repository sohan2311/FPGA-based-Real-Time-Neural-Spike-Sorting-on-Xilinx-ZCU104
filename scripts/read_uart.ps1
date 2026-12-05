foreach ($p in @('COM3','COM5','COM6','COM7')) {
    try {
        $sp = New-Object System.IO.Ports.SerialPort $p, 115200, 'None', 8, 'One'
        $sp.ReadTimeout = 500
        $sp.Open()
        Start-Sleep -Milliseconds 200
        $str = $sp.ReadExisting()
        $sp.Close()
        Write-Host "${p} received $($str.Length) bytes:"
        if ($str.Length -gt 0) {
            Write-Host $str
        }
    } catch {
        Write-Host "${p} error: $($_.Exception.Message)"
    }
}
