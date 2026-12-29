# Keep the normal recipe as the only single-output entry for each product.
# Two whole output rows avoid fractional components and ambiguous breakdowns.
$directRoutes=@{}
$catalogPaths=@(
 'Blocks\Smelter\250\Smelter_ItemRecipesDefinition.def'
 'Blocks\Refinery\Refinery\750\Refinery750_ItemRecipesDefinition.def'
 'CharacterTools\HandWelders\Shared\HandWelder_BackpackItemConverterDefinition.def'
 'Blocks\Gearforge\250\AmmoItemRecipes.def'
 'Blocks\Gearforge\250\ConsumableItemRecipes.def'
 'Blocks\Gearforge\250\ToolItemRecipes.def'
 'Blocks\Gearforge\250\WeaponItemRecipes.def'
)
function Write-OreBatch($baseId){
 $source=$directSources[$baseId]
 $recipe=Read-Definition $source.Path
 $v=$recipe.'$Value'
 if($v.Outputs.Count -ne 1){throw "Unexpected outputs for $baseId"}
 $v.Guid=Get-StableId "ore-batch/$baseId"
 $label=[IO.Path]::GetFileNameWithoutExtension($source.Path).Trim() -replace '_ItemRecipeDefinition$|ItemRecipeDefinition$|^ItemRecipe|Smelter|Crafter|Refinery',''
 $label=($label -creplace '(?<=[a-z])(?=[A-Z])',' ') -replace 'Mk1','Mk 1'
 $oreTotal=0d
 $inputs=@()
 foreach($entry in $v.Inputs){
  $id=$entry.Value.Item
  $amount=2d*[math]::Round([decimal]$entry.Value.Amount,6)
  if($ores.ContainsKey($id)){$oreTotal+=$amount}
  $inputs+=New-FlowItem "direct/$baseId/in" $id $amount
 }
 if($oreTotal -le 0){throw "No ore input for $baseId"}
 $v.Inputs=$inputs
 $out=$v.Outputs[0].Value
 $v.Outputs=@(foreach($i in 1,2){New-FlowItem "direct/$baseId/out/$i" $out.Item $out.Amount})
 $v.DisplayNameOverride="$label (Ore x$([int]$out.Amount*2))"
 $v.DescriptionOverride='Ore · Slower crafting'
 $v.IconOverride=Write-RouteIcon $out.Item Ore
 $normal=Read-Definition $source.Path
 Write-Override $normal @{Inputs=$source.Inputs;IconOverride=Write-RouteIcon $out.Item Bar;DescriptionOverride='Bars · Less ore, faster.'}
 # Charge standard refining time plus twice the normal crafting time for each item.
 $v.TimeToConvert=[long][math]::Ceiling($oreTotal*$smeltTicks+4d*$v.TimeToConvert)
 Save-Definition "$assets\DirectOre-$baseId.def" $recipe
 $directRoutes[$baseId]=$v.Guid
}
foreach($path in $catalogPaths){
 $def=Read-Definition "$ContentRoot\$path"
 $key=if($path.StartsWith('Blocks')){'Recipes'}else{'RecipeDefinitions'}
 $list=$def.'$Value'.$key
 if(!$list){throw $path}
 $added=@()
 if($path -like 'Blocks\Refinery*'){$added+=$refineryLinks}
 elseif($path -like 'Blocks\Smelter*'){$added+=$links}
 foreach($entry in $list){
  $baseId=$entry.Value
  if(!$directSources.ContainsKey($baseId)){continue}
  if(!$directRoutes.ContainsKey($baseId)){Write-OreBatch $baseId}
  $added+=[ordered]@{Key=Get-StableId "direct-link/$($def.'$Value'.Guid)/$baseId";Value=$directRoutes[$baseId]}
 }
 Write-Override $def @{$key=@($list)+$added}
}
$gear=Read-Definition "$ContentRoot\Blocks\Gearforge\250\Gearforge250_InventoryInDefinition.def"
$extra=@(@($bars.Keys)+@($used.Values)|Where-Object {$_ -notin $gear.'$Value'.WhitelistedItems.Added})
Write-Override $gear @{WhitelistedItems=New-SetDelta $extra}

