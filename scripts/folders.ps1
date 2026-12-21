# Inspect small Explorer icons. Never write desktop.ini or follow directory links.
[CmdletBinding()]
param([string]$Path=[Environment]::GetFolderPath('DesktopDirectory'),
 [ValidateRange(1,6)][int]$Depth=3,[ValidateRange(1,1000)][int]$Limit=120,
 [switch]$Probe,[switch]$Details)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
if(!('LGFolderIcon' -as [type])){
 Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class LGFolderIcon {
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]
 public struct Info {
  public IntPtr icon; public int index; public uint flags;
  [MarshalAs(UnmanagedType.ByValTStr,SizeConst=260)]public string display;
  [MarshalAs(UnmanagedType.ByValTStr,SizeConst=80)]public string type;
 }
 [DllImport("shell32.dll",CharSet=CharSet.Unicode)]
 static extern IntPtr SHGetFileInfo(string path,uint attr,out Info info,int size,uint flags);
 [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr handle);
 public static Info Get(string path,uint flags){
  Info x; SHGetFileInfo(path,0,out x,Marshal.SizeOf(typeof(Info)),flags);return x;
 }
}
"@
}
$expected=Join-Path $env:ProgramFiles 'LiquidGlassTheme\v1\folders\Folder_A_V1.ico'
$summary=@{checked=0;glass=0;colored=0;other=0;unavailable=0;linksSkipped=0;limited=$false}
function Inspect-Folder($folder,$label){
 try{
  $pathInfo=[LGFolderIcon]::Get($folder,4096)
  $h=[LGFolderIcon]::Get($folder,257).icon
  if(!$h){throw 'No small icon'}
  try{
   $icon=[Drawing.Icon]::FromHandle($h)
   $bmp=$icon.ToBitmap()
   $warm=0
   for($y=0;$y -lt $bmp.Height;$y++){
    for($x=0;$x -lt $bmp.Width;$x++){
     $c=$bmp.GetPixel($x,$y)
     if($c.A -gt 100 -and $c.R -gt 160 -and ($c.R-$c.B) -gt 75){$warm++}
    }
   }
   $colored=$warm -gt ($bmp.Width*$bmp.Height*0.06)
  }finally{
   if($bmp){$bmp.Dispose()};if($icon){$icon.Dispose()}
   [void][LGFolderIcon]::DestroyIcon($h)
  }
  $result=if($colored){'colored'}elseif($pathInfo.display -eq $expected){'glass'}else{'other'}
  $summary[$result]++;$summary.checked++
  if($Details -and $result -ne 'glass'){
   $ini=Test-Path -LiteralPath (Join-Path $folder 'desktop.ini') -PathType Leaf
   "$result | $folder | desktop.ini=$ini | $($pathInfo.display)"
  }
  if($label){$summary[$label]=$result}
 }catch{$summary.unavailable++;if($Details){"Unreadable: $folder"}}
}
if($Probe){
 $parent=Join-Path $env:TEMP ('LiquidGlassProbe-'+[guid]::NewGuid().ToString('N'))
 $child=Join-Path $parent 'Nested'
 try{
  [void][IO.Directory]::CreateDirectory($child)
  Inspect-Folder $parent 'newParent'
  Inspect-Folder $child 'newChild'
 }finally{
  # Only the two new empty directories, never recurse.
  if([IO.Directory]::Exists($child)){[IO.Directory]::Delete($child,$false)}
  if([IO.Directory]::Exists($parent)){[IO.Directory]::Delete($parent,$false)}
 }
}
$queue=New-Object System.Collections.Queue
$queue.Enqueue(@{dir=$Path;level=0})
$visited=0
while($queue.Count){
 $node=$queue.Dequeue()
 try{
  foreach($item in Get-ChildItem -LiteralPath $node.dir -Directory){
   if($visited -ge $Limit){$summary.limited=$true;break}
   $visited++
   if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){$summary.linksSkipped++;continue}
   Inspect-Folder $item.FullName ''
   if($node.level+1 -lt $Depth){$queue.Enqueue(@{dir=$item.FullName;level=($node.level+1)})}
  }
 }catch{$summary.unavailable++}
 if($summary.limited){break}
}
$summary|ConvertTo-Json -Compress
