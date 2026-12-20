Add-Type -AssemblyName System.Drawing
$src='C:\Users\User\AppData\Local\Temp\LT-026-SourceArt\enemies\wolves_boars_boss_animation_sheet.png'
$out=Join-Path (Get-Location) 'assets/art/wolves026'
[IO.Directory]::CreateDirectory($out) | Out-Null
$sheet=[Drawing.Bitmap]::FromFile($src)
$xb=@(201,401,607,805,1020,1201,1383,1536)
$rows=@(@('wolf_black',3,115),@('wolf_white',145,263))
foreach ($row in $rows) {
  $atlas=[Drawing.Bitmap]::new(1470,128,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
  for($n=0;$n -lt 7;$n++) {
    $fromY=[int]$row[1] + $(if($n -eq 6){34}else{0})
    $toX=$xb[$n+1] + $(if($n -eq 5){13}else{0})
    $xmin=$toX;$xmax=$xb[$n];$ymin=[int]$row[2];$ymax=$fromY
    for($x=$xb[$n];$x -lt $toX;$x++) {
      for($y=$fromY;$y -lt [int]$row[2];$y++){
        if($n -eq 5 -and $x -ge $xb[6] -and $y -ge [int]$row[1]+36){continue}
        $c=$sheet.GetPixel($x,$y)
        if($c.A -gt 76){
          $xmin=[Math]::Min($xmin,$x);$xmax=[Math]::Max($xmax,$x)
          $ymin=[Math]::Min($ymin,$y);$ymax=[Math]::Max($ymax,$y)
        }
      }
    }
    if($xmin -ge $xmax -or $ymin -ge $ymax){throw "Unusable crop at $row $n"}
    $left=$n*210+[int]((209-($xmax-$xmin))/2);$top=115-($ymax-$ymin)
    for($x=$xmin;$x -le $xmax;$x++) {
      for($y=$ymin;$y -le $ymax;$y++) {
        $c=$sheet.GetPixel($x,$y)
        if($n -eq 5 -and $x -ge $xb[6] -and $y -ge [int]$row[1]+36){continue}
        if($c.A -gt 16){$atlas.SetPixel($left+$x-$xmin,$top+$y-$ymin,$c)}
      }
    }
    Write-Output "$($row[0]) $n $xmin,$ymin - $xmax,$ymax"
  }
  $atlas.Save((Join-Path $out ($row[0]+'.png')),[Drawing.Imaging.ImageFormat]::Png)
  $atlas.Dispose()
}
$sheet.Dispose()