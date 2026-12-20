param([string]$SourceArt = 'C:\Users\User\AppData\Local\Temp\LT-026-SourceArt\equipment\equipment_rarity_sheet.png')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dst=Join-Path (Get-Location) 'assets/art/gear026'
[IO.Directory]::CreateDirectory($dst)|Out-Null
$src=[Drawing.Bitmap]::new($SourceArt)
$atlas=[Drawing.Bitmap]::new(1280,320,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g=[Drawing.Graphics]::FromImage($atlas)
$g.CompositingMode=[Drawing.Drawing2D.CompositingMode]::SourceCopy
$g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode=[Drawing.Drawing2D.PixelOffsetMode]::Half
$xs=@(@(77,101,128,154,181,210),@(213,237,262,287,311,339),@(343,373,399,426,453,477),@(481,515,546,577,606,639))
$ys=@(31,102,176,251,328,411)
$manifest=[Collections.Generic.List[string]]::new()
for($r=0;$r -lt 5;$r++){
 for($kind=0;$kind -lt 4;$kind++){
  for($i=0;$i -lt 5;$i++){
   $xx=[int]($xs[$kind][$i]*2.4); $yy=[int]($ys[$r]*2.4); $ww=[int]($xs[$kind][$i+1]*2.4)-$xx; $hh=[int]($ys[$r+1]*2.4)-$yy
   $cell=[Drawing.Bitmap]::new($ww,$hh,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
   $lx=$ww;$ly=$hh;$rx=0;$ry=0
   for($y=0;$y -lt $hh;$y++){
    for($x=0;$x -lt $ww;$x++){
     $pix=$src.GetPixel($xx+$x,$yy+$y)
     $bright=[Math]::Max($pix.R,[Math]::Max($pix.G,$pix.B)); $mind=[Math]::Min($pix.R,[Math]::Min($pix.G,$pix.B))
     $score=$bright-([Math]::Min(8,($mind+$bright)/12))
     $a=[int]([Math]::Min(1,[Math]::Max(0,($score-24)/21.0))*$pix.A)
     if($y -le 3 -or $y -ge $hh-4){$a=0}
     if($a -gt 10){$cell.SetPixel($x,$y,[Drawing.Color]::FromArgb($a,$pix.R,$pix.G,$pix.B))}
     if($a -gt 90){ $lx=[Math]::Min($lx,$x);$ly=[Math]::Min($ly,$y);$rx=[Math]::Max($rx,$x);$ry=[Math]::Max($ry,$y) }
    }
   }
   if($rx -le $lx -or $ry -le $ly){throw "Empty row $r group $kind variant $i"}
   $source=[Drawing.Rectangle]::new($lx,$ly,$rx-$lx+1,$ry-$ly+1)
   $sc=[Math]::Min(56.0/$source.Width,56.0/$source.Height)
   $outw=[int]($source.Width*$sc); $outh=[int]($source.Height*$sc)
   $offsetx=[int]((64-$outw)/2); $offsety=[int]((64-$outh)/2)
   $dest=[Drawing.Rectangle]::new(64*($kind*5+$i)+$offsetx,64*$r+$offsety,$outw,$outh)
   $g.DrawImage($cell,$dest,$source,[Drawing.GraphicsUnit]::Pixel)
   $cell.Dispose()
   $vector=if($kind -eq 1 -or ($kind -eq 0 -and $i -eq 2)){1}else{-1}
   $dX=$vector*[Math]::Min(22.0,$outw*0.70)
   $dY=-$vector*[Math]::Min(48.0,$outh*.94)
   $gripRatio=if($kind -eq 1){0.41}else{0.26}
   $manifest.Add(([string]::Format([Globalization.CultureInfo]::InvariantCulture,'{0:F3};{1:F3};{2:F3};{3:F3}',$dX,$dY,-$dX*$gripRatio,-$dY*$gripRatio)))
  }
 }
}
$g.Dispose()
$atlas.Save((Join-Path $dst 'equipment_atlas.png'),[Drawing.Imaging.ImageFormat]::Png)
$atlas.Dispose();$src.Dispose()
[IO.File]::WriteAllLines((Join-Path $dst 'grip.csv'),$manifest,[Text.UTF8Encoding]::new($false))
Write-Output "$($manifest.Count) approved icons, 1280x320"