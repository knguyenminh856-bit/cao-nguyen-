$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Set-Location -LiteralPath "d:\cao nguyen"
& python "d:\cao nguyen\inspector\run_with_tunnel.py" @args
