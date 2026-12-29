# Transparent 128px inventory sprites, matching the vanilla ore symbol layout.
Add-Type -AssemblyName System.Drawing
function Write-IngotIcon($metal){
 $source=@(Get-ChildItem "$PSScriptRoot\IngotIcons\$metal-*.png")
 if($source.Count -ne 1){throw "Expected one ingot render for $metal"}
 $symbol=$source[0].BaseName.Split('-')[1]
 $file="Ingot${metal}_Icon.png"
 $id=Get-StableId "icon/ingot/$metal"
 $sprite=[Drawing.Bitmap]::new(128,128)
 $g=[Drawing.Graphics]::FromImage($sprite)
 $img=[Drawing.Image]::FromFile($source[0].FullName)
 # Vanilla 128px ore icons have 35px capitals, a 5px stem and a 13px inset.
 $font=[Drawing.FontFamily]::new('Segoe UI')
 $label=[Drawing.Drawing2D.GraphicsPath]::new()
 $transform=[Drawing.Drawing2D.Matrix]::new()
 $outline=[Drawing.Pen]::new([Drawing.Color]::FromArgb(180,0,0,0),2.5)
 $ink=[Drawing.Pen]::new([Drawing.Color]::White,0.7)
 $outline.LineJoin='Round'
 try{
  $g.InterpolationMode='HighQualityBicubic'
  $g.PixelOffsetMode='HighQuality'
  # Leave the descender clear of the engraving, keeping the render square.
  if($symbol.EndsWith('g')){$g.DrawImage($img,8,23,118,118)}
  else{$g.DrawImage($img,0,8,128,128)}
  $g.SmoothingMode='AntiAlias'
  $label.AddString($symbol,$font,0,49,[Drawing.PointF]::Empty,[Drawing.StringFormat]::GenericTypographic)
  $bounds=$label.GetBounds()
  $transform.Translate(13-1.14*$bounds.Left,13-$bounds.Top)
  $transform.Scale(1.14,1)
  $label.Transform($transform)
  $g.DrawPath($outline,$label)
  $g.DrawPath($ink,$label)
  $g.FillPath([Drawing.Brushes]::White,$label)
  $sprite.Save("$assets\$file",[Drawing.Imaging.ImageFormat]::Png)
 }finally{$ink.Dispose();$outline.Dispose();$label.Dispose();$transform.Dispose();$font.Dispose();$img.Dispose();$g.Dispose();$sprite.Dispose()}
 if(!(Test-Path "$assets\$file.meta")){
  $meta=Read-Definition "$dir\Assets.meta"
  $meta.'$Value'.InternalItems=@()
  $meta.'$Value'.AssetID=$id
  Save-Definition "$assets\$file.meta" $meta
 }
 return "{G}$id"
}



