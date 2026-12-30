$ErrorActionPreference='Stop'
function Get-BarTotal($recipe){
 if($recipe.Outputs.Count -ne 2 -or $recipe.Outputs[0].Value.Item -ne $recipe.Outputs[1].Value.Item){throw "Expected two bar portions $($recipe.Guid)"}
 [math]::Round(([decimal]$recipe.Outputs[0].Value.Amount+[decimal]$recipe.Outputs[1].Value.Amount),6)
}
$blueprints=([xml](Get-Content 'C:\Program Files (x86)\Steam\steamapps\common\SpaceEngineers\Content\Data\Blueprints.sbc' -Raw)).Definitions.Blueprints.Blueprint
try {
 . "$PSScriptRoot\Build.ps1" -RefineryMultiplier 2 | Out-Null
 foreach($metal in $rates.Keys){
  $basic=(Read-Definition "$assets\Refine-$metal.def").'$Value'
  $advanced=(Read-Definition "$assets\Industrial-$metal.def").'$Value'
  $baseYield=[math]::Round([decimal]$rates[$metal],6)
  $basicYield=if($metal -in $starterOres){[math]::Round($baseYield*14d/17d,6)}else{$baseYield}
  if([math]::Round([decimal]$basic.Outputs[0].Value.Amount,6) -ne $basicYield -or (Get-BarTotal $advanced) -ne [math]::Min(1d,2*$baseYield)){throw $metal}
 }
} finally { . "$PSScriptRoot\Build.ps1" | Out-Null }
$n=0
foreach($bp in $blueprints){
 $type=$bp.Result.SubtypeId
 if(!$type){continue}
 if($bp.Result.TypeId -eq 'Ingot' -and $bp.Prerequisites.Item.TypeId -eq 'Ore' -and $bp.Prerequisites.Item.SubtypeId -eq $type -and $rates.ContainsKey($type)){
  if([decimal]$bp.Result.Amount -ne [decimal]$rates[$type]){throw $type}
  $n++
 }
}
if($n -ne 9){throw "Expected 9 SE1 yields, got $n"}
'Passed 9 SE1 base yields and 13 multiplier checks'

function Get-AssetValue($file){(Read-Definition "$assets\$file").'$Value'}
$unit='Disassembler'
 $catalog=Get-AssetValue "$unit-List.def"
 $converter=(Get-AssetValue "${unit}_ItemConverterDefinition.partialdef").Manipulator
 if($converter.RecipeDefinitions.ModifiedKeys[0].'$Value'[0] -ne $catalog.Guid){throw "Broken catalog $unit"}

  if($catalog.Recipes.Count -ne $graph.Count){throw 'Incomplete recovery list'}
  foreach($id in $graph.Keys){
   $flow=Get-AssetValue "Flow-Recover-$id.def"
   if($flow.Guid -notin $catalog.Recipes.Value -or $flow.Inputs[0].Value.Item -ne $id){throw $id}
   foreach($output in $flow.Outputs){
    if(!$bars.ContainsKey($output.Value.Item) -or $output.Value.Amount -le 0){throw $id}
   }
  }
$industrial=(Get-AssetValue 'Override-97670719-c53f-45f0-800a-b94f9c7ab986.partialdef').Manipulator.Recipes.Value
if(@(Get-ChildItem $assets -File|Where-Object Name -match '^(Flow-)?(Speed|Yield|Efficiency)[-_]').Count){throw 'Stale module assets'}
if($refineryLinks.Count -ne 13 -or $kindIds.Count -ne 1 -or $blockIds.Count -ne 1){throw 'Unexpected refinery routes or custom blocks'}
$plate=Get-AssetValue 'Flow-Recover-292eba9e-e5f8-4951-8038-e476a677b584.def'
if((Get-BarTotal $plate) -ne 13.72d){throw 'Steel recovery'}
$single=@{}
foreach($file in Get-ChildItem $assets -Filter '*.def'){
 $v=Get-AssetValue $file.Name
 if($v.Outputs.Count -ne 1){continue}
 $id=$v.Outputs[0].Value.Item
 if($single.ContainsKey($id)){throw "Alternative recipes $($single[$id]) and $($file.Name)"}
 $single[$id]=$file.Name
}
"Passed single-output recipe uniqueness for $($single.Count) items"
"Passed module removal and $($graph.Count) disassembly routes"
$unit='Disassembler'
foreach($suffix in '','_Server','_Client','_ServerComposition','_ClientComposition','_ProductionPowerableBlockDefinition'){
 $asset=Get-AssetValue "Disassembler$suffix.partialdef"
 if($asset.BaseDefinition -ne (Read-MachineBase $suffix).'$Value'.Guid){throw "Assembler reference missing $suffix"}
}
$panels=(Get-AssetValue 'Disassembler_Server.partialdef').Manipulator._entity.ObjectBuilders.Changed[0].Value.SurfaceStates
if($panels.Count -ne 2 -or @($panels | Where-Object {$_.Text -ne 'DISASSEMBLER'}).Count){throw 'LCD label'}
'Passed assembler references and both LCD labels'
$group=Get-AssetValue 'Disassembler-Group.def'
$kind=Get-AssetValue 'Disassembler-Kind.def'
$block=(Get-AssetValue 'Disassembler_ProductionPowerableBlockDefinition.partialdef').Manipulator
$server=(Get-AssetValue 'Disassembler_Server.partialdef').Manipulator
$components=(Read-Definition "$productionMenu\..\ComponentsSubcategoryDefinition.def").'$Value'
$vanillaGroups=Get-ChildItem $productionMenu -Filter '*BlockGroupDefinition.def'|ForEach-Object {(Read-Definition $_.FullName).'$Value'.Guid}
if($group.Name -ne 'Disassembler' -or $group.Guid -in $vanillaGroups -or $components.Guid -notin $group.Subcategories.Value){throw 'Missing independent Components tile'}
if($kind.BlockGroups.Count -ne 1 -or $kind.BlockGroups[0].Value -ne $group.Guid -or $block.BlockKind -ne $kind.Guid){throw 'Broken build menu chain'}
$icon=Get-AssetValue 'Disassembler_Icon.png.meta'
if($block.UIData.Icon -ne "{G}$($icon.AssetID)" -or !(Test-Path "$assets\Disassembler_Icon.png")){throw 'Missing block icon'}
$unlock=(Get-AssetValue 'Override-c7b8e669-e76b-4edb-aa18-8067d0340b96.partialdef').Manipulator
$rewardDelta=(Get-AssetValue "Override-$($reward.'$Value'.Guid).partialdef").Manipulator.Blocks
if($server.Guid -ne '55d54730-207e-3f7c-368c-2187392be25b' -or $server.Guid -notin $unlock.Blocks.Added -or $kind.Guid -notin $unlock.BlockKinds.Added -or $server.Guid -notin $rewardDelta.Added -or $rewardDelta.Removed.Count){throw 'Disassembler unlock or save compatibility'}
'Passed independent Disassembler group, icon, prefab ID and unlock links'

foreach($metal in $used.Keys){
 if((Get-AssetValue "Refined$metal.def").Flags -ne 'PresetNormal'){throw "Non-divisible bar $metal"}
}
$sub=Get-AssetValue 'Disassembler_ConditionalSubPartsDefinition.def'
$model=(Get-AssetValue 'Disassembler_BlockModelDefinition.partialdef').Manipulator
foreach($side in 'Server','Client'){
 $parts=(Get-AssetValue "Disassembler_${side}Composition.partialdef").Manipulator.Components.Changed.Value.Definition
 if($model.Guid -notin $parts){throw "Missing $side model"}
}
if($sub.Guid -notin $parts -or $sub.SubParts.($model.Dummies.Changed[0].Value.Type) -ne (Get-AssetValue 'PlacardPrefab.def').Guid){throw 'Placard routing'}
'Passed fractional bar flags and static nameplate links'
foreach($metal in $used.Keys){
 $asset=Get-AssetValue "Refined$metal.def"
 $icon=Get-AssetValue "Ingot${metal}_Icon.png.meta"
 if($asset.Icon -ne "{G}$($icon.AssetID)" -or $asset.Icon -eq $icons[$metal]){throw "$metal icon mismatch"}

}
'Passed refined bar icon checks'
# Check ore batches independently against the effective per-product bar recipes.
if($directRoutes.Count -ne 36){throw "Unexpected route count: $($directRoutes.Count)"}
foreach($id in $directRoutes.Keys){
 $base=(Read-Definition $directSources[$id].Path).'$Value'
 $alt=Get-AssetValue "DirectOre-$id.def"
 if($alt.DescriptionOverride -ne 'Ore · Slower crafting'){throw "Unexpected ore tooltip for $id"}
 $barRoute=(Get-AssetValue "Override-$id.partialdef").Manipulator
 $product=$base.Outputs[0].Value.Item
 foreach($route in 'Bar','Ore'){
  $entry=if($route -eq 'Ore'){$alt}else{$barRoute}
  $png="Route-$route-$product.png"
  $iconId=(Get-AssetValue "$png.meta").AssetID
  if(!(Test-Path "$assets\$png") -or $entry.IconOverride -ne "{G}$iconId" -or $iconId -ne (Get-StableId "recipe-icon/$product/$route")){throw "Wrong $route badge for $id"}
  if($entry.DescriptionOverride -notlike "$route*" -or $entry.DescriptionOverride.Length -gt 32){throw "Wrong $route description for $id"}
 }
 if($alt.Outputs.Count -ne 2 -or $alt.TimeToConvert -le 2*$base.TimeToConvert){throw "Batch duration or size $id"}
 foreach($o in $alt.Outputs.Value){
  if($o.Item -ne $base.Outputs[0].Value.Item -or $o.Amount -ne $base.Outputs[0].Value.Amount){throw "Output $id"}
 }
 $normal=(Get-AssetValue "Override-$id.partialdef").Manipulator.Inputs
 if($normal.Count -ne $alt.Inputs.Count){throw "Ingredient count $id"}
 foreach($i in $base.Inputs.Value){
  $actual=@($alt.Inputs.Value|Where-Object Item -eq $i.Item)
  if($actual.Count -ne 1 -or $actual[0].Amount -ne 2*$i.Amount){throw "Ore cost $id"}
  if(!$ores.ContainsKey($i.Item)){continue}
  $metal=$ores[$i.Item]
  $bar=$normal.Value|Where-Object Item -eq (Get-StableId "bar/$metal")
  $full=(Get-BarTotal (Get-AssetValue "Industrial-$metal.def"))
  $price=[math]::Round([decimal]$bar.Amount,6)
  if(!$bar -or $price -le 0 -or [math]::Abs($price/$full-[decimal]$i.Amount*.70d) -gt .000001d){throw "Refinery ore cost $id $metal"}
  if($metal -in $starterOres){
   $yield=[math]::Round([decimal](Get-AssetValue "Refine-$metal.def").Outputs[0].Value.Amount,6)
   # SE2 stores each output to six decimal places.
   if([math]::Abs($price/($yield*[decimal]$i.Amount)-.85d) -gt .0001d){throw "Smelter ore cost $id $metal"}
  }
 }
}
'Passed 0%, 15% and 30% material savings for all eligible inputs'
foreach($catalogPath in $catalogPaths){
 $catalog=(Read-Definition "$ContentRoot\$catalogPath").'$Value'
 $field=if($catalogPath.StartsWith('Blocks')){'Recipes'}else{'RecipeDefinitions'}
 $menu=(Get-AssetValue "Override-$($catalog.Guid).partialdef").Manipulator.$field.Value
 foreach($id in $catalog.$field.Value){
  if($id -notin $menu -or ($directSources.ContainsKey($id) -and $directRoutes[$id] -notin $menu)){throw "Missing recipe in $catalogPath"}
 }
}
$pair=Get-AssetValue 'DirectOre-eaf91378-721f-49a7-b1d4-e0823c79e56b.def'
if($pair.Inputs[0].Value.Amount -ne 70 -or $pair.TimeToConvert -ne 78000000){throw 'Expected 70 ore and 7.8 seconds for two steel plates'}
'Passed 36 direct ore alternatives and seven production catalogs'

$starter=(Get-AssetValue "Override-$((Read-Definition "$sm\Smelter_ItemRecipesDefinition.def").'$Value'.Guid).partialdef").Manipulator.Recipes.Value
$pack=(Get-AssetValue "Override-$((Read-Definition "$ContentRoot\$($catalogPaths[2])").'$Value'.Guid).partialdef").Manipulator.RecipeDefinitions.Value
foreach($metal in $used.Keys){
 $low=Get-AssetValue "Refine-$metal.def"
 $high=Get-AssetValue "Industrial-$metal.def"
 $baseYield=[math]::Round([decimal]$rates[$metal],6)
 if($high.Inputs[0].Value.Amount -ne 1 -or (Get-BarTotal $high) -ne $baseYield){throw "Refinery yield $metal"}
 if($low.Guid -in $starter -and ($low.Inputs[0].Value.Amount -ne 1 -or [math]::Round([decimal]$low.Outputs[0].Value.Amount,6) -ne [math]::Round($baseYield*14d/17d,6))){throw "Smelter yield $metal"}
 if(($low.Guid -in $starter) -ne ($metal -in $starterOres) -or $low.Guid -in $pack -or $high.Guid -in $pack -or $high.Guid -in $starter -or $high.Guid -notin $industrial -or $low.TimeToConvert -ne 2*$high.TimeToConvert){throw "Tier or speed $metal"}
}
$construction=(Read-Definition "$ContentRoot\Blocks\Refinery\Recipe\Refinery_RecipeDefinition.def").'$Value'
foreach($part in @($construction.CriticalItems)+@($construction.OptionalItems)){
 $totals=@{}
 Add-BarCost $part.Value.Item $part.Value.Amount @()
 foreach($id in $totals.Keys){if($bars[$id] -notin $starterOres){throw "Refinery needs $($bars[$id])"}}
}
'Passed starter materials for refinery construction, backpack, ore tiers and 2x refinery speed'
$recycleIds=@{}
foreach($id in $graph.Keys){
 $flow=Get-AssetValue "Flow-Recover-$id.def"
 $name=$graph[$id].Label
 if(!$componentIcons[$id] -or $flow.IconOverride -ne $componentIcons[$id] -or $flow.DisplayNameOverride -notlike '♻ Disassemble *'){throw "Wrong input icon or title $name"}
 $recycleIds[$id]=$name
 $lines=$flow.DescriptionOverride -split "\n"
 $groups=@($flow.Outputs.Value|Group-Object Item)
 if($lines.Count -ne 2+$groups.Count -or $lines[0] -ne 'Recovered bars (80%)' -or $flow.DescriptionOverride -match 'Requires' -or $lines[-1] -ne 'Time 1 s' -or $flow.TimeToConvert -ne 10000000){throw "Tooltip mismatch $name"}
 foreach($group in $groups){
  $amount=($group.Group|Measure-Object Amount -Sum).Sum.ToString('0.######',[Globalization.CultureInfo]::InvariantCulture)
  if("$amount kg $($bars[$group.Name])" -notin $lines){throw "Wrong $name return"}
 }
}
"Passed $($recycleIds.Count) vanilla input icons and return summaries"
