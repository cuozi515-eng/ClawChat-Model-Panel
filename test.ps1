$ErrorActionPreference='Stop'
$src=[IO.File]::ReadAllText("$pwd\Panel.ps1")
$env:LOCALAPPDATA=Join-Path $env:TEMP ([guid]::NewGuid().ToString())
. ([scriptblock]::Create($src.Substring(0,$src.LastIndexOf('$null=$form.ShowDialog()'))))
$script:queries=0
function QueryAgy {
 $script:queries++
 $state.models=@('gemini-test','claude-test')
 ShowAgy
 StoreAgy
}
LoadBackend 3
$m.SelectedIndex=1
$e.SelectedItem='高'
LoadBackend 1
LoadBackend 3
if($queries -ne 1 -or $m.Text -ne 'claude-test' -or $e.Text -ne '高'){throw 'cache miss'}
$stored=[IO.File]::ReadAllText($cacheFile)|ConvertFrom-Json
if($stored.choice -ne 'claude-test' -or $stored.strength -ne '高'){throw 'disk cache miss'}
$script:state=@{models=@();choice='';strength='';stamp=''}
$read=$src.Substring($src.IndexOf('$cacheFile=Join-Path'),$src.IndexOf('function StoreAgy')-$src.IndexOf('$cacheFile=Join-Path'))
. ([scriptblock]::Create($read))
ShowAgy
if($m.Text -ne 'claude-test' -or $e.Text -ne '高'){throw 'restart failed'}
LoadBackend 3 $true
if($queries -ne 2){throw 'refresh failed'}
'PASS'


$sample=Join-Path $env:LOCALAPPDATA 'sample.toml'
$initial="model = `"demo`"`nmodel_reasoning_effort = `"low`"`n[other]`nmodel = `"keep`""
[IO.File]::WriteAllText($sample,$initial)
$updated=Build 0 $initial 'demo2' 'high'
SaveConfig $sample $initial $updated
if(!$updated.Contains('model = "keep"') -or !$updated.Contains('model_reasoning_effort = "high"')){throw 'bad edit'}
$conflict=$false
try{SaveConfig $sample $initial $updated}catch{$conflict=$true}
if(!$conflict){throw 'concurrent edit not detected'}
'WRITE PASS'
