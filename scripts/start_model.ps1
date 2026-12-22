param(
  [string]$Model = "$env:USERPROFILE\PersonalAi\Models\qwen2.5-1.5b-instruct-q4_k_m.gguf"
)
if (-not (Test-Path $Model)) { throw "Model not found: $Model" }
llama-server -m $Model --host 127.0.0.1 --port 8080 -c 4096 --reasoning-format deepseek
