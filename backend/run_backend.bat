@echo off
REM Start the Coconut Disease Detection backend using the tfenv Python interpreter.
REM Edit TFENV_PY below if your conda environment is installed elsewhere.

SET "TFENV_PY=%USERPROFILE%\anaconda3\envs\tfenv\python.exe"
IF NOT EXIST "%TFENV_PY%" (
    echo ERROR: Python executable not found at "%TFENV_PY%"
    echo Please update run_backend.bat with the correct path for your tfenv environment.
    pause
    exit /b 1
)

REM Run from project root so backend.main imports correctly.
cd /d "%~dp0\.."
"%TFENV_PY%" -m uvicorn backend.main:app --host 0.0.0.0 --port 8000 --reload
