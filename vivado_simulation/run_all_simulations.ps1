$ErrorActionPreference = "Stop"
$SimDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $SimDir
$LogDir = Join-Path $SimDir "logs"
$WorkDir = Join-Path $SimDir "xsim_work"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null

if (Test-Path "C:\AMDDesignTools\2025.2\Vivado\bin\xvlog.bat") {
    $VivBin = "C:\AMDDesignTools\2025.2\Vivado\bin"
    $Glbl = "C:\AMDDesignTools\2025.2\Vivado\data\verilog\src\glbl.v"
} else {
    $VivBin = "D:\Vivado\2023.2\bin"
    $Glbl = "D:\Vivado\2023.2\data\verilog\src\glbl.v"
}

$Files = @(
    "$Root\src\spike_sorting\spike_gen.v",
    "$Root\src\spike_sorting\bandpass_fir.v",
    "$Root\src\spike_sorting\neo_detector.v",
    "$Root\src\spike_sorting\waveform_buffer.v",
    "$Root\src\spike_sorting\feature_extract.v",
    "$Root\src\spike_sorting\online_cluster.v",
    "$Root\src\spike_sorting\spike_sort_pipeline.v",
    "$Root\src\display\color_palette.v",
    "$Root\src\display\char_rom.v",
    "$Root\src\display\strip_chart.v",
    "$Root\src\display\scatter_plot.v",
    "$Root\src\display\bar_chart.v",
    "$Root\src\display\telemetry_hud.v",
    "$Root\src\display\dashboard_renderer.v",
    "$Root\src\hdmi\hdmi_timing_gen.v",
    "$Root\src\axi\axi_dataset_ctrl.v",
    "$Root\src\axi\axi_fb_overlay.v",
    "$Root\src\top\neural_spike_top.v",
    "$Root\sim\tb_spike_sort_pipeline.v",
    "$Root\sim\tb_axi_fb_overlay.v",
    "$Root\sim\tb_neural_spike_top.v",
    $Glbl
)

Push-Location $WorkDir
try {
    & "$VivBin\xvlog.bat" --nolog @Files *> (Join-Path $LogDir "xvlog_compile.log")
    if ($LASTEXITCODE -ne 0) { throw "xvlog failed" }

    $Tests = @(
        @{ Top = "tb_spike_sort_pipeline"; Snap = "snap_pipeline"; Name = "pipeline" },
        @{ Top = "tb_axi_fb_overlay";      Snap = "snap_axi_fb";   Name = "axi_fb_overlay" },
        @{ Top = "tb_neural_spike_top";    Snap = "snap_top";      Name = "neural_spike_top" }
    )

    foreach ($t in $Tests) {
        Write-Host ("Elaborating " + $t.Top + "...")
        & "$VivBin\xelab.bat" --nolog -debug off -L unisims_ver -L unimacro_ver -L xpm $t.Top glbl -s $t.Snap *> (Join-Path $LogDir ("xelab_" + $t.Name + ".log"))
        if ($LASTEXITCODE -ne 0) { throw ("xelab failed for " + $t.Top) }

        Write-Host ("Simulating " + $t.Top + "...")
        & "$VivBin\xsim.bat" $t.Snap --nolog -R *> (Join-Path $LogDir ("sim_" + $t.Top + ".log"))
        if ($LASTEXITCODE -ne 0) { throw ("xsim failed for " + $t.Top) }
    }
    Write-Host "ALL 3 ACTIVE VIVADO SIMULATIONS COMPLETED SUCCESSFULLY"
} finally {
    Pop-Location
}
