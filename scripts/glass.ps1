# Windows PowerShell 5.1+ | Read-only by default
[CmdletBinding()]
param([ValidateSet('Scan','Apply','Verify','Repair','Restore')]$Mode='Scan',
 [string]$Parts='apps,pins,docs,archives,system,special,cursors,wallpaper',
 [ValidateSet('A','B','C','D','E')]$Paper='E',[switch]$Details,[switch]$PersonalOnly,[switch]$NoLoginRepair,[switch]$AtLogin)
$ErrorActionPreference='Stop'
$partsList=$Parts -split ','
$deep=@($partsList|Where-Object {$_ -in 'folders','arrows'}).Count -gt 0
foreach($part in $partsList){if($part -notin 'apps','pins','docs','archives','system','special','cursors','wallpaper','folders','arrows'){throw "Unknown module $part"}}
if($deep -and ($partsList|Where-Object {$_ -notin 'folders','arrows'})){throw 'Run folders/arrows separately.'}
if($deep -and $Mode -notin 'Scan','Verify' -and !([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')){throw 'Machine change requires administrator rights.'}
$root=if($deep){Join-Path $env:ProgramFiles 'LiquidGlassTheme'}else{Join-Path $env:LOCALAPPDATA 'LiquidGlassTheme'}
$source=Join-Path (Split-Path $PSScriptRoot) assets
$dest=Join-Path $root 'v1'
$db=Join-Path $root 'state.xml'
$hive=if($deep){[Microsoft.Win32.Registry]::LocalMachine}else{[Microsoft.Win32.Registry]::CurrentUser}
if($AtLogin -and ($deep -or $Mode -ne 'Repair')){throw 'Invalid maintenance scope'}
$lock=$null
if($Mode -in 'Apply','Repair','Restore'){
 New-Item -ItemType Directory -Force -Path $root|Out-Null
 $lock=[IO.File]::Open("$root\operation.lock",'OpenOrCreate','ReadWrite','None')
}
try{
$state=@{}
if(Test-Path -LiteralPath $db){$state=Import-Clixml -LiteralPath $db}
$missing=@{}
function Missing($part,$reason){
 $missing[$part]++
 if($Details){Write-Output "REVIEW $part $reason"}
}
$plan=@{}
function Add-Entry($module,$key,$name,$file,$suffix=',0'){
 if($module -notin $partsList){return}
 $id="$module|$key|$name"
 $plan[$id]=@{Module=$module;Key=$key;Name=$name;File=$file;Value=(Join-Path $dest $file)+$suffix}
}
$explorer='Software\Microsoft\Windows\CurrentVersion\Explorer'
if($deep){
 foreach($n in '3','4'){Add-Entry folders "$explorer\Shell Icons" $n 'folders\Folder_A_V1.ico'}
 Add-Entry arrows "$explorer\Shell Icons" 29 'overlays\Blank.ico'
}else{
 $pc="$explorer\CLSID\{20D04FE0-3AEA-1069-A2D8-08002B30309D}\DefaultIcon"
 $bin="$explorer\CLSID\{645FF040-5081-101B-9F08-00AA002F954E}\DefaultIcon"
 # Special shell entries can ignore the generic 3/4 folder icons.
 foreach($guid in '{59031a47-3f72-44a7-89c5-5595fe6b30ee}','{031E4825-7B94-4dc3-B131-E946B44C8DD5}'){
  Add-Entry special "$explorer\CLSID\$guid\DefaultIcon" '' 'folders\Folder_A_V1.ico'
 }
 Add-Entry system $pc '' 'system\This PC.ico'
 Add-Entry system $bin empty 'system\Bin Empty.ico'
 Add-Entry system $bin full 'system\Bin Full.ico'
 Add-Entry system $bin '' 'system\Bin Empty.ico'
 Add-Entry wallpaper 'Control Panel\Desktop' Wallpaper "wallpapers\$Paper.png" ''
 if('cursors' -in $partsList){Get-ChildItem "$source\cursors\V8" -File|Where-Object Extension -In '.ani','.cur'|ForEach-Object {Add-Entry cursors 'Control Panel\Cursors' $_.BaseName "cursors\V8\$($_.Name)" ''}}
 $types=@{Word='wps wpt doc docx docm dot dotm dotx';PPT='dps dpt ppt pptx pptm pps ppsx ppsm pot potm potx';Excel='et ett xls xlsx xlsm xlsb xlt xltx';PDF='pdf';Image='png jpg jpeg heic tif tiff webp bmp gif avif';Zip='zip rar 7z'}
 $seen=@{}
 foreach($kind in $types.Keys){
  $module=if($kind -eq 'Zip'){'archives'}else{'docs'}
  foreach($ext in $types[$kind].Split(' ')){
   $cls=[Microsoft.Win32.Registry]::GetValue("HKEY_CURRENT_USER\$explorer\FileExts\.$ext\UserChoice",'ProgId',$null)
   if(!$cls){$cls=[Microsoft.Win32.Registry]::GetValue("HKEY_CLASSES_ROOT\.$ext",'',$null)}
   if(!$cls){continue}
   if($cls -notmatch '^(WPS\.|WPP\.|ET\.|KWPS\.|Word\.|Excel\.|PowerPoint\.|AcroExch\.|AppX|CompressedFolder$|WinRAR|7-Zip\.|Windows\.|jpegfile$|pngfile$|MSEdgePDF$)[\w.+-]*$'){if($module -in $partsList){Missing $module ".$ext : unsupported association"};continue}
   if($seen[$cls] -and $seen[$cls] -ne $kind){
    foreach($group in 'docs','archives'){
     if($group -in $partsList){$plan.Remove("$group|Software\Classes\$cls\DefaultIcon|");Missing $group ".$ext : shared class $cls"}
    }
    $seen[$cls]='conflict'
    continue
   }
   $seen[$cls]=$kind
   $file=if($kind -eq 'Zip'){'archives\Zip.ico'}else{"documents\$kind.ico"}
   Add-Entry $module "Software\Classes\$cls\DefaultIcon" '' $file
  }
 }
 if(('apps' -in $partsList) -or ('pins' -in $partsList)){
  $ws=New-Object -ComObject WScript.Shell
  $aliases=@{'微信'='WeChat';'Weixin'='WeChat';'钉钉'='DingTalk';'Google Chrome'='Chrome';'Microsoft Edge'='Edge';'腾讯会议'='Meeting';'Microsoft Teams'='Teams';'便笺'='StickyNotes';'便签'='StickyNotes';'电脑管家'='PCManager';'设置'='Settings';'应用商店'='App Store';'阿米巴日报'='Daily Report';'WPS Office'='WPS';'Microsoft Store'='App Store';'Microsoft PC Manager'='PCManager';'Sticky Notes'='StickyNotes';'此电脑'='This PC';'文件资源管理器'='Folder_A_V1';'File Explorer'='Folder_A_V1'}
  $targets=@{'msedge.exe'='Edge';'chrome.exe'='Chrome';'wechat.exe'='WeChat';'weixin.exe'='WeChat';'dingtalk.exe'='DingTalk';'ChatGPT.exe'='ChatGPT';'WhatsApp.exe'='WhatsApp';'wps.exe'='WPS';'Teams.exe'='Teams';'ms-teams.exe'='Teams';'WorkBuddy.exe'='WorkBuddy';'wemeetapp.exe'='Meeting'}
  $locations=@{}
  if('apps' -in $partsList){
   $locations[[Environment]::GetFolderPath('DesktopDirectory')]='apps'
   if(!$PersonalOnly){$locations[[Environment]::GetFolderPath('CommonDesktopDirectory')]='apps'}
  }
  if('pins' -in $partsList){$locations["$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"]='pins'}
  foreach($dir in $locations.Keys){
   $module=$locations[$dir]
   if(!$dir -or !(Test-Path -LiteralPath $dir -PathType Container)){Missing $module 'Directory unavailable';continue}
   try{$entries=Get-ChildItem -LiteralPath $dir -File}catch{Missing $module 'Directory unreadable';continue}
   foreach($link in $entries){
    if($link.Extension -in '.url','.appref-ms','.exe'){Missing $module "$($link.Name) : inspect manually";continue}
    if($link.Extension -ne '.lnk'){continue}
    if($link.Attributes -band [IO.FileAttributes]::ReparsePoint){Missing $module "$($link.Name) : redirected";continue}
    try{
     $ln=$ws.CreateShortcut($link.FullName)
     $exe=[IO.Path]::GetFileName($ln.TargetPath)
     $label=$link.BaseName -replace ' (?:- 快捷方式|- Shortcut|\(\d+\))$',''
     if($aliases[$label]){$label=$aliases[$label]}
     $custom="approved\$($link.BaseName).ico"
     if(Test-Path -LiteralPath "$root\$custom" -PathType Leaf){Add-Entry $module $link.FullName '' $custom;continue}
     if($ln.Arguments -match '(--app(-id)?=|https?://)' -and $exe -in 'msedge.exe','chrome.exe'){Missing $module "$($link.Name) : web app";continue}
     if($exe -and $targets[$exe]){$label=$targets[$exe]}
     $file=switch($label){
      'This PC' {'system\This PC.ico'}
      'Folder_A_V1' {'folders\Folder_A_V1.ico'}
      default {"applications\$label.ico"}
     }
     if(Test-Path -LiteralPath "$source\$file" -PathType Leaf){Add-Entry $module $link.FullName '' $file}
     else{Missing $module "$($link.Name) : no match"}
    }catch{Missing $module "$($link.Name) : unreadable"}
   }
  }
 }
}
function Read-Current($e){
 if($e.Module -in 'apps','pins'){
  if(!(Test-Path -LiteralPath $e.Key)){throw 'Shortcut removed'}
  $ln=$ws.CreateShortcut($e.Key)
  if($e.ContainsKey('Target') -and ($ln.TargetPath -ne $e.Target -or $ln.Arguments -ne $e.Args)){throw 'Shortcut target changed'}
  $e.Target=$ln.TargetPath;$e.Args=$ln.Arguments
  return ($ln.IconLocation -replace ', (?=-?\d+$)',',')
 }
 $k=$hive.OpenSubKey($e.Key)
 if(!$k){return}
 try{if($k.GetValueNames() -contains $e.Name){
   $e.Kind=$k.GetValueKind($e.Name)
   if([int]$e.Kind -notin 1,2){throw 'Unsupported value type'}
   return $k.GetValue($e.Name,$null,1)
 }}finally{$k.Close()}
}
function Save-State{
 $tmp="$db.$PID.tmp";$state|Export-Clixml -LiteralPath $tmp
 if(Test-Path -LiteralPath $db){[IO.File]::Replace($tmp,$db,"$db.previous")}else{[IO.File]::Move($tmp,$db)}
}
function Set-Entry($e,$v){
 if($e.Module -in 'apps','pins'){$l=$ws.CreateShortcut($e.Key);$l.IconLocation=[string]$v;$l.Save();return}
 $k=$hive.CreateSubKey($e.Key)
 try{if($null -eq $v){$k.DeleteValue($e.Name,$false)}else{$k.SetValue($e.Name,$v,[Microsoft.Win32.RegistryValueKind]$e.OriginalKind)}}finally{$k.Close()}
}
if($Mode -in 'Restore','Verify','Repair'){
 $available=$plan;$plan=@{}
 foreach($id in $state.Keys){if($state[$id].Module -in $partsList){
  if($PersonalOnly -and $state[$id].Module -eq 'apps' -and (Split-Path $state[$id].Key) -eq [Environment]::GetFolderPath('CommonDesktopDirectory')){continue}
  $plan[$id]=$state[$id]
 }}
}
$unmanaged=0
if($Mode -in 'Verify','Repair'){
 foreach($id in $available.Keys){
  if(!$plan.ContainsKey($id)){$unmanaged++;if($Details){"UNMANAGED $id"}}
 }
}
$stats=@{unmanaged=$unmanaged;review=$missing;match=0;pending=0;changed=0;skipped=0;errors=0}
$counts=@{}
$notify=@{}
foreach($id in @($plan.Keys)){
 try{
  $e=$plan[$id];$m=$e.Module;$counts[$m]++
  $old=$state[$id]
  if($old -and $m -in 'apps','pins'){$e.Target=$old.Target;$e.Args=$old.Args}
  if($Mode -eq 'Repair' -and (!$available[$id] -or ($m -ne 'wallpaper' -and $available[$id].File -ne $e.File))){
   $stats.skipped++;if($Details){"REVIEW $id : moved, changed or no longer selected"};continue
  }
  $current=Read-Current $e
  $path=Join-Path $dest $e.File
  $src=if($e.File -like 'approved\*'){Join-Path $root $e.File}else{Join-Path $source $e.File}
  $intact=$false
  if($Mode -ne 'Restore' -and (Test-Path -LiteralPath $path) -and (Test-Path -LiteralPath $src)){
   $intact=(Get-FileHash -LiteralPath $path).Hash -eq (Get-FileHash -LiteralPath $src).Hash
  }
  if($Details){"$m $($e.File) $($e.Key) $($e.Name)"}
  if($Mode -eq 'Restore'){
   if($current -ne $e.Value -and $current -ne $e.Original){$stats.skipped++;continue}
   if($current -ne $e.Original){Set-Entry $e $e.Original;$notify[$m]=$true;$stats.changed++}
   if((Read-Current $e) -ne $e.Original){throw 'Restore check failed'}
   $state.Remove($id);Save-State;continue
  }
  if($Mode -eq 'Verify' -and (!$available[$id] -or ($m -ne 'wallpaper' -and $available[$id].File -ne $e.File))){$stats.skipped++;continue}
  if($current -eq $e.Value -and $intact){$stats.match++;continue}
  if($Mode -in 'Scan','Verify'){$stats.pending++;if($Details){"PENDING $id"};continue}
  if($Mode -eq 'Repair'){
   if($AtLogin -and $m -in 'apps','pins' -and !$e.Target){$stats.skipped++;continue}
   $reset=$current -eq $e.Value -or $current -eq $e.Original
   if($m -in 'docs','archives' -and $current -match '\\wpsofficeicon\.dll"?,\s*-?\d+$'){$reset=$true}
   if($m -in 'apps','pins' -and $e.Target -and $current -in @('',',0',"$($e.Target),0")){$reset=$true}
   if(!$reset){$stats.skipped++;continue}
  }
  if(!(Test-Path -LiteralPath $src)){throw 'Asset missing'}
  if(!$intact){
   New-Item -ItemType Directory -Force -Path (Split-Path $path)|Out-Null
   Copy-Item -LiteralPath $src -Destination $path -Force
  }
  if($old){$e.Original=$old.Original;$e.OriginalKind=$old.OriginalKind}
  else{$e.Original=$current;$e.OriginalKind=if($e.Kind){[int]$e.Kind}else{1}}
  $state[$id]=$e;Save-State
  Set-Entry $e $e.Value
  $notify[$m]=$true
  if((Read-Current $e) -ne $e.Value){throw 'Readback mismatch'}
  $stats.changed++
 }catch{$stats.errors++;Write-Warning "$m $($e.File) $($_.Exception.Message)"}
}
if($notify.Count){
 if(!('Glass.Shell' -as [type])){
 Add-Type -Namespace Glass -Name Shell -MemberDefinition '
 [System.Runtime.InteropServices.DllImport("shell32.dll")]public static extern void SHChangeNotify(int e,uint f,System.IntPtr a,System.IntPtr b);
 [System.Runtime.InteropServices.DllImport("user32.dll",CharSet=System.Runtime.InteropServices.CharSet.Unicode)]public static extern bool SystemParametersInfo(int action,int n,string arg,int flags);'
 }
 if($notify.wallpaper){
  $wall=$hive.OpenSubKey('Control Panel\Desktop').GetValue('Wallpaper','')
  if(![Glass.Shell]::SystemParametersInfo(20,0,$wall,3)){$stats.errors++;Write-Warning 'Wallpaper pending'}
 }
 if($notify.cursors -and ![Glass.Shell]::SystemParametersInfo(87,0,$null,2)){$stats.errors++;Write-Warning 'Cursor refresh pending'}
 [Glass.Shell]::SHChangeNotify(0x8000000,0,[intptr]::Zero,[intptr]::Zero)
}
$stats.modules=$counts
$managed=@($state.Values|Where-Object {$_.Module -in 'apps','pins','docs','archives','system','special'})
if(!$deep -and !$AtLogin){
 try{
  if($Mode -eq 'Apply' -and !$NoLoginRepair -and $managed.Count -and ($partsList|Where-Object {$_ -in 'apps','pins','docs','archives','system','special'})){
   $stats.login = & "$PSScriptRoot\login.ps1" -Action Install
  }elseif($Mode -eq 'Restore' -and !$managed.Count){
   $stats.login = & "$PSScriptRoot\login.ps1" -Action Remove
  }
 }catch{$stats.errors++;Write-Warning "Login repair: $($_.Exception.Message)"}
}
if($AtLogin){
 # Only report machine-wide drift. A standard user's task never elevates itself.
 $machineDb=Join-Path $env:ProgramFiles 'LiquidGlassTheme\state.xml'
 if(Test-Path -LiteralPath $machineDb){
  $machine=Import-Clixml -LiteralPath $machineDb
  $stats.machineReview=@(foreach($entry in $machine.Values){
   if($entry.Module -in 'folders','arrows' -and $entry.Name -in '3','4','29'){
    $actual=[Microsoft.Win32.Registry]::GetValue("HKEY_LOCAL_MACHINE\$explorer\Shell Icons",$entry.Name,$null)
    $expectedFile=$entry.Value -replace ',0$',''
    if($entry.Value -ne $actual -or !(Test-Path -LiteralPath $expectedFile)){$entry.Name}
   }
  })
 }
 $stats.time=(Get-Date).ToString('o')
 $stats|ConvertTo-Json -Compress|Set-Content -LiteralPath "$root\last-repair.json" -Encoding UTF8
}
$stats|ConvertTo-Json -Compress
if($stats.errors){throw 'Incomplete. Check module warnings.'}
}finally{if($lock){$lock.Dispose()}}
