param([ValidateSet("0.6B","1.7B","4B")][string]$Size = "1.7B")
$dir = "$env:USERPROFILE\PersonalAi\Models"
New-Item -ItemType Directory -Force $dir | Out-Null
$file = "Qwen_Qwen3-$Size-Q4_K_M.gguf"
curl.exe -L --fail -C - -o "$dir\$file" "https://huggingface.co/bartowski/Qwen_Qwen3-$Size-GGUF/resolve/main/$file"
if ($LASTEXITCODE -ne 0) { throw "Download failed" }
Write-Host "Start it: scripts\start_model.ps1 -Model `"$dir\$file`""
