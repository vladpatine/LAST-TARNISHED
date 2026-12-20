Add-Type -AssemblyName System.Drawing
$src=[System.Drawing.Bitmap]::new((Resolve-Path 'assets/art/motion024/hero028.png').Path)
$d=[System.Drawing.Bitmap]::new($src.Width,$src.Height,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for($r=0;$r -lt 5;$r++){
    for($i=0;$i -lt 17;$i++){
        for($y=0;$y -lt 148;$y++){
            for($x=20;$x -lt 140;$x++){
                $keep=if($r -eq 2 -or $r -eq 4){ 122+[math]::Max(0,15-[math]::Abs($x-79)*0.28) }elseif($r -eq 1 -and $x -lt 59){112}else{93}
                $factor=[Math]::Max(0,[Math]::Min(1,($keep+8-$y)/14.0))
                if($factor -le 0){continue}
                $c=$src.GetPixel($i*160+$x,$r*170+$y)
                if($c.A -gt 0){
                    $d.SetPixel($i*160+$x,$r*170+$y,[System.Drawing.Color]::FromArgb([int]($c.A*$factor),$c.R,$c.G,$c.B))
                }
            }
        }
    }
}
$d.Save((Join-Path (Get-Location) 'assets/art/motion024/hero029_torso.png'),[System.Drawing.Imaging.ImageFormat]::Png)
$d.Dispose();$src.Dispose()
