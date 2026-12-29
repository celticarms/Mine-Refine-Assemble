function Write-PlateArt($path) {
 Add-Type -AssemblyName System.Drawing
 $bmp=[Drawing.Bitmap]::new(1024,128)
 $g=[Drawing.Graphics]::FromImage($bmp)
 $font=[Drawing.FontFamily]::new('Bahnschrift')
 $word=[Drawing.Drawing2D.GraphicsPath]::new()
 $matrix=[Drawing.Drawing2D.Matrix]::new()
 try {
  $g.SmoothingMode='AntiAlias'
  $g.Clear([Drawing.Color]::Black)
  $x=0
  foreach($letter in 'DISASSEMBLER'.ToCharArray()){
   $glyph=[Drawing.Drawing2D.GraphicsPath]::new()
   $glyph.AddString([string]$letter,$font,1,128,[Drawing.PointF]::Empty,[Drawing.StringFormat]::GenericTypographic)
   $b=$glyph.GetBounds()
   $matrix.Reset()
   $matrix.Translate($x-$b.Left,0)
   $glyph.Transform($matrix)
   $word.AddPath($glyph,$false)
   $glyph.Dispose()
   $x+=$b.Width+11
  }
  $b=$word.GetBounds()
  $matrix.Reset()
  $matrix.Translate(42,17)
  $matrix.Scale(940/$b.Width,94/$b.Height)
  $matrix.Translate(-$b.Left,-$b.Top)
  $word.Transform($matrix)
  $word.FillMode="Winding"
  $g.FillPath([Drawing.Brushes]::White,$word)
  $bmp.Save($path,[Drawing.Imaging.ImageFormat]::Png)
 } finally {$matrix.Dispose();$word.Dispose();$font.Dispose();$g.Dispose();$bmp.Dispose()}
}


