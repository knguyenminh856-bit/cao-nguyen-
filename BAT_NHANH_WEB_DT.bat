@echo off
chcp 65001 >nul
cd /d "d:\cao nguyen"
python "d:\cao nguyen\inspector\run_with_tunnel.py" --open %*
