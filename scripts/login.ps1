# Only maintains icons already recorded by this project. No elevated task.
[CmdletBinding()]
param([ValidateSet('Status','Install','Remove')]$Action='Status')
$ErrorActionPreference='Stop'
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$name='LiquidGlass-Icons-'+$identity.User.Value
$root=Join-Path $env:LOCALAPPDATA 'LiquidGlassTheme'
$runtime=Join-Path $root 'maintenance'
$runner=Join-Path $runtime 'scripts\glass.ps1'
$exe="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$tag='Liquid Glass | Repair managed icons once, 45 seconds after sign-in.'
$arg='-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'+$runner+'" -Mode Repair -AtLogin -Parts apps,pins,docs,archives,system,special'
function Find-GlassTask{
 Get-ScheduledTask -TaskPath '\' -ErrorAction Stop|Where-Object TaskName -eq $name
}
$old=Find-GlassTask
if($old -and ($old.Description -ne $tag -or $old.Actions.Count -ne 1 -or $old.Actions[0].Execute -ne $exe -or !$old.Actions[0].Arguments.Contains('"' + $runner + '"'))){
 throw 'Unexpected task with this name. Inspect manually.'
}
if($Action -eq 'Remove'){
 if($old){Unregister-ScheduledTask -TaskName $name -TaskPath '\' -Confirm:$false}
 if(Find-GlassTask){throw 'Removal not confirmed'}
 return 'Not registered'
}
if($Action -eq 'Install'){
 if(!(Test-Path -LiteralPath "$root\state.xml")){throw 'Apply icons before enabling repair.'}
 # Keep the runner independent of the downloaded folder. Never fetch updates at logon.
 New-Item -ItemType Directory -Force -Path "$runtime\scripts"|Out-Null
 foreach($group in 'applications','system','folders','documents','archives'){
  $src=Join-Path (Split-Path $PSScriptRoot) "assets\$group"
  $to=Join-Path $runtime "assets\$group"
  New-Item -ItemType Directory -Force -Path $to|Out-Null
  Get-ChildItem -LiteralPath $src -File -Filter '*.ico'|ForEach-Object {Copy-Item -LiteralPath $_.FullName -Destination $to -Force}
 }
 Copy-Item -LiteralPath "$PSScriptRoot\glass.ps1" -Destination $runner -Force
 $trigger=New-ScheduledTaskTrigger -AtLogOn -User $identity.Name
 $trigger.Delay='PT45S'
 $who=New-ScheduledTaskPrincipal -UserId $identity.Name -LogonType Interactive -RunLevel Limited
 $settings=New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
 $job=New-ScheduledTaskAction -Execute $exe -Argument $arg
 Register-ScheduledTask -TaskName $name -TaskPath '\' -Description $tag -Principal $who -Trigger $trigger -Settings $settings -Action $job -Force|Out-Null
 $old=Find-GlassTask
 if(!$old -or $old.Actions[0].Arguments -ne $arg -or $old.Triggers[0].Delay -ne 'PT45S' -or !$old.Settings.Enabled){throw 'Task registration not verified'}
 return 'Registered, current user, 45s after logon'
}
if(!$old){return 'Not registered'}
$info=Get-ScheduledTaskInfo -TaskName $name -TaskPath '\'
[pscustomobject]@{Task=$name;State=$old.State;Delay=$old.Triggers[0].Delay;LastRun=$info.LastRunTime;Result=$info.LastTaskResult;Runner=(Test-Path -LiteralPath $runner)}
if(Test-Path -LiteralPath "$root\last-repair.json"){Get-Content -LiteralPath "$root\last-repair.json" -Raw}
