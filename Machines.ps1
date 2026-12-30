# Build physical production blocks using inherited vanilla geometry and mounting.
. "$PSScriptRoot\Housing.ps1"
. "$PSScriptRoot\RecoveryIcons.ps1"
$sm="$ContentRoot\Blocks\Smelter\250"
$rf="$ContentRoot\Blocks\Refinery\Refinery\750"
$productionMenu="$ContentRoot\UI\Screens\GScreen\Production\Components"
$blockIds=@()
$kindIds=@()
$bars=@{}
foreach($metal in $used.Keys){$bars[(Get-StableId "bar/$metal")]=$metal}
function New-SetDelta($values,$remove=@()){
 [ordered]@{'$DeltaEncoded'=$true;Removed=@($remove);Added=@($values)}
}
function Read-MachineBase($suffix){
  $suffix=switch($suffix){
   '_ItemConverterDefinition' {'_Client_ItemConverterDefinition'}
   '_InventoryInDefinition' {'_Client_InventoryInDefinition'}
   '_InventoryOutDefinition' {'_Client_InventoryOutDefinitionOut'}
   default {$suffix}
  }
  return Read-Definition "$ContentRoot\Blocks\Assembler\Assembler\500\Assembler500$suffix.def"

}
function Write-Derived($suffix,$fields){
 $base=Read-MachineBase $suffix
 $fields.Guid=Get-StableId "$unit/block/$suffix"
 Save-Definition "$assets\$unit$suffix.partialdef" ([ordered]@{
  '$Bundles'=$base.'$Bundles'
  '$Type'='VRage:Keen.VRage.ContentPipeline.Definitions.PartialDefinitionDiff'
  '$Value'=[ordered]@{BaseDefinition=$base.'$Value'.Guid;PartialDefinitionKind='Copy';Manipulator=$fields
    DefinitionType=$base.'$Type' -replace 'ObjectBuilder$','';PriorityOverride=$false}
 })
}
function New-FlowItem($key,$id,$amount){
 [ordered]@{Key=Get-StableId "$key/$id";Value=@{Item=$id;Amount=$amount}}
}
function Write-Flow($key,$label,$from,$to,$ticks){
 $recipe=Read-Definition "$assets\Refine-Iron.def"
 $v=$recipe.'$Value'
 $v.Guid=Get-StableId "flow/$key"
 $v.DisplayNameOverride=$label
 $v.TimeToConvert=$ticks
 $v.Inputs=@(foreach($id in ($from.Keys|Sort-Object)){New-FlowItem "$key/in" $id $from[$id]})
 $v.Outputs=@(foreach($id in ($to.Keys|Sort-Object)){New-FlowItem "$key/out" $id $to[$id]})
 if($key -like 'Recover-*'){
  Split-BarOutput $v
  Set-RecoveryDetails $v $graph[$v.Inputs[0].Value.Item].Label
 }
 Save-Definition "$assets\Flow-$key.def" $recipe
 [ordered]@{Key=Get-StableId "entry/$key";Value=$v.Guid}
}
function Write-RecyclingBlockIcon {
 $file='Disassembler_Icon.png'
 $id=Get-StableId 'Disassembler/menu-icon'
 $src=[Drawing.Bitmap]::new("$SdkAssets\Blocks\Assembler\Assembler\500\Assembler_500.png")
 $image=[Drawing.Bitmap]::new(256,256)
 $g=[Drawing.Graphics]::FromImage($image)
 $font=[Drawing.FontFamily]::new('Segoe UI Symbol')
 $symbol=[Drawing.Drawing2D.GraphicsPath]::new()
 $matrix=[Drawing.Drawing2D.Matrix]::new()
 $back=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255,6,29,34))
 $ink=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255,108,247,163))
 try{
  $g.InterpolationMode='HighQualityBicubic'
  $g.SmoothingMode='AntiAlias'
  $g.DrawImage($src,0,0,256,256)
  $symbol.AddString([string][char]0x267B,$font,0,100,[Drawing.PointF]::Empty,[Drawing.StringFormat]::GenericTypographic)
  $b=$symbol.GetBounds()
  $matrix.Translate(17,17)
  $matrix.Scale(72/$b.Width,68/$b.Height)
  $matrix.Translate(-$b.Left,-$b.Top)
  $symbol.Transform($matrix)
  $g.FillEllipse($back,4,4,98,98)
  $g.FillPath($ink,$symbol)
  $image.Save("$assets\$file",[Drawing.Imaging.ImageFormat]::Png)
 }finally{foreach($obj in $ink,$back,$matrix,$symbol,$font,$g,$image,$src){$obj.Dispose()}}
 if(!(Test-Path "$assets\$file.meta")){
  $meta=Read-Definition "$dir\Assets.meta"
  $meta.'$Value'.InternalItems=@()
  $meta.'$Value'.AssetID=$id
  Save-Definition "$assets\$file.meta" $meta
 }
 return "{G}$id"
}
function Write-Machine($unit,$label,$power,$entries,$allowedIn,$allowedOut,$typeIn,$typeOut){
 # Each production tile has its own group. The kind points back to the group.
 $group=Read-Definition "$productionMenu\AssemblerBlockGroupDefinition.def"
 $group.'$Value'.Guid=Get-StableId "$unit/group"
 $group.'$Value'.Name=$label
 Save-Definition "$assets\$unit-Group.def" $group
 $kind=Read-Definition "$productionMenu\Assembler\AssemblerBlockKindDefinition.def"
 $kind.'$Value'.BlockGroups=@(@{Key=Get-StableId "$unit/group-link";Value=$group.'$Value'.Guid})
 $kind.'$Value'.Guid=Get-StableId "$unit/kind"
 $kind.'$Value'.Name=$label
 $kind.'$Value'.Description='Recycle components into refined bars.'
 Save-Definition "$assets\$unit-Kind.def" $kind
 $list=Read-Definition "$sm\Smelter_ItemRecipesDefinition.def"
 $list.'$Value'.Guid=Get-StableId "$unit/list"
 $list.'$Value'.Recipes=@($entries)
 Save-Definition "$assets\$unit-List.def" $list
 $cat=(Read-MachineBase '_ItemConverterDefinition').'$Value'.RecipeDefinitions
 $cat.ModifiedKeys[0].'$Value'=@($list.'$Value'.Guid)
 Write-Derived '_ItemConverterDefinition' @{RecipeDefinitions=$cat;ConsumedResource=$power;MaxQueueSize=100}
 foreach($side in 'In','Out'){
  $old=(Read-MachineBase "_Inventory${side}Definition").'$Value'.WhitelistedItems.Added
  $ids=if($side -eq 'In'){$allowedIn}else{$allowedOut}
  $types=if($side -eq 'In'){$typeIn}else{$typeOut}
  Write-Derived "_Inventory${side}Definition" @{WhitelistedTypes=$types;WhitelistedItems=New-SetDelta @($ids|Where-Object {$_ -notin $old}) @($old|Where-Object {$_ -notin $ids})}
 }
 Write-Derived '_ProductionPowerableBlockDefinition' @{UIData=@{Name=$label;Icon=Write-RecyclingBlockIcon};BlockKind=$kind.'$Value'.Guid}
 Write-HousingLabel
 foreach($side in 'Client','Server'){
  $suffix="_${side}Composition"
  $delta=(Read-MachineBase $suffix).'$Value'.Components
  $delta.Removed=@()
  $partsToUpdate=@('_ProductionPowerableBlockDefinition','_InventoryInDefinition','_InventoryOutDefinition','_ItemConverterDefinition')
  $partsToUpdate+='_BlockModelDefinition'
  if($side -eq 'Client'){$partsToUpdate+='_ConditionalSubPartsDefinition'}
  $delta.Changed=@(foreach($change in $delta.Changed){
   foreach($part in $partsToUpdate){
    if($change.Value.Definition -eq (Read-MachineBase $part).'$Value'.Guid){
     $change.Kind='Update'
     $change.Value.Definition=Get-StableId "$unit/block/$part"
     $change
    }
   }
  })
  $expectedChanges=if($side -eq 'Server'){5}else{3}
  if($delta.Changed.Count -ne $expectedChanges){throw "Unexpected $side composition"}
  Write-Derived $suffix @{Components=$delta}
  $entity=@{Definition=Get-StableId "$unit/block/$suffix"}
  if($side -eq 'Server'){
   $builders=(Read-MachineBase '_Server').'$Value'._entity.ObjectBuilders
   $lcd=$builders.Changed | Where-Object {$_.Value.'$Type' -like '*.LcdMultiPanelObjectBuilder'}
   $lcd.Kind='Update'
   $font=(Read-Definition "$ContentRoot\System\Configurations\LcdCoreConfiguration.def").'$Value'.Fonts[0].Value
   $lcd.Value.SurfaceStates=@(foreach($panel in 'Main','Side'){
    @{DisplayName="$panel Display";Text='DISASSEMBLER';Content='TextAndImage'
      Font=$font;FontSize=78;HorizontalAlignment='Center';VerticalAlignment='Center'
      TextColor=@{PackedValue=4294967295};BackgroundColor=@{PackedValue=4279504655}
      Images=@();ImageIntervalSeconds=1;Padding=16;Orientation='Deg0'}
   })
   $builders.Changed=@($lcd)
   $entity.ObjectBuilders=$builders
  }
  Write-Derived "_$side" @{_entity=$entity}
 }
 Write-Derived '' @{ServerComposite=Get-StableId "$unit/block/_ServerComposition";ClientPrefab=Get-StableId "$unit/block/_Client"}
}
# Expand component trees back to their actual bar costs. Apply recovery once.
$graph=@{}
foreach($file in Get-ChildItem "$ContentRoot\Components" -Recurse -Filter '*Recipe*.def'){
 $v=(Read-Definition $file.FullName).'$Value'
 $override="$assets\Override-$($v.Guid).partialdef"
 if(Test-Path $override){$v.Inputs=(Read-Definition $override).'$Value'.Manipulator.Inputs}
 if($v.Outputs.Count -ne 1){throw $file.Name}
 $graph[$v.Outputs[0].Value.Item]=@{Recipe=$v;Label=$file.Directory.Name}
}
function Add-BarCost($id,[decimal]$count,$trail){
 if($bars.ContainsKey($id)){$totals[$id]+=$count;return}
 if($id -in $trail -or !$graph.ContainsKey($id)){throw "Invalid component chain at $id"}
 $v=$graph[$id].Recipe
 foreach($part in $v.Inputs){
  Add-BarCost $part.Value.Item ($count*[decimal]$part.Value.Amount/$v.Outputs[0].Value.Amount) ($trail+@($id))
 }
}
$reverse=foreach($id in ($graph.Keys|Sort-Object)){
 $totals=@{}
 Add-BarCost $id 1 @()
 foreach($bar in @($totals.Keys)){$totals[$bar]=[math]::Round(([decimal]$totals[$bar]*0.8d),8)}
 Write-Flow "Recover-$id" "Disassemble $($graph[$id].Label)" @{$id=1} $totals 10000000
}
Write-Machine Disassembler 'Disassembler' 1600 $reverse $graph.Keys $bars.Keys Component Component
$blockIds+=Get-StableId "Disassembler/block/_Server"
$kindIds+=Get-StableId "Disassembler/kind"
Write-Override (Read-Definition "$ContentRoot\System\Configurations\ProgressionInitialUnlockConfiguration.def") @{Blocks=New-SetDelta $blockIds;BlockKinds=New-SetDelta $kindIds}
$reward=Read-Definition "$ContentRoot\System\Colonization\Rewards\BlockGroupRewards\ProductionT1_BlockRewardGroupDefinition.def"
if((Read-MachineBase '_Server').'$Value'.Guid -notin $reward.'$Value'.Blocks.Added){throw 'Assembler reward changed'}
Write-Override $reward @{Blocks=New-SetDelta $blockIds}
foreach($prefix in "$sm\Smelter250","$rf\Refinery750"){
 $inDef=Read-Definition "${prefix}_InventoryInDefinition.def"
 $outDef=Read-Definition "${prefix}_InventoryOutDefinition.def"
 $add=@($bars.Keys)+@($used.Values)

 $add=@($add|Where-Object {$_ -notin $inDef.'$Value'.WhitelistedItems.Added})
 Write-Override $inDef @{WhitelistedTypes='Ore, Component';WhitelistedItems=New-SetDelta $add}
 Write-Override $outDef @{WhitelistedItems=New-SetDelta $bars.Keys}
}
