# Generate local candidates only. Never run the input application.
param([Parameter(Mandatory=$true)][string[]]$InputPath)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$refs=@([Drawing.Bitmap].Assembly.Location,[Drawing.Color].Assembly.Location,'System.dll')
if($PSVersionTable.PSEdition -eq 'Core'){$refs+=@(Get-ChildItem "$PSHOME\System.Private.Windows*.dll"|ForEach-Object FullName);$refs+='System.Runtime.InteropServices.dll'}
if(!('FrostCandidate' -as [type])){
Add-Type -ReferencedAssemblies $refs -TypeDefinition @"
using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
public class FrostCandidate {
 [System.Runtime.InteropServices.DllImport("shell32.dll", CharSet=System.Runtime.InteropServices.CharSet.Unicode)] static extern int SHDefExtractIcon(string p, int i, uint f,out IntPtr big,IntPtr small,uint n);
 [System.Runtime.InteropServices.DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
 static Bitmap Read(string p){
  if(p.EndsWith(".png",StringComparison.OrdinalIgnoreCase))return new Bitmap(p);
  if(p.EndsWith(".ico",StringComparison.OrdinalIgnoreCase)){
   byte[] buf=File.ReadAllBytes(p);
   for(int j=BitConverter.ToUInt16(buf,4)-1;j>=0;j--){
    int pos=6+16*j,len=BitConverter.ToInt32(buf,pos+8),start=BitConverter.ToInt32(buf,pos+12);
    if(buf[start]==137)using(var stream=new MemoryStream(buf,start,len))using(var b=new Bitmap(stream))return new Bitmap(b);
   }
  }
  IntPtr h;
  if(SHDefExtractIcon(p,0,0,out h,IntPtr.Zero,256)==0&&h!=IntPtr.Zero){
    try{using(var icon=Icon.FromHandle(h))return icon.ToBitmap();}finally{DestroyIcon(h);}
  }
  using(Icon i=p.EndsWith(".ico",StringComparison.OrdinalIgnoreCase)?new Icon(p,256,256):Icon.ExtractAssociatedIcon(p)){
    if(i==null)throw new Exception("No embedded icon");return i.ToBitmap();
  }
 }
 static double Gap(Color a, Color b){
  if(a.A<64&&b.A<64)return 0;
  return Math.Max(Math.Abs(a.A-b.A), Math.Max(Math.Abs(a.R-b.R),Math.Max(Math.Abs(a.G-b.G),Math.Abs(a.B-b.B))));
 }
 public static int Make(string path,string folder,string output){
  int n=256; var plate=new Bitmap(n,n);
  foreach(string key in new string[]{"WeChat","DingTalk","Chrome","App Store","Meeting","Teams","This PC","WhatsApp","Edge","Settings"}){
   string p=Path.Combine(folder,key+".ico"); if(!File.Exists(p))continue;
   using(var tmp=Read(p))using(var sample=new Bitmap(tmp,n,n))for(int x=0;x<n;x++)for(int y=0;y<n;y++){
    Color c=sample.GetPixel(x,y);
    if(key=="WeChat"||c.A<plate.GetPixel(x,y).A)plate.SetPixel(x,y,c);
   }
  }
  using(var original=Read(path))using(var shape=new Bitmap(164,164)){
   using(var g=Graphics.FromImage(shape)){
    g.InterpolationMode=InterpolationMode.HighQualityBicubic;
    g.DrawImage(original,2,2,160,160);
   }
   bool[,] edge=new bool[164,164];int left=164,top=164,right=0,bottom=0;
   for(int x=1;x<163;x++)for(int y=1;y<163;y++){
    var c=shape.GetPixel(x,y);
    if(c.A<110)continue;
    if(Gap(shape.GetPixel(x-1,y),shape.GetPixel(x+1,y))<40&&Gap(shape.GetPixel(x,y-1),shape.GetPixel(x,y+1))<40)continue;
    edge[x,y]=true;left=Math.Min(x,left);right=Math.Max(x,right);top=Math.Min(y,top);bottom=Math.Max(y,bottom);
   }
   int span=Math.Max(right-left,bottom-top);if(span<12)throw new Exception("No clear mark. Provide a simpler PNG.");
   using(var mask=new Bitmap(n,n))using(var ink=new SolidBrush(Color.FromArgb(255,21,26,32))){
    using(var g=Graphics.FromImage(mask)){
     g.SmoothingMode=SmoothingMode.AntiAlias;
     float scale=148f/span;
     for(int x=left;x<=right;x++)for(int y=top;y<=bottom;y++)if(edge[x,y])
      g.FillEllipse(ink,125.5f+(x-(left+right)/2f)*scale,125.5f+(y-(top+bottom)/2f)*scale,5,5);
    }
    int area=0;
    using(var g=Graphics.FromImage(plate))g.DrawImageUnscaled(mask,0,0);
    for(int x=0;x<n;x++)for(int y=0;y<n;y++)if(mask.GetPixel(x,y).A>128)area++;
    int[] sizes={16,20,24,32,40,48,64,72,96,128,192,256};byte[][] frames=new byte[sizes.Length][];
    using(var w=new BinaryWriter(File.Create(output+".ico"))){
     w.Write((short)0);w.Write((short)1);w.Write((short)sizes.Length);int offset=6+16*sizes.Length;
     for(int i=0;i<sizes.Length;i++){
      int d=sizes[i];using(var b=new Bitmap(d,d))using(var ms=new MemoryStream()){
       using(var g=Graphics.FromImage(b)){g.InterpolationMode=InterpolationMode.HighQualityBicubic;g.PixelOffsetMode=PixelOffsetMode.HighQuality;g.DrawImage(plate,0,0,d,d);}
       b.Save(ms,ImageFormat.Png);frames[i]=ms.ToArray();
      }
      w.Write((byte)d);w.Write((byte)d);w.Write((short)0);w.Write((short)1);w.Write((short)32);w.Write(frames[i].Length);w.Write(offset);offset+=frames[i].Length;
     }
     foreach(var frame in frames)w.Write(frame);
    }
    using(var preview=new Bitmap(520,200))using(var g=Graphics.FromImage(preview)){
      using(var gradient=new LinearGradientBrush(new Rectangle(0,0,520,200),Color.FromArgb(184,218,255),Color.FromArgb(255,230,233),10f))g.FillRectangle(gradient,0,0,520,200);
      g.InterpolationMode=InterpolationMode.HighQualityBicubic;
      g.DrawImage(original,26,52,96,96);g.DrawImage(plate,152,20,160,160);g.DrawImage(plate,343,68,64,64);g.DrawImage(plate,445,84,32,32);
      preview.Save(output+".png",ImageFormat.Png);
    }
    plate.Dispose();return area;
   }
  }
 }
}
"@
}
$out=Join-Path $env:LOCALAPPDATA 'LiquidGlassTheme\candidates'
New-Item -ItemType Directory -Path $out -Force|Out-Null
foreach($file in $InputPath){
 $i=Get-Item -LiteralPath $file
 if($i.Extension -notin '.png','.ico','.exe' -or $i.FullName -notmatch '^[A-Za-z]:\\'){throw 'Use a local PNG, ICO or EXE'}
 $base=Join-Path $out ($i.BaseName+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $area=[FrostCandidate]::Make($i.FullName,"$PSScriptRoot\..\assets\applications",$base)
 [pscustomobject]@{Preview="$base.png";Icon="$base.ico";Dense=($area -gt 9600)}
}