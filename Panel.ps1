param([switch]$Test)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
function UpdateConfig($raw,$cod,$model,$eff){
 if($cod){
  $parts=$raw -split '(?m)(?=^[ \t]*\[)',2
  $head=$parts[0]
  foreach($key in 'model','model_reasoning_effort'){
   $rx='(?m)^([ \t]*'+$key+'\s*=\s*)"[^"\r\n]*"'
   if($head -notmatch $rx){throw "未找到可安全修改的模型或强度字段"}
   $v=if($key -eq 'model'){$model}else{$eff}
   $head=$head -replace $rx,('${1}"'+$v+'"')
  }
  return $head+$parts[1]
 }
 $obj=$raw|ConvertFrom-Json
 $obj.env.ANTHROPIC_MODEL=$model
 if($obj.model){$obj.model=$model}
 if($eff -ne '保持原设置'){
  $obj|Add-Member -Force NoteProperty effortLevel $eff
  if($obj.env.ANTHROPIC_EFFORT_LEVEL){$obj.env.ANTHROPIC_EFFORT_LEVEL=$eff}
 }
 return ($obj|ConvertTo-Json -Depth 100)
}
function VerifyWrite($file,$original,$expected,$backup){
 if(![string]::Equals([IO.File]::ReadAllText($file),$expected,[StringComparison]::Ordinal)){throw '保存后回读不一致，请刷新模型检查配置。'}
 if(![string]::Equals([IO.File]::ReadAllText($backup),$original,[StringComparison]::Ordinal)){throw '已写入配置，但备份校验失败。请检查原配置。'}
}
function AgArguments($id,$strength){
 if($id -notmatch '^[a-zA-Z0-9][a-zA-Z0-9 ./_:+()-]{0,99}$'){throw '请选择或输入有效的模型标识'}
 $line='--model "'+$id+'"'
 if($strength -ne '使用模型默认值'){
  if($strength -notin 'none','low','medium','high','xhigh','max'){throw '请重新选择推理强度'}
  $line+=' --effort '+$strength
 }
 return $line
}
function Receipt($label,$modelName,$strength,$launch){
 $win=New-Object Windows.Forms.Form
 $win.Text=if($launch){'会话启动请求'}else{'配置保存结果'}
 $win.ClientSize=New-Object Drawing.Size(490,374)
 $win.StartPosition='CenterParent';$win.FormBorderStyle='FixedDialog'
 $win.MaximizeBox=$false;$win.MinimizeBox=$false;$win.BackColor=Col 'FFFFFF'
 $accent=if($launch){'305BD8'}else{'08765B'}
 function LineText($txt,$y,$height,$sz,$color){
  $l=New-Object Windows.Forms.Label
  $l.SetBounds(26,$y,438,$height)
  $l.Text=$txt;$l.ForeColor=Col $color;$l.TextAlign='MiddleCenter'
  $l.Font=New-Object Drawing.Font('Microsoft YaHei UI',$sz)
  $win.Controls.Add($l)
 }
 $head=if($launch){'已请求启动新会话'}else{'保存完毕'}
 $state=if($launch){'仅本次命令行会话使用，不修改默认配置'}else{'已回读配置文件，写入内容和原文件备份均核对一致'}
 $hint=if($launch){'请在新终端查看实际采用的模型与强度。'}else{'重启对应客户端并新建会话后，再核对实际调用。'}
 LineText ($label+'    /    '+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) 17 28 9 '51627E'
 LineText $head 50 52 21 $accent
 LineText $state 102 34 10 $accent
 LineText $modelName 145 58 12 '16213C'
 LineText ('推理强度    '+$strength) 204 37 11 '16213C'
 LineText $hint 248 40 9 '51627E'
 $ok=New-Object Windows.Forms.Button
 $ok.SetBounds(44,301,402,47);$ok.Text='知道了';$ok.Font=$form.Font
 $ok.FlatStyle='Flat';$ok.FlatAppearance.BorderSize=0;$ok.BackColor=Col $accent
 $ok.ForeColor=Col 'FFFFFF';$ok.DialogResult='OK'
 $win.Controls.Add($ok);$win.AcceptButton=$ok;$win.CancelButton=$ok

 try{$null=$win.ShowDialog($form)}finally{$win.Dispose()}
}

function SaveConfig($path,$old,$new){
 if([IO.File]::ReadAllText($path) -cne $old){throw '文件已变化，请重新打开面板'}
 $temp=$path+'.'+[guid]::NewGuid()
 [IO.File]::WriteAllText($temp,$new)
 [IO.File]::Replace($temp,$path,$temp+'.bak')
 VerifyWrite $path $old $new ($temp+'.bak')
}
function Build($index,$src,$model,$eff){
 if($model -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]{0,109}$'){throw '请选择或输入有效的模型标识'}
 if($index -lt 2){return UpdateConfig $src ($index -eq 0) $model $eff}
 if($model -notmatch '^deepseek-'){throw '请输入 DeepSeek 模型标识'}
 $clean=$src -replace '(?ms)^# PANEL BEGIN\r?\n.*?^# PANEL END\r?\n?',''
 if($clean -match '(?m)^- id: agent-default-model\s*$'){throw '已有其他工具设置的默认模型，为避免覆盖已停止。'}
 if($clean -match '(?m)^\[\]\s*$'){$clean=$clean -replace '(?m)^\[\]\s*$',''}
 $block=@"
# PANEL BEGIN
- id: agent-default-model
  name: '@deepseek-ai/dsh-agent-default-model'
  config:
    provider: $script:route
    model: $model
$(DshLine $eff)# PANEL END
"@
 return $block+"`r`n"+$clean
}
[Windows.Forms.Application]::EnableVisualStyles()
function Col($hex){[Drawing.ColorTranslator]::FromHtml('#'+$hex)}
$form=New-Object Windows.Forms.Form
if([Windows.Forms.Application]::ExecutablePath -like '*ClawPanel.exe'){$form.Icon=[Drawing.Icon]::ExtractAssociatedIcon([Windows.Forms.Application]::ExecutablePath)}
$form.Text='ClawChat   /   模型管理器     4.0 Beta'
$form.ClientSize=New-Object Drawing.Size(762,474)
$form.StartPosition='CenterScreen'
$form.Font=New-Object Drawing.Font('Microsoft YaHei UI',10)
$form.FormBorderStyle='FixedDialog'
$form.MaximizeBox=$false
$form.BackColor=Col 'F3F5FA'
function Box($type,$caption,$x,$y,$w,$h,$bg='FFFFFF',$fg='172540',$size=10){
 $u=New-Object ("Windows.Forms."+$type)
 $u.SetBounds($x,$y,$w,$h)
 $u.BackColor=Col $bg
 $u.ForeColor=Col $fg
 $u.Font=New-Object Drawing.Font('Microsoft YaHei UI',$size)
 if($type -eq 'Label'){$u.TextAlign='MiddleLeft'}
 if($type -eq 'Button'){
  $u.FlatStyle='Flat';$u.FlatAppearance.BorderSize=0;$u.Cursor='Hand'
 }
 if($type -eq 'ComboBox'){$u.DropDownStyle='DropDownList';$u.FlatStyle='Flat'}
 $u.Text=$caption
 $form.Controls.Add($u);$u.BringToFront()
 return $u
}
$nav='16213C'
$form.add_Paint({$brush=New-Object Drawing.SolidBrush((Col $nav));$_.Graphics.FillRectangle($brush,0,0,206,474);$brush.Dispose();$_.Graphics.FillRectangle([Drawing.Brushes]::White,235,88,496,215)})
$null=Box Label 'ClawChat' 23 20 172 43 $nav 'FFFFFF' 20
$null=Box Label '模型管理器  ·  中文版' 26 63 167 25 $nav 'A6BADF' 9
$names='Codex','Claude Code','DeepSeek','Antigravity'
$colors='146C65','B7502D','305BD8','245875'
$tabs=foreach($i in 0..3){
 $b=Box Button ('    '+$names[$i]) 13 (119+58*$i) 180 48 $nav 'D9E2F7' 11
 $b.TextAlign='MiddleLeft';$b.Tag=$i
 $b.add_Click({LoadBackend ([int]$this.Tag)})
 $b
}
$null=Box Label '本机配置   ·   自动备份' 23 410 180 32 $nav '9DB3DD' 9
$title=Box Label '' 235 21 336 49 'F3F5FA' '172540' 19
$badge=Box Label '' 570 32 160 30 'E4EAF7' '305BD8' 9
$badge.TextAlign='MiddleCenter'

$null=Box Label '选择模型' 257 101 189 30
$m=Box ComboBox '' 257 137 449 32 'F1F4FA' '142340' 11
$null=Box Label '推理强度' 257 180 190 28
$e=Box ComboBox '' 257 214 449 32 'F1F4FA' '142340' 11
$current=Box Label '' 257 254 454 41 'FFFFFF' '526684' 9
$note=Box Label '' 237 310 494 78 'F3F5FA' '51627E' 10
$reload=Box Button '刷新模型' 235 400 128 47
$reload.add_Click({LoadBackend $script:idx $true})
$save=Box Button '备份并保存' 379 400 352 47 '305BD8' 'FFFFFF' 11
$cn=@{none='关闭';minimal='最低';low='低';medium='中等';high='高';xhigh='极高';max='最大';ultra='超强';persistent='持续推理';auto='自动'}
function Zh($v){
 if(!$v){return ''}
 if($cn.ContainsKey($v)){return $cn[$v]}
 return $v
}
function EffortCode {
 if($script:idx -eq 2 -and $e.Text -eq '关闭'){return 'off'}
 foreach($key in $cn.Keys){if($cn[$key] -eq $e.Text){return $key}}
 return $e.Text
}
function Levels {
 $e.Items.Clear()
 $e.Enabled=$script:idx -lt 2
 if($script:idx -eq 0){
  $entry=$script:catalog|Where-Object slug -eq $m.Text
  foreach($l in $entry.supported_reasoning_levels.effort){if($l){$null=$e.Items.Add((Zh $l))}}
  $e.SelectedItem=(Zh $script:level)
  if($e.SelectedIndex -lt 0){$e.SelectedItem=(Zh $entry.default_reasoning_level)}
 }elseif($script:idx -eq 1){
  $e.Items.AddRange(@('保持原设置','低','中等','高','极高','最大'));$e.SelectedIndex=0
 }elseif($script:idx -eq 3){
  $e.Enabled=$true
  $e.Items.AddRange(@('使用模型默认值','关闭','低','中等','高','极高','最大'))
  $e.SelectedIndex=0
 }else{DshLevels}
}
$source=Box Label '' 440 100 265 31 'FFFFFF' '526684' 9
$source.TextAlign='MiddleRight'
$agy="$HOME\AppData\Local\agy\bin\agy.exe"
if(![IO.File]::Exists($agy)){
 $cli=Get-Command agy.exe -CommandType Application -ErrorAction SilentlyContinue|Select-Object -First 1
 if($cli){$agy=$cli.Source}
}
$timer=New-Object Windows.Forms.Timer
$timer.Interval=250
function StopQuery {
 $timer.Stop()
 if($script:proc){
  try{if(!$script:proc.HasExited){$script:proc.Kill()}}catch{}
  $script:proc.Dispose()
  $script:proc=$null
 }
}
$form.add_FormClosed({StopQuery})
function ParseModels($txt){
 $plain=$txt -replace "\x1b\[[0-9;?]*[a-zA-Z]",''
 foreach($line in ($plain -split '\r?\n')){
  $v=($line.Trim() -replace '^[*•>│|✓\s-]+','' -replace '\s+\((default|current|active)\)$','').Trim()
  if($v -match '^(?i:gemini|claude|gpt|deepseek|gemma|qwen|sonnet|opus|flash|auto|antigravity|google/|anthropic/)[\w .:/()+-]{0,90}$'){ $v.Trim() }
  elseif($v -match '^((?:gemini|claude|gpt|deepseek|gemma|qwen|antigravity)[\w./:-]+)\s+'){ $Matches[1] }
 }
}
$cacheFile=Join-Path $env:LOCALAPPDATA 'ClawChatModelPanel\antigravity.json'
$state=@{models=@();choice='';strength='';stamp=''}
$attempted=$false
try{
 if([IO.File]::Exists($cacheFile)){
  $disk=[IO.File]::ReadAllText($cacheFile)|ConvertFrom-Json
  $state.models=@($disk.models|Where-Object {$_ -is [string] -and $_ -match '^[a-zA-Z0-9][a-zA-Z0-9 ./_:+()-]{0,99}$'}|Select-Object -First 500)
  $state.choice=[string]$disk.choice
  $state.strength=[string]$disk.strength
  $state.stamp=[string]$disk.stamp
 }
}catch{}
function StoreAgy {
 try{
  $null=[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($cacheFile))
  $tmp=$cacheFile+'.'+[guid]::NewGuid()
  [IO.File]::WriteAllText($tmp,($state|ConvertTo-Json -Compress))
  if([IO.File]::Exists($cacheFile)){[IO.File]::Replace($tmp,$cacheFile,[NullString]::Value)}else{[IO.File]::Move($tmp,$cacheFile)}
 }catch{$source.Text='仅本次运行缓存'}
}
function RememberAgy {
 if($script:idx -ne 3 -or !$m.Enabled){return}
 if($m.Text -match '^[a-zA-Z0-9][a-zA-Z0-9 ./_:+()-]{0,99}$'){
  $state.choice=$m.Text
  $state.strength=$e.Text
  StoreAgy
 }
}
function ShowAgy {
 $m.Items.Clear()
 foreach($v in $state.models){$null=$m.Items.Add($v)}
 if($state.choice -and ($m.Items.Contains($state.choice) -or !$m.Items.Count)){$m.Text=$state.choice}
 elseif($m.Items.Count){$m.SelectedIndex=0}
 Levels
 if($e.Items.Contains($state.strength)){$e.SelectedItem=$state.strength}
 $m.Enabled=$true;$save.Enabled=$true
 $save.Text='用所选模型启动新会话'
 $badge.Text='本地缓存'
 $source.Text='上次更新  '+$state.stamp
 $current.Text="已缓存 $($m.Items.Count) 个模型。切换账号后请手动刷新。"
 $note.Text='仅启动独立的反重力命令行会话。强度支持情况取决于模型，不修改 ClawChat 会话。'
 if(!$m.Items.Count){$badge.Text='尚无缓存';$source.Text='手动输入或刷新模型';$current.Text='请检查登录后点击刷新模型。'}
}
$form.add_FormClosing({RememberAgy})

function QueryAgy {
 $script:attempted=$true
 $badge.Text='正在查询账号'
 $source.Text='来源：本机 agy models'
 $save.Text='用所选模型启动新会话'
 $current.Text='正在获取模型列表，最多等待 20 秒…'
 $note.Text='强度仅用于新开的反重力命令行会话，具体档位取决于模型。若模型名已含强度，请保留默认值。不修改 ClawChat 会话。'
 $m.DropDownStyle='DropDown'
 $m.Enabled=$false
 Levels
 try{
  $script:proc=New-Object Diagnostics.Process
  $si=$script:proc.StartInfo
  $si.FileName=$agy;$si.Arguments='models';$si.UseShellExecute=$false
  $si.CreateNoWindow=$true;$si.RedirectStandardOutput=$true;$si.RedirectStandardError=$true
  $si.StandardOutputEncoding=[Text.Encoding]::UTF8
  $null=$script:proc.Start()
  $script:outTask=$script:proc.StandardOutput.ReadToEndAsync()
  $script:errTask=$script:proc.StandardError.ReadToEndAsync()
  $script:started=[datetime]::UtcNow
  $timer.Start()
 }catch{StopQuery;ShowAgy;$badge.Text='启动失败';$current.Text='未能启动反重力命令行，请检查安装路径。';$m.Enabled=$true}
}
$timer.add_Tick({
 $p=$script:proc
 if(!$p){return}
 $expired=([datetime]::UtcNow-$script:started).TotalSeconds -gt 20
 $done=$p.HasExited -and $script:outTask.IsCompleted -and $script:errTask.IsCompleted
 if(!$expired -and !$done){return}
 $timer.Stop()
 try{
  $badge.Text='未获取列表'
  $current.Text='查询超时，请检查网络和登录状态后刷新。'
  if($done){
   $outputText=$script:outTask.Result
   $errors=$script:errTask.Result
   $list=@(ParseModels $outputText|Select-Object -Unique)
   if($p.ExitCode -eq 0 -and $list.Count){
    $state.models=$list
    $state.stamp=Get-Date -Format 'yyyy-MM-dd HH:mm'
    ShowAgy
    StoreAgy
    $badge.Text='查询成功'
    $current.Text="查询到 $($list.Count) 个候选模型。未检测当前会话模型。"
   }elseif(($errors+$outputText) -match 'not logged|unauthenticated|sign in|login required'){
    $current.Text='未检测到登录状态。请在终端运行 agy login 后刷新。'
   }else{$current.Text='未识别到模型。请在终端检查 agy models 的输出。'}
  }
 }finally{
  StopQuery;$m.Enabled=$true;$save.Enabled=$true
  if($badge.Text -ne '查询成功'){
   $reason=$current.Text;ShowAgy;$current.Text=$reason
   if($state.models.Count){$badge.Text='已保留旧缓存'}
  }
 }
})
function DshList($data){
 $provider='';$models=$false
 foreach($line in ($data -split '\r?\n')){
  if($line -match '^      ([\w.-]+):\s*$'){$provider=$Matches[1];$models=$false}
  elseif($line -match '^        models:\s*$'){$models=$true}
  elseif($line -match '^ {0,8}\S'){$models=$false}
  elseif($models -and $provider -and $line -match '^\s+(?:- )?id:\s*["'']?(deepseek-[\w.-]+)["'']?\s*$'){
   [pscustomobject]@{provider=$provider;model=$Matches[1]}
  }
 }
}
function DshDefault($data){
 $section=[regex]::Match($data,'(?ms)^- id: agent-default-model\s*?$.*?(?=^- |\z)').Value
 $pr=[regex]::Match($section,'(?m)^    provider: ([\w.-]+)').Groups[1].Value
 $mo=[regex]::Match($section,'(?m)^    model: ([\w.-]+)').Groups[1].Value
 if($mo){"$pr / $mo"}
}
function ReadDshEffort($src){
 $part=[regex]::Match($src,'(?ms)^- id: agent-default-model\s*?$.*?(?=^- |\z)').Value
 return [regex]::Match($part,'(?m)^    reasoningEffort: ([\w-]+)').Groups[1].Value
}
function DshLevels {
 $e.Items.Clear()
 $e.Enabled=$true
 $e.Items.AddRange(@('使用模型默认值','关闭','低','高','最大'))
 $e.SelectedIndex=0
 if(!$script:ds){return}
 $item=$script:ds[$m.Text]
 if(!$item){return}
 $src=if($item[2] -eq '桌面端'){$script:deskRaw}else{$script:raw}
 if((DshDefault $src) -eq ($item[0]+' / '+$item[1])){
  $val=ReadDshEffort $src
  if($val -eq 'off'){$e.SelectedIndex=1}elseif($val -and $e.Items.Contains((Zh $val))){$e.SelectedItem=(Zh $val)}
 }
}
function DshLine($eff){
 if($eff -in '','使用模型默认值'){return ''}
 if($eff -notin 'off','low','high','max'){throw '该强度不适用于 DeepSeek。'}
 return "    reasoningEffort: $eff`r`n"
}
function DeskBuild($src,$provider,$model,$eff){
 if((DshDefault $src) -ne "$provider / $model"){throw '仅支持调整桌面端当前默认模型。'}
 $newline=if($src.Contains("`r`n")){"`r`n"}else{"`n"}
 $p=[regex]::Escape($provider);$id=[regex]::Escape($model)
 $rx=[regex]("(?ms)^      "+$p+":\r?\n.*?(?=^\S|^ {1,6}\S|\z)")
 $hits=$rx.Matches($src)
 if($hits.Count -ne 1){throw '无法唯一定位桌面端服务商。'}
 $section=$hits[0].Value
 $bare="(?m)^          - id: "+$id+"[ \t]*(?=\r?$)"
 if($section -notmatch $bare -or $section -notmatch '(?m)^        api: openai-completions\s*$' -or ([regex]::Matches($section,'(?m)^          - id:')).Count -ne 1){throw '不支持自动调整该线路格式，请在 Harness 中配置。'}
 $map="            reasoningEfforts:${newline}              off: null${newline}              low: low${newline}              high: high${newline}              max: max"
 $compat="        compat:${newline}          thinkingFormat: deepseek"
 $edit=$section
 if($eff -notin '','使用模型默认值'){
  if($section -notmatch '(?m)^        compat:'){
   $edit=$edit.Replace('        models:',"$compat${newline}        models:")
  }elseif($section -notmatch '(?m)^          thinkingFormat: deepseek\s*$'){throw '服务商已有其他兼容设置，已停止覆盖。'}
  if($section -notmatch '(?m)^            reasoningEfforts:'){
   $edit=[regex]::Replace($edit,$bare,('$0'+$newline+$map))
  }elseif($section -notmatch ("(?m)^              "+$eff+":")){throw '该服务商未声明所选档位，原设置已保留。'}
 }
 $result=$src.Substring(0,$hits[0].Index)+$edit+$src.Substring($hits[0].Index+$section.Length)
 $part=[regex]::Match($result,'(?ms)^- id: agent-default-model\s*?$.*?(?=^- |\z)')
 $body=$part.Value -replace '(?m)^    reasoningEffort: [\w-]+[ \t]*\r?\n?',''
 if($body -match '(?m)^    reasoningEffort:'){throw '原有推理设置格式不兼容。'}
 $line=(DshLine $eff).TrimEnd()
 if($line){$body=[regex]::Replace($body,("(?m)^    model: "+$id+"(?=\r?$)"),('$0'+$newline+$line))}
 $result=$result.Substring(0,$part.Index)+$body+$result.Substring($part.Index+$part.Length)
 if((ReadDshEffort $result) -ne ($line -replace '^    reasoningEffort: ','')){throw '未能验证推理强度。'}
 return $result
}

function SetDsh {
 $script:ds=@{}
 $desktopPath="$HOME\.dsh\profiles\desktop\cordis.patch.yml"
 $desktopData=if([IO.File]::Exists($desktopPath)){[IO.File]::ReadAllText($desktopPath)}else{''}
 $script:deskRaw=$desktopData
 $script:deskPath=$desktopPath
 $deskDefault=DshDefault $desktopData
 $active=DshDefault $script:raw
 $data=$script:raw
 foreach($file in 'cordis.clawchat-models.yml','cordis.clawchat-models-acp.yml'){
  $f=Join-Path (Split-Path $script:path) $file
  if([IO.File]::Exists($f)){$data+="`n"+[IO.File]::ReadAllText($f)}
 }
 foreach($scope in 'ClawChat','桌面端'){
  $src=if($scope -eq 'ClawChat'){$data}else{$desktopData}
  foreach($row in (DshList $src)){
   $key="$scope · $($row.provider) / $($row.model)"
   if(!$script:ds.ContainsKey($key)){
    $script:ds[$key]=@($row.provider,$row.model,$scope)
    $null=$m.Items.Add($key)
   }
  }
 }
 foreach($v in 'deepseek-flash','deepseek-v4-pro','deepseek-v4.1-flash'){
  $key="官方预设 · $v"
  $script:ds[$key]=@('deepseek-official',$v,'官方预设')
  $null=$m.Items.Add($key)
 }
 $source.Text='本机配置与官方接口候选项'
 $current.Text='ClawChat 默认：'+$(if($active){$active}else{'未指定'})+"`r`n桌面端默认："+$(if($deskDefault){$deskDefault}else{'未指定'})
 $key=if($active -match '^deepseek-official / (.+)$'){"官方预设 · "+$Matches[1]}else{"ClawChat · $active"}
 if($m.Items.Contains($key)){$m.SelectedItem=$key}else{$m.SelectedIndex=0}
 Levels
 DshStatus
}
function DshStatus {
 DshLevels
 $save.Text='备份并保存到 ClawChat'
 $x=$script:ds[$m.Text]
 $save.Enabled=$false
 if(!$x){$note.Text='输入 deepseek- 开头的模型标识将使用官方线路。';$save.Enabled=$m.Text -match '^deepseek-[\w.-]+$';return}
 if($x[2] -eq '桌面端'){
  $badge.Text='桌面端 · 独立配置'
  $save.Text='备份并保存到桌面端'
  $save.Enabled=(DshDefault $script:deskRaw) -eq ($x[0]+' / '+$x[1])
  $note.Text='仅调整桌面端当前默认模型，不影响 ClawChat。首次指定强度将补充 DeepSeek 兼容设置和档位映射。第三方接口可能忽略参数。'
 }else{
  $badge.Text='ClawChat 专用配置'
  $note.Text=if($x[2] -eq '官方预设'){'预设未验证，需要在 Harness 配置官方密钥。完全退出 ClawChat 后刷新并保存。'}else{'从 ClawChat 本地配置读取，未测试连接。完全退出 ClawChat 后刷新并保存。'}
  $save.Enabled=$true
 }
}

function LoadBackend($n,$force=$false){
 RememberAgy
 StopQuery
 $m.Enabled=$true
 $save.Text='备份并保存'
 $source.Text=@('来源：本机模型缓存','来源：用户配置','本机配置','账号查询')[$n]

 $script:idx=$n
 foreach($t in $tabs){$t.BackColor=Col $nav}
 $tabs[$n].BackColor=Col $colors[$n]
 $title.Text=$names[$n]
 $badge.Text=@('Codex  ·  用户默认','Claude  ·  用户默认','ClawChat 专用配置','反重力命令行')[$n]
 $badge.ForeColor=Col $colors[$n];$save.BackColor=Col $colors[$n]
 $save.Enabled=$false;$current.Text='';$m.Items.Clear();$m.Text='';$e.Items.Clear()
 $m.DropDownStyle=if($n -ge 2){'DropDown'}else{'DropDownList'}
 if($n -eq 3){
  if($force -or (!$state.models.Count -and !$script:attempted)){QueryAgy}else{ShowAgy}
  return
 }
 $script:path=Join-Path $HOME @('.codex\config.toml','.claude\settings.json','.dsh\profiles\clawchat\cordis.patch.yml')[$n]
 try{
  $script:raw=[IO.File]::ReadAllText($script:path)
  $script:level='';$sel=''
  switch($n){
   0 {
    $script:catalog=([IO.File]::ReadAllText("$HOME\.codex\models_cache.json")|ConvertFrom-Json).models
    foreach($entry in $script:catalog){if($entry.slug -and $entry.visibility -ne 'hide'){$null=$m.Items.Add($entry.slug)}}
    $sel=[regex]::Match($script:raw,'(?m)^model\s*=\s*"([^"]+)"').Groups[1].Value
    $script:level=[regex]::Match($script:raw,'(?m)^model_reasoning_effort\s*=\s*"([^"]+)"').Groups[1].Value
    $note.Text='模型与强度来自本机 Codex 缓存。修改会影响共用配置的程序。保存后请重启 ClawChat。'
   }
   1 {
    $j=$script:raw|ConvertFrom-Json
    $sel=$j.env.ANTHROPIC_MODEL;$script:level=$j.effortLevel
    foreach($v in $j.env.PSObject.Properties){if($v.Name -match '^ANTHROPIC_(DEFAULT_\w+_)?MODEL$' -and $v.Value -and !$m.Items.Contains($v.Value)){$null=$m.Items.Add($v.Value)}}
    $note.Text='模型来自 Claude Code 用户配置。强度为候选值，服务商可能不支持。保存后请重启智能体。'
   }
   2 {
    SetDsh
    return
   }
  }
  $current.Text='已配置    '+$(if($sel){(Zh $sel)+'    '+(Zh $script:level)}else{'使用客户端默认值'})
  if($sel){$m.Text=$sel}else{$m.SelectedIndex=0}
  Levels
  $save.Enabled=$true
 }catch{$note.Text='未能读取该客户端配置。请先安装并完成初始化。'}
}
$m.add_SelectedIndexChanged({$last=$e.Text;Levels;if($script:idx -eq 3 -and $e.Items.Contains($last)){$e.SelectedItem=$last};if($script:idx -eq 2 -and $script:ds){DshStatus}})
$m.add_TextChanged({if($script:idx -eq 2 -and $script:ds){DshStatus}})
$save.add_Click({
 try{
  $n=$script:idx
  $chosen=$m.Text.Trim()
  if($n -eq 3){
   RememberAgy
   $cmdline=AgArguments $chosen (EffortCode)
   Start-Process -FilePath $agy -ArgumentList $cmdline -WorkingDirectory $HOME -ErrorAction Stop
   Receipt $names[$n] $chosen $e.Text $true
   return
  }
  $script:route='deepseek-official'
  if($n -eq 2 -and $script:ds.ContainsKey($chosen)){
   $row=$script:ds[$chosen]
   if($row[2] -eq '桌面端'){
    $eff=EffortCode
    $updated=DeskBuild $script:deskRaw $row[0] $row[1] $eff
    if([Windows.Forms.MessageBox]::Show($form,("仅修改 DeepSeek 桌面端 "+$row[0]+" / "+$row[1]+"，强度为「"+$e.Text+"」。指定强度时会补充缺失的兼容设置与档位映射。确认保存吗？"),'桌面端配置','YesNo') -ne 'Yes'){return}
    SaveConfig $script:deskPath $script:deskRaw $updated
    Receipt 'DeepSeek 桌面端' ($row[0]+' / '+$row[1]) $e.Text $false
    LoadBackend 2
    $m.SelectedItem=$chosen
    return
   }
   $script:route=$row[0];$chosen=$row[1]
  }
  if(!$e.Text){throw '请先选择推理强度'}
  if($n -eq 2 -and ($script:raw -match '# >>> clawchat managed' -or (Get-Process ClawChat -ErrorAction SilentlyContinue))){throw '请完全退出 ClawChat，再点击「刷新模型」后保存，避免备份临时连接信息。'}
  $new=Build $n $script:raw $chosen (EffortCode)
  if([Windows.Forms.MessageBox]::Show($form,("将 "+$names[$n]+" 默认模型设置为 "+$(if($n -eq 2){$script:route+" / "+$chosen}else{Zh $m.Text})+"，推理强度为「"+$e.Text+"」？共用此配置的会话可能受影响。"),'确认保存','YesNo') -ne 'Yes'){return}
  $savedModel=if($n -eq 2){$script:route+' / '+$chosen}else{$chosen}
  $savedEffort=$e.Text
  SaveConfig $script:path $script:raw $new
  Receipt $names[$n] $savedModel $savedEffort $false
  LoadBackend $n
  $note.Text='已备份并保存。请重启对应客户端并开启新会话。实际调用以会话记录为准。'
 }catch{$null=[Windows.Forms.MessageBox]::Show($_.Exception.Message)}
})
LoadBackend 0
$null=$form.ShowDialog()

