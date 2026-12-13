@echo off
cd /d "%~dp0"
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
"%CSC%" /nologo /target:winexe /optimize /win32icon:icon.ico /out:NumberFinder.exe /r:System.Windows.Forms.dll /r:System.Drawing.dll NumberFinder.cs
if errorlevel 1 (echo Build failed.) else (echo Built NumberFinder.exe)
pause
