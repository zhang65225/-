@echo off
setlocal
rem Use a separate MATLAB R2024a session; the system PATH may select R2015b.
set "APP=%MATLAB_ROOT%\bin\matlab.exe"
if not exist "%APP%" set "APP=D:\Exe\MATLAB2024a\bin\matlab.exe"
if not exist "%APP%" set "APP=%ProgramFiles%\MATLAB\R2024a\bin\matlab.exe"
if not exist "%APP%" (
  echo MATLAB R2024a not found. Set MATLAB_ROOT to the installation directory.
  pause
  exit /b 1
)
if not exist "%~dp0results" mkdir "%~dp0results"
echo Opening 2FSK in MATLAB R2024a ...
"%APP%" -wait -nosplash -nodesktop -sd "%~dp0." -logfile "%~dp0results\launch.log" -r "try, f=radio(); waitfor(f); catch err, disp(getReport(err)); exit(1); end; exit(0);"
if errorlevel 1 (
  echo Launch failed. See results\launch.log
  pause
  exit /b 1
)
endlocal
