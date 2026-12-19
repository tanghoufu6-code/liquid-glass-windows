# Windows PowerShell 5.1+ | No services or scheduled tasks
[CmdletBinding()]
param([ValidateSet('Scan','Apply','Verify','Repair','Restore')]$Mode='Scan',
 [string]$Parts='apps,docs,archives,system,cursors,wallpaper',
 [ValidateSet('A','B','C','D','E')]$Paper='E',[switch]$Details)
$ErrorActionPreference='Stop'
$partsList=$Parts -split ','
$deep=@($partsList|Where-Object {$_ -in 'folders','arrows'}).Count -gt 0
foreach($part in $partsList){if($part -notin 'apps','docs','archives','system','cursors','wallpaper','folders','arrows'){throw "Unknown module $part"}}
if($deep -and ($partsList|Where-Object {$_ -notin 'folders','arrows'})){throw 'Run folders/arrows separately.'}
if($deep -and $Mode -notin 'Scan','Verify' -and !([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')){throw 'Machine change requires administrator rights.'}
$root=if($deep){Join-Path $env:ProgramFiles 'LiquidGlassTheme'}else{Join-Path $env:LOCALAPPDATA 'LiquidGlassTheme'}
$source=Join-Path (Split-Path $PSScriptRoot) assets
$dest=Join-Path $root 'v1'
$db=Join-Path $root 'state.xml'
$hive=if($deep){[Microsoft.Win32.Registry]::LocalMachine}else{[Microsoft.Win32.Registry]::CurrentUser}
$state=@{}
if(Test-Path -LiteralPath $db){$state=Import-Clixml -LiteralPath $db}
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
 Add-Entry system $pc '' 'system\This PC.ico'
 Add-Entry system $bin empty 'system\Bin Empty.ico'
 Add-Entry system $bin full 'system\Bin Full.ico'
 Add-Entry system $bin '' 'system\Bin Empty.ico'
 Add-Entry wallpaper 'Control Panel\Desktop' Wallpaper "wallpapers\$Paper.png" ''
 Get-ChildItem "$source\cursors\V8" -File|Where-Object Extension -In '.ani','.cur'|ForEach-Object {Add-Entry cursors 'Control Panel\Cursors' $_.BaseName "cursors\V8\$($_.Name)" ''}
 $types=@{Word='doc docx docm dot dotm dotx';PPT='ppt pptx pptm pps ppsx ppsm pot potm potx';Excel='xls xlsx xlsm xlsb xlt xltx';PDF='pdf';Image='png jpg jpeg heic tif tiff webp';Zip='zip rar 7z'}
 $seen=@{}
 foreach($kind in $types.Keys){
  $module=if($kind -eq 'Zip'){'archives'}else{'docs'}
  if($module -notin $partsList){continue}
  foreach($ext in $types[$kind].Split(' ')){
   $cls=[Microsoft.Win32.Registry]::GetValue("HKEY_CURRENT_USER\$explorer\FileExts\.$ext\UserChoice",'ProgId',$null)
   if(!$cls){$cls=[Microsoft.Win32.Registry]::GetValue("HKEY_CLASSES_ROOT\.$ext",'',$null)}
   if(!$cls -or $cls -notmatch '^(WPS\.|WPP\.|ET\.|KWPS\.|Word\.|Excel\.|PowerPoint\.|AcroExch\.|AppX|CompressedFolder$|WinRAR|7-Zip\.|Windows\.|jpegfile$|pngfile$|MSEdgePDF$)[\w.+-]*$'){continue}
   if($seen[$cls] -and $seen[$cls] -ne $kind){$plan.Remove("$module|Software\Classes\$cls\DefaultIcon|");continue}
   $seen[$cls]=$kind
   $file=if($kind -eq 'Zip'){'archives\Zip.ico'}else{"documents\$kind.ico"}
   Add-Entry $module "Software\Classes\$cls\DefaultIcon" '' $file
  }
 }
 if('apps' -in $partsList){
  $ws=New-Object -ComObject WScript.Shell
  $aliases=@{'微信'='WeChat';'Weixin'='WeChat';'钉钉'='DingTalk';'Google Chrome'='Chrome';'Microsoft Edge'='Edge';'腾讯会议'='Meeting';'Microsoft Teams'='Teams';'便笺'='StickyNotes';'便签'='StickyNotes';'电脑管家'='PCManager';'设置'='Settings';'应用商店'='App Store';'阿米巴日报'='Daily Report';'WPS Office'='WPS'}
  foreach($link in Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('DesktopDirectory')) -Filter '*.lnk' -File){
   $label=$link.BaseName
   if($aliases[$label]){$label=$aliases[$label]}
   if($link.Attributes -band [IO.FileAttributes]::ReparsePoint){continue}
   $custom="approved\$($link.BaseName).ico"
   if(Test-Path -LiteralPath "$root\$custom" -PathType Leaf){Add-Entry apps $link.FullName '' $custom;continue}
   if(Test-Path -LiteralPath "$source\applications\$label.ico"){Add-Entry apps $link.FullName '' "applications\$label.ico"}
  }
 }
}
function Read-Current($e){
 if($e.Module -eq 'apps'){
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
 if($e.Module -eq 'apps'){$l=$ws.CreateShortcut($e.Key);$l.IconLocation=[string]$v;$l.Save();return}
 $k=$hive.CreateSubKey($e.Key)
 try{if($null -eq $v){$k.DeleteValue($e.Name,$false)}else{$k.SetValue($e.Name,$v,[Microsoft.Win32.RegistryValueKind]$e.OriginalKind)}}finally{$k.Close()}
}
if($Mode -in 'Restore','Verify','Repair'){
 $available=$plan;$plan=@{}
 foreach($id in $state.Keys){if($state[$id].Module -in $partsList){$plan[$id]=$state[$id]}}
}
$stats=@{match=0;pending=0;changed=0;skipped=0;errors=0}
$counts=@{}
$notify=@{}
foreach($id in @($plan.Keys)){
 try{
  $e=$plan[$id];$m=$e.Module;$counts[$m]++
  $old=$state[$id]
  if($old -and $m -eq 'apps'){$e.Target=$old.Target;$e.Args=$old.Args}
  $current=Read-Current $e
  $path=Join-Path $dest $e.File
  $src=if($e.File -like 'approved\*'){Join-Path $root $e.File}else{Join-Path $source $e.File}
  $intact=(Test-Path -LiteralPath $path) -and ((Get-FileHash -LiteralPath $path).Hash -eq (Get-FileHash -LiteralPath $src).Hash)
  if($Details){"$m $($e.File) $($e.Key) $($e.Name)"}
  if($Mode -eq 'Restore'){
   if($current -ne $e.Value -and $current -ne $e.Original){$stats.skipped++;continue}
   if($current -ne $e.Original){Set-Entry $e $e.Original;$notify[$m]=$true;$stats.changed++}
   if((Read-Current $e) -ne $e.Original){throw 'Restore check failed'}
   $state.Remove($id);Save-State;continue
  }
  if($current -eq $e.Value -and $intact){$stats.match++;continue}
  if($Mode -in 'Scan','Verify'){$stats.pending++;continue}
  if($Mode -eq 'Repair' -and (!$available[$id] -or ($current -ne $e.Value -and $current -ne $e.Original -and $current -notmatch '\\wpsofficeicon\.dll"?,\s*-?\d+$'))){$stats.skipped++;continue}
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
 Add-Type -Namespace Glass -Name Shell -MemberDefinition '
 [System.Runtime.InteropServices.DllImport("shell32.dll")]public static extern void SHChangeNotify(int e,uint f,System.IntPtr a,System.IntPtr b);
 [System.Runtime.InteropServices.DllImport("user32.dll",CharSet=System.Runtime.InteropServices.CharSet.Unicode)]public static extern bool SystemParametersInfo(int action,int n,string arg,int flags);'
 if($notify.wallpaper){
  $wall=$hive.OpenSubKey('Control Panel\Desktop').GetValue('Wallpaper','')
  if(![Glass.Shell]::SystemParametersInfo(20,0,$wall,3)){$stats.errors++;Write-Warning 'Wallpaper pending'}
 }
 if($notify.cursors -and ![Glass.Shell]::SystemParametersInfo(87,0,$null,2)){$stats.errors++;Write-Warning 'Cursor refresh pending'}
 [Glass.Shell]::SHChangeNotify(0x8000000,0,[intptr]::Zero,[intptr]::Zero)
}
$stats.modules=$counts
$stats|ConvertTo-Json -Compress
if($stats.errors){exit 1}