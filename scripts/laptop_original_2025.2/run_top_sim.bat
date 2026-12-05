@echo off
set VIV=C:\AMDDesignTools\2025.2\Vivado
set ROOT=%~dp0..
if not exist "%ROOT%\sim_run" mkdir "%ROOT%\sim_run"
cd /d "%ROOT%\sim_run"

call %VIV%\bin\xvlog.bat --nolog ^
  ..\src\spike_sorting\spike_gen.v ..\src\spike_sorting\bandpass_fir.v ^
  ..\src\spike_sorting\neo_detector.v ..\src\spike_sorting\waveform_buffer.v ^
  ..\src\spike_sorting\feature_extract.v ..\src\spike_sorting\online_cluster.v ^
  ..\src\spike_sorting\spike_sort_pipeline.v ..\src\display\color_palette.v ^
  ..\src\display\char_rom.v ..\src\display\strip_chart.v ..\src\display\scatter_plot.v ^
  ..\src\display\bar_chart.v ..\src\display\telemetry_hud.v ..\src\display\dashboard_renderer.v ^
  ..\src\hdmi\hdmi_timing_gen.v ..\src\top\neural_spike_top.v ^
  ..\sim\tb_neural_spike_top.v %VIV%\data\verilog\src\glbl.v || exit /b 1

call %VIV%\bin\xelab.bat --nolog -debug off -L unisims_ver -L unimacro_ver ^
  tb_neural_spike_top glbl -s tb_top_snap || exit /b 1

call %VIV%\bin\xsim.bat tb_top_snap --nolog -R
