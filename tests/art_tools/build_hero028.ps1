$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$s=[System.Drawing.Bitmap]::new((Resolve-Path 'assets/art/motion024/hero.png').Path)
$d=[System.Drawing.Bitmap]::new(17*160,5*170,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g=[System.Drawing.Graphics]::FromImage($d)
$g.CompositingMode='SourceCopy'; $g.DrawImageUnscaled($s,0,0); $g.Dispose()
foreach($r in (3,4)){
    $base=if($r -eq 3){0}else{2}
    $name=if($r -eq 3){'body_threequarter'}else{'body_backquarter'}
    $torso=[System.Drawing.Bitmap]::new((Resolve-Path "assets/art/hero/$name.png").Path)
    for($i=0;$i -lt 17;$i++){
        $f=[System.Drawing.Bitmap]::new(160,170,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $a=[System.Drawing.Graphics]::FromImage($f)
        $a.InterpolationMode='HighQualityBicubic'
        $bob=[int][Math]::Round(-1.5*[Math]::Sin(2*[Math]::PI*($i-1)/4))
        if($i -eq 0){$bob=0}
        $a.DrawImage($torso,[System.Drawing.Rectangle]::new(44,7+$bob,72,142))
        $a.Dispose()
        for($y=0;$y -lt 170;$y++){
            $mix=[Math]::Min(1,[Math]::Max(0,($y-76)/32))
            $shear=[int][Math]::Round(6*[Math]::Max(0,($y-77)/93))
            for($x=15;$x -lt 145;$x++){
                $p=$f.GetPixel($x,$y);$q=$s.GetPixel($i*160+$x-$shear,$base*170+$y)
                $pa=$p.A*(1-$mix);$qa=$q.A*$mix;$al=$pa+$qa
                if($al -ge 1){
                   $c=[System.Drawing.Color]::FromArgb([int]$al,[int](($p.R*$pa+$q.R*$qa)/$al),[int](($p.G*$pa+$q.G*$qa)/$al),[int](($p.B*$pa+$q.B*$qa)/$al))
                   $d.SetPixel($i*160+$x,$r*170+$y,$c)
                }
            }
        }
        $f.Dispose()
    }
    $torso.Dispose()
}
$target=Join-Path (Get-Location) 'assets/art/motion024/hero028.png'
$d.Save($target,[System.Drawing.Imaging.ImageFormat]::Png)
$d.Dispose();$s.Dispose()

$target=Join-Path (Get-Location) 'assets/art/motion024/hero028.png'
$d=[System.Drawing.Bitmap]::new($target)
$fixed=[System.Drawing.Bitmap]::new($d.Width,$d.Height,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for($r=0;$r -lt 5;$r++){
  for($f=0;$f -lt 17;$f++){
    $maxY=141
    for($y=142;$y -lt 170;$y++){
      for($x=18;$x -lt 145;$x++){
        if($d.GetPixel($f*160+$x,$r*170+$y).A -gt 48){ $maxY=$y; break }
      }
    }
    $goalY=if($r -eq 1){[Math]::Min($maxY,151)}else{[Math]::Min($maxY,148)}
    for($y=0;$y -lt 170;$y++){
      $sample=$y
      if($y -gt 99 -and $maxY -gt $goalY){
        $sample=[int][Math]::Floor(99+($y-99)*($maxY-99.0)/($goalY-99.0))
      }
      if($sample -ge 170){continue}
      for($x=14;$x -lt 146;$x++){
        $c=$d.GetPixel($f*160+$x,$r*170+$sample)
        if($c.A -gt 0){$fixed.SetPixel($f*160+$x,$r*170+$y,$c)}
      }
    }
  }
}
$d.Dispose()
$fixed.Save($target,[System.Drawing.Imaging.ImageFormat]::Png)
$fixed.Dispose()

