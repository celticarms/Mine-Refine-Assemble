# Reuse the game's input item assets by reference, only in recovery recipes.
$componentIcons=@{}
foreach($f in Get-ChildItem "$ContentRoot\Components" -Recurse -Filter '*.def'){
 $item=Read-Definition $f.FullName
 if($item.'$Type' -like '*.Items.ItemDefinitionObjectBuilder'){
  $componentIcons[$item.'$Value'.Guid]=$item.'$Value'.Icon
 }
}
function Set-RecoveryDetails($recipe,$name){
 $title=$name.Replace('ConstructionComp','ConstructionComponent') -creplace '(?<=[a-z])(?=[A-Z])',' '
 $recipe.DisplayNameOverride="♻ Disassemble $title"
 $recipe.IconOverride=$componentIcons[$recipe.Inputs[0].Value.Item]
 if(!$recipe.IconOverride){throw "Missing vanilla icon for $name"}
 $returns=foreach($group in $recipe.Outputs.Value | Group-Object Item | Sort-Object {$bars[$_.Name]}){
  $total=0d
  foreach($part in $group.Group){$total+=[decimal]$part.Amount}
  $qty=$total.ToString('0.######',[Globalization.CultureInfo]::InvariantCulture)
  "$qty kg $($bars[$group.Name])"
 }
 $seconds=([decimal]$recipe.TimeToConvert/10000000d).ToString('0.##',[Globalization.CultureInfo]::InvariantCulture)
 $recipe.DescriptionOverride="Recovered bars (80%)`n$($returns -join "`n")`nTime $seconds s"
}
