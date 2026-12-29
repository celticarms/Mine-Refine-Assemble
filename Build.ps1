param($ContentRoot='C:\Program Files (x86)\Steam\steamapps\common\SpaceEngineers2\GameData\Vanilla\Content',
 [ValidateRange(1,2)][decimal]$RefineryMultiplier=1,
 $SdkAssets='E:\SteamLibrary\steamapps\common\Space Engineers 2 - Mod SDK\GameData\Vanilla\Assets')
$rates=@{Iron=.70;Silicon=.70;Nickel=.40;Cobalt=.30;Silver=.10;Gold=.01;Platinum=.005;Uranium=.01;Magnesium=.007
 Copper=.60;Lead=.65;Chromium=.25;Titanium=.20}
$starterOres='Iron','Silicon','Nickel','Copper','Cobalt','Magnesium','Lead','Gold','Chromium'
$smeltTicks=1000000
$industrialTicks=500000
# Both machines produce the same bars. Price them from vanilla ore quantities
# and derive the starter yield so the two routes save 15% and 30% respectively.
$smelterOreFraction=0.85d
$refineryOreFraction=0.70d
$smelterEfficiency=$refineryOreFraction/$smelterOreFraction
$ErrorActionPreference='Stop'
$dir=Join-Path $PSScriptRoot 'MineRefineAssemble'
$assets=New-Item -Force -ItemType Directory "$dir\Assets"
function Read-Definition($path){ Get-Content -LiteralPath $path -Raw | ConvertFrom-Json }
function Save-Definition($path,$obj){ $obj | ConvertTo-Json -Depth 40 | Set-Content -LiteralPath $path -Encoding utf8NoBOM }
# SE2 indexes single-output recipes for material breakdown. Keep Refine as
# the sole canonical recipe per bar. Alternate routes pay two equal portions.
function Split-BarOutput($recipe){
 if($recipe.Outputs.Count -ne 1){return}
 $first=$recipe.Outputs[0].Value
 $half=[math]::Truncate([decimal]$first.Amount*500000)/1000000d
 if($half -le 0){throw "Output below split precision: $($recipe.Guid)"}
 $rest=[math]::Round([decimal]$first.Amount-$half,6)
 $first.Amount=$half
 $recipe.Outputs+=@([ordered]@{Key=Get-StableId "second/$($recipe.Guid)";Value=@{Item=$first.Item;Amount=$rest}})
}
function Get-StableId($label){
 $bytes=[Text.Encoding]::UTF8.GetBytes("MineRefineAssemble/$label")
 ([guid]::new([byte[]]([Security.Cryptography.SHA256]::HashData($bytes)[0..15]))).ToString()
}
function Write-Override($def,$fields){
 $id=$def.'$Value'.Guid
 Save-Definition "$assets\Override-$id.partialdef" ([ordered]@{
 '$Bundles'=$def.'$Bundles'
 '$Type'='VRage:Keen.VRage.ContentPipeline.Definitions.PartialDefinitionDiff'
 '$Value'=[ordered]@{BaseDefinition=$id;PartialDefinitionKind='Override';Manipulator=$fields;DefinitionType=$def.'$Type' -replace 'ObjectBuilder$','';PriorityOverride=$false}
 })
}
$proj=Read-Definition "$ContentRoot\..\Vanilla.vrgproj"
$p=$proj.'$Value'
$p.ProjectDependencies=@($p.ProjectID)
$p.ProjectID=@{Guid=Get-StableId project;ModId=$null;ServiceId=''}
# Preserve the Workshop link on rebuilds of the same published project.
$projectFile=Join-Path $dir 'MineRefineAssemble.vrgproj'
if(Test-Path -LiteralPath $projectFile){
 $previous=(Read-Definition $projectFile).'$Value'.ProjectID
 if($previous.Guid -eq $p.ProjectID.Guid -and $previous.ModId){
  $p.ProjectID=$previous
 }
}
$p.Type='Mod'
$p.Name='MineRefineAssemble'
$p.DefinitionSetNames=@('World')
foreach($key in 'ProjectDirectories','GameExecutableSearchPaths','ReferencedAssemblies','ReferencedAssembliesSearchPaths','EditorExtensionAssemblies','EditorExtensionAssembliesSearchPaths'){ $p.$key=@() }
Save-Definition "$dir\MineRefineAssemble.vrgproj" $proj
$ores=@{}
$icons=@{}
foreach($file in Get-ChildItem "$ContentRoot\Items\Ores" -Recurse -Filter '*.def'){
 if($file.Name -match 'Prefab|Model'){continue}
 $ore=Read-Definition $file.FullName
 if($ore.'$Type' -notlike '*.ItemDefinitionObjectBuilder'){continue}
 $name=$file.Directory.Name -replace 'Ore$',''
 if($name -in 'Ice','Stone'){continue}
 $ores[$ore.'$Value'.Guid]=$name
 $icons[$name]=$ore.'$Value'.Icon
}
$used=@{}
$directSources=@{}
$changes=foreach($group in 'Components','Items','CharacterTools'){
 foreach($file in Get-ChildItem "$ContentRoot\$group" -Recurse -Filter '*Recipe*.def'){
  $def=Read-Definition $file.FullName
  if($def.'$Type' -notlike '*.ItemRecipeDefinitionObjectBuilder'){continue}
  $v=$def.'$Value'
  $dirty=$false
  foreach($entry in $v.Inputs){
   $item=$entry.Value
   if(!$item.Item -or !$ores.ContainsKey($item.Item)){continue}
   $name=$ores[$item.Item]
   $price=[decimal]$item.Amount*[math]::Round([decimal]$rates[$name],6)
   $item.Amount=[math]::Round($price*$refineryOreFraction,6)
   if($item.Amount -le 0){throw "Invalid price for $name"}
   $used[$name]=$item.Item
   $item.Item=Get-StableId "bar/$name"
   $dirty=$true
   "$($file.BaseName)  $($item.Amount) Refined $name"
  }
  if($dirty){
   Write-Override $def @{Inputs=$v.Inputs}
   $directSources[$v.Guid]=@{Path=$file.FullName;Inputs=$v.Inputs}
  }
 }
}
$changes | Sort-Object | Set-Content "$PSScriptRoot\recipes.txt"
$refineryLinks=@()
. "$PSScriptRoot\IngotIcons.ps1"
$links=foreach($name in ($used.Keys | Sort-Object)){
 $bar=Read-Definition "$ContentRoot\Components\Simple\SteelPlate\ItemSteelPlate.def"
 $b=$bar.'$Value'
 $b.Guid=Get-StableId "bar/$name"
 $b.DisplayName="Refined $name Bar"
 $b.Icon=Write-IngotIcon $name
 $b.MassPerUnit=1
 # PresetNormal is stackable and divisible. Plate defaults discard sub-unit yields.
 $b.Flags='PresetNormal'
 $b.VolumePerUnit=0.00015
 Save-Definition "$assets\Refined$name.def" $bar
 $recipe=Read-Definition "$ContentRoot\Components\Simple\SteelPlate\ItemRecipeSmelterSteelPlate.def"
 $r=$recipe.'$Value'
 $r.Guid=Get-StableId "refine/$name"
 $r.TimeToConvert=$smeltTicks
 $r.Inputs[0].Key=Get-StableId "input/$name"
 $r.Inputs[0].Value.Item=$used[$name]
 $r.Inputs[0].Value.Amount=1
 $r.Outputs[0].Key=Get-StableId "output/$name"
 $r.Outputs[0].Value.Item=$b.Guid
 $baseYield=[math]::Round([decimal]$rates[$name],6)
 $r.Outputs[0].Value.Amount=$baseYield
 if($name -in $starterOres){
  $r.Outputs[0].Value.Amount=[math]::Round($baseYield*$smelterEfficiency,6)
  [ordered]@{Key=Get-StableId "link/$name";Value=$r.Guid}
 }
 Save-Definition "$assets\Refine-$name.def" $recipe
 $r.TimeToConvert=$industrialTicks
 $r.Guid=Get-StableId "industrial/$name"
 $r.Outputs[0].Value.Amount=[math]::Min(1d,$baseYield*$RefineryMultiplier)
 $refineryLinks+=[ordered]@{Key=Get-StableId "industrial-link/$name";Value=$r.Guid}
 $r.Outputs[0].Value.Amount=[math]::Round([decimal]$r.Outputs[0].Value.Amount,6)
 Split-BarOutput $r
 Save-Definition "$assets\Industrial-$name.def" $recipe
}
. "$PSScriptRoot\Machines.ps1"
. "$PSScriptRoot\RouteIcons.ps1"
. "$PSScriptRoot\DirectOre.ps1"
$used.Keys
$changes.Count

# Seed SDK metadata on first import. Preserve processed records on later builds.
if(Test-Path "$dir\Assets.meta"){
 $meta=Read-Definition "$dir\Assets.meta"
 $meta.'$Value'.InternalItems=@()
 foreach($file in Get-ChildItem "$dir\Assets" -File | Where-Object Extension -in '.def','.partialdef'){
  if(Test-Path "$($file.FullName).meta"){continue}
  $v=(Read-Definition $file.FullName).'$Value'
  $meta.'$Value'.AssetID=if($v.Guid){$v.Guid}elseif($v.Manipulator.Guid){$v.Manipulator.Guid}else{Get-StableId "override/$($v.BaseDefinition)"}
  Save-Definition "$($file.FullName).meta" $meta
 }
}
