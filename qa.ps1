$ErrorActionPreference='Stop'
$base=Join-Path $env:TEMP ([guid]::NewGuid().ToString())
$env:LOCALAPPDATA=$base
function Put($relative,$value){
 $file=Join-Path $base $relative
 $null=[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
 [IO.File]::WriteAllText($file,$value)
}
function Check($value,$key){if(!$value){throw $key};Write-Output "PASS $key"}
Put '.codex\models_cache.json' '{"models":[{"slug":"demo","default_reasoning_level":"low","supported_reasoning_levels":[{"effort":"low"},{"effort":"high"}]},{"slug":"demo2","default_reasoning_level":"high","supported_reasoning_levels":[{"effort":"low"},{"effort":"high"}]}]}'
Put '.codex\config.toml' "model = `"demo`"`nmodel_reasoning_effort = `"low`"`n[other]`nmodel = `"keep`""
Put '.claude\settings.json' '{"env":{"ANTHROPIC_MODEL":"test-a","ANTHROPIC_DEFAULT_OPUS_MODEL":"test-b","KEEP":"unchanged"}}'
Put '.dsh\profiles\clawchat\cordis.patch.yml' "# custom`n[]`n"
Put '.dsh\profiles\desktop\cordis.patch.yml' '- id: agent-default-model
  name: ''@deepseek-ai/dsh-agent-default-model''
  config:
    provider: test
    model: deepseek-demo
- id: llm-pi-ai
  config:
    providers:
      test:
        api: openai-completions
        models:
          - id: deepseek-demo
'
$null=[IO.Directory]::CreateDirectory("$base\AppData\Local\agy\bin")
Copy-Item .\Fake.exe "$base\AppData\Local\agy\bin\agy.exe"
$src=[IO.File]::ReadAllText("$pwd\Panel.ps1").Replace('$HOME','$base')
$src=$src.Substring(0,$src.LastIndexOf('$null=$form.ShowDialog()'))
. ([scriptblock]::Create($src))
function ConfirmChange($msg){return $true}
function Receipt($a,$b,$c,$d){}
function Drain {
 $deadline=(Get-Date).AddSeconds(5)
 while($timer.Enabled -and (Get-Date) -lt $deadline){[Windows.Forms.Application]::DoEvents();Start-Sleep -Milliseconds 50}
 if($timer.Enabled){throw 'timeout'}
}
$form.Show()
$tabs[0].PerformClick()
$m.SelectedIndex=1;$segments[1].PerformClick();ApplySelection
Check (([IO.File]::ReadAllText("$base\.codex\config.toml")).Contains('model = "demo2"')) codex
$tabs[1].PerformClick()
$m.SelectedIndex=1;$segments[3].PerformClick();ApplySelection
$j=[IO.File]::ReadAllText("$base\.claude\settings.json")|ConvertFrom-Json
Check ($j.env.ANTHROPIC_MODEL -eq 'test-b' -and $j.env.KEEP -eq 'unchanged' -and $j.effortLevel -eq 'high') claude
$tabs[2].PerformClick()
$segments[4].PerformClick();ApplySelection
Check ((ReadDshEffort ([IO.File]::ReadAllText($script:deskPath))) -eq 'max') desk
$m.SelectedItem='官方预设 · deepseek-flash'
$segments[3].PerformClick()
$updated=Build 2 $script:raw 'deepseek-flash' (EffortCode)
Check ($updated.Contains('reasoningEffort: high')) clawchat
$tabs[3].PerformClick()
Drain
Check ($m.Items.Count -eq 3) agylist
Check ($m.Items[2] -eq 'Claude Demo') labels
$segments[4].PerformClick()
ApplySelection
Check ($script:agyLabel -eq 'Gemini Demo (High)') applyvariant
$segments[4].PerformClick()
$m.SelectedIndex=2
Check ($e.SelectedIndex -eq 0) reset
ApplySelection
Check ($script:agyLabel -eq 'Claude Demo') switch
$tabs[0].PerformClick();$tabs[3].PerformClick()
Check ($m.Text -eq 'Claude Demo' -and !$timer.Enabled) restore
$segments[4].PerformClick();LaunchAgy
Check (([IO.File]::ReadAllLines("$base\launch.txt") -join '|') -eq '--model|Claude Demo|--effort|high') args
Put 'fail' 'fail'
$reload.PerformClick();Drain
Check ($m.Items.Count -eq 3 -and $m.Text -eq 'Claude Demo') fallback
$bmp=New-Object Drawing.Bitmap($form.Width,$form.Height)
$form.DrawToBitmap($bmp,[Drawing.Rectangle]::new(0,0,$form.Width,$form.Height))
$bmp.Save("$pwd\agy61.png")
$rawBefore=[IO.File]::ReadAllText($agyFile)
Put '.gemini\antigravity-cli\settings.json' '{"other":true,"model":"New"}'
$e.SelectedIndex=0
$blocked=$false;try{PersistAgy}catch{$blocked=$true}
Check $blocked conflict
ReadAgyDefault
$m.Text='Custom Model'
PersistAgy
Check (([IO.File]::ReadAllText($agyFile)|ConvertFrom-Json).other) retain
Check ((@(ParseModels '{"models":[{"label":"Alpha"},{"id":"beta"}]}')).Count -eq 2) json
$terminalMode=$true
$cliArgs=@('set-default','agy','Claude Demo','default','--yes')
RunCli
Check ($script:agyLabel -eq 'Claude Demo') cliDefault
$cliArgs=@('preview','agy','Claude Demo','high')
RunCli
Check ($script:agyLabel -eq 'Claude Demo') cliPreview
$cliArgs=@('apply','agy','Claude Demo','low','--yes')
RunCli
Check (([IO.File]::ReadAllLines("$base\launch.txt") -join '|') -eq '--model|Claude Demo|--effort|low') cliLaunch
$form.Close()

