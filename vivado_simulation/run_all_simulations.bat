@echo off
setlocal
set ROOT=%~dp0..
set LOGDIR=%~dp0logs
set WORKDIR=%~dp0xsim_work
if not defined VIVADO_BIN (
    if exist "C:\AMDDesignTools\2025.2\Vivado\bin\xvlog.bat" (
        set VIVADO_BIN=C:\AMDDesignTools\2025.2\Vivado\bin
        set GLBL=C:\AMDDesignTools\2025.2\Vivado\data\verilog\src\glbl.v
    ) else (
        set VIVADO_BIN=D:\Vivado\2023.2\bin
        set GLBL=D:\Vivado\2023.2\data\verilog\src\glbl.v
    )
)
if not exist "%LOGDIR%" mkdir "%LOGDIR%"
if not exist "%WORKDIR%" mkdir "%WORKDIR%"
pushd "%WORKDIR%"

call "%VIVADO_BIN%\xvlog.bat" --nolog ^
  "%ROOT%\src\spike_sorting\spike_gen.v" ^
  "%ROOT%\src\spike_sorting\bandpass_fir.v" ^
  "%ROOT%\src\spike_sorting\neo_detector.v" ^
  "%ROOT%\src\spike_sorting\waveform_buffer.v" ^
  "%ROOT%\src\spike_sorting\feature_extract.v" ^
  "%ROOT%\src\spike_sorting\online_cluster.v" ^
  "%ROOT%\src\spike_sorting\spike_sort_pipeline.v" ^
  "%ROOT%\src\display\color_palette.v" ^
  "%ROOT%\src\display\char_rom.v" ^
  "%ROOT%\src\display\strip_chart.v" ^
  "%ROOT%\src\display\scatter_plot.v" ^
  "%ROOT%\src\display\bar_chart.v" ^
  "%ROOT%\src\display\telemetry_hud.v" ^
  "%ROOT%\src\display\dashboard_renderer.v" ^
  "%ROOT%\src\hdmi\hdmi_timing_gen.v" ^
  "%ROOT%\src\axi\axi_dataset_ctrl.v" ^
  "%ROOT%\src\axi\axi_fb_overlay.v" ^
  "%ROOT%\src\top\neural_spike_top.v" ^
  "%ROOT%\sim\tb_spike_sort_pipeline.v" ^
  "%ROOT%\sim\tb_axi_fb_overlay.v" ^
  "%ROOT%\sim\tb_neural_spike_top.v" ^
  "%GLBL%" > "%LOGDIR%\xvlog_compile.log" 2>&1 || exit /b 1

call "%VIVADO_BIN%\xelab.bat" --nolog -debug off -L unisims_ver -L unimacro_ver -L xpm tb_spike_sort_pipeline glbl -s snap_pipeline > "%LOGDIR%\xelab_pipeline.log" 2>&1 || exit /b 1
call "%VIVADO_BIN%\xsim.bat" snap_pipeline --nolog -R > "%LOGDIR%\sim_tb_spike_sort_pipeline.log" 2>&1 || exit /b 1

call "%VIVADO_BIN%\xelab.bat" --nolog -debug off -L unisims_ver -L unimacro_ver -L xpm tb_axi_fb_overlay glbl -s snap_axi_fb > "%LOGDIR%\xelab_axi_fb.log" 2>&1 || exit /b 1
call "%VIVADO_BIN%\xsim.bat" snap_axi_fb --nolog -R > "%LOGDIR%\sim_tb_axi_fb_overlay.log" 2>&1 || exit /b 1

call "%VIVADO_BIN%\xelab.bat" --nolog -debug off -L unisims_ver -L unimacro_ver -L xpm tb_neural_spike_top glbl -s snap_top > "%LOGDIR%\xelab_neural_spike_top.log" 2>&1 || exit /b 1
call "%VIVADO_BIN%\xsim.bat" snap_top --nolog -R > "%LOGDIR%\sim_tb_neural_spike_top.log" 2>&1 || exit /b 1

popd
echo ALL 3 ACTIVE VIVADO SIMULATIONS COMPLETED SUCCESSFULLY
