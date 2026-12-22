$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Force "$PSScriptRoot/../.tools" | Out-Null
$html=Get-Content "$PSScriptRoot/../MoonTransit.html" -Raw
$checks=Get-Content "$PSScriptRoot/smoke.js" -Raw
$src=[Net.WebUtility]::HtmlEncode($html.Replace('</html>',"<script>$checks</script></html>"))
"<meta charset=utf-8><style>body{margin:0;background:#aaa}iframe{border:none}</style><iframe width=390 height=1540 srcdoc=""$src""></iframe>" | Set-Content "$PSScriptRoot/../.tools/phone.html" -Encoding utf8NoBOM
$html.Replace('</html>',"<script>$checks</script></html>") | Set-Content "$PSScriptRoot/../.tools/atlas.html" -Encoding utf8NoBOM
