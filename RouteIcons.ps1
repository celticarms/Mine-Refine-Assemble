# Resolve the original item art by GUID. Only recipe definitions reference these composites.
Add-Type -AssemblyName System.Drawing
$routeArt=@{}
$routeItems=$componentIcons.Clone()
foreach($file in Get-ChildItem "$ContentRoot\Items","$ContentRoot\CharacterTools" -Recurse -Filter *.def){
 $item=(Read-Definition $file.FullName).'$Value'
 if($item.Guid -and $item.Icon){$routeItems[$item.Guid]=$item.Icon}
}
foreach($folder in 'MainMenuData\UI\Terminal','UI\Screens\GScreen','Items','CharacterTools'){
 foreach($file in Get-ChildItem "$SdkAssets\$folder" -Recurse -Filter *.png.meta){
  $routeArt['{G}'+(Read-Definition $file.FullName).'$Value'.AssetID]=$file.FullName -replace '\.meta$',''
 }
}
function Paint-Facet($graphics,$color,[int[]]$coords){
 $points=[Drawing.Point[]]@(for($j=0;$j -lt $coords.Length;$j+=2){[Drawing.Point]::new($coords[$j],$coords[$j+1])})
 $brush=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$color"))
 try{$graphics.FillPolygon($brush,$points)}finally{$brush.Dispose()}
}
function Write-RouteIcon($product,$route){
 $sourcePath=$routeArt[$routeItems[$product]]
 if(!$sourcePath){throw "Missing SDK icon for $product"}
 $id=Get-StableId "recipe-icon/$product/$route"
 $path="$assets\Route-$route-$product.png"
 $src=[Drawing.Bitmap]::new($sourcePath)
 $img=[Drawing.Bitmap]::new(200,200)
 $g=[Drawing.Graphics]::FromImage($img)
 try{
  $g.InterpolationMode='HighQualityBicubic'
  $g.PixelOffsetMode='HighQuality'
  $g.SmoothingMode='AntiAlias'
  $g.DrawImage($src,10,12,188,188)
  if($route -eq 'Bar'){
   Paint-Facet $g 06161F @(5,33,11,20,45,8,61,18,68,39,26,55,5,45)
   Paint-Facet $g B6D8E6 @(10,34,15,23,45,13,57,21,63,36,26,50,10,42)
   Paint-Facet $g F5FCFF @(15,23,45,13,57,21,28,32)
   Paint-Facet $g 629DB7 @(28,32,57,21,63,36,26,50)
   Paint-Facet $g 91C6DC @(28,32,49,24,38,45,26,50)
   Paint-Facet $g D6F6FF @(28,31,57,20,58,23,28,34)
  }else{
   Paint-Facet $g 06161F @(5,33,16,14,39,6,58,16,64,39,47,57,22,59,8,47)
   Paint-Facet $g CD6635 @(10,33,19,18,39,11,54,19,59,38,45,52,23,54,13,45)
   Paint-Facet $g FFC486 @(10,33,19,18,39,11,30,26)
   Paint-Facet $g F49B54 @(30,26,39,11,54,19,43,31)
   Paint-Facet $g 995132 @(10,33,30,26,23,54,13,45)
   Paint-Facet $g FFAD62 @(30,26,43,31,37,40,23,54)
   Paint-Facet $g 823D28 @(43,31,59,38,45,52,23,54,37,40)
   Paint-Facet $g E58447 @(43,31,54,19,59,38)
  }
  $img.Save($path,[Drawing.Imaging.ImageFormat]::Png)
 }finally{$g.Dispose();$img.Dispose();$src.Dispose()}
 if(!(Test-Path "$path.meta")){
  $meta=Read-Definition "$dir\Assets.meta"
  $meta.'$Value'.InternalItems=@()
  $meta.'$Value'.AssetID=$id
  Save-Definition "$path.meta" $meta
 }
 return "{G}$id"
}
