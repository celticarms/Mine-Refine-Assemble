# A static child follows the intact housing independently of the working lights.
function Write-HousingLabel {
 $folder="$ContentRoot\Blocks\Assembler\Assembler\500\Subparts"
 $lods=@('Placards.fbx')
 foreach($lod in $lods){
  # Keep FBX binary record offsets intact while making Blender's source paths relative.
  $encoding=[Text.Encoding]::Latin1
  $data=$encoding.GetString([IO.File]::ReadAllBytes("$PSScriptRoot\$lod"))
  $data=[regex]::Replace($data,'[A-Za-z]:\\Users\\[^\x00-\x1f]*?\\(?=Sign\.png|Disassembler-Placards\.blend)',{
   param($m)
   $padding='.\' * [math]::Floor($m.Length / 2)
   if($m.Length % 2){$padding+='\'}
   return $padding
  })
  [IO.File]::WriteAllBytes("$assets\$lod",$encoding.GetBytes($data))
 }
 $meta=Read-Definition "$dir\Assets.meta"
 $meta.'$Value'.InternalItems=@()
 foreach($file in ($lods+@('Placards.model','Sign.png','Sign_cm.comptex'))){
  if(!(Test-Path "$assets\$file.meta")){
   $meta.'$Value'.AssetID=Get-StableId $file
   Save-Definition "$assets\$file.meta" $meta
  }
 }
 . "$PSScriptRoot\PlateArt.ps1"
 Write-PlateArt "$assets\Sign.png"
 $source='{G}'+(Get-StableId 'Sign.png')
 $ct='VRage:Keen.VRage.ContentPipeline.Textures.Composite.CompositeTexture'
 Save-Definition "$assets\Sign_cm.comptex" ([ordered]@{
  '$Bundles'=@{'System.Runtime'='1.0.0.0';VRage='4.0.0.947'}
  '$Type'=$ct+'Model'
  '$Value'=[ordered]@{PresetReference='{G}b8c12ad6-a10b-4fdb-bbc0-8f2d655380f0';Rotation='None';Flip='None'
   PresetModel=@{TextureSourceModels=@(foreach($src in @($source,$source,$source,$null,$null)){
    [ordered]@{'$Type'=$ct+'PresetModel+SourceTexture';Texture=$src}
   })}}
 })
 $sign=Read-Definition "$ContentRoot\BlockMaterials\PlasticWhite.def"
 $sign.'$Value'.Guid=Get-StableId 'plate/sign'
 $sign.'$Value'.ColorMetalTexture='{G}'+(Get-StableId 'Sign_cm.comptex')
 Save-Definition "$assets\Sign.def" $sign
 $materials=[ordered]@{Sign=$sign.'$Value'.Guid}
 $zero=@{X=0;Y=0;Z=0}
 Save-Definition "$assets\Placards.model" ([ordered]@{
  '$Bundles'=@{'System.Runtime'='1.0.0.0';VRage='4.0.0.3009'}
  '$Type'='VRage:Keen.VRage.ContentPipeline.Models.ModelAssetData'
  '$Value'=[ordered]@{
   MaterialAssignments=@(foreach($mat in $materials.Keys){[ordered]@{MaterialName=$mat;MaterialReference=$materials[$mat]}})
   MaterialStateOverrides=@()
   GeometryAssets=@(foreach($lod in $lods){[ordered]@{AssetReference='{G}'+(Get-StableId $lod);UsedMaterials=@($materials.Keys);Transformations=@{Translation=$zero;Rotation=$zero;Scale=1}}})
   SnapToGrid=$false;SuggestedModelSize=$null;CollisionShapesAsset=@{AssetReference=$null;GroupsByFracture=@()}
  }
 })
 $dummy=Read-MachineBase '_S1DummyTypeDefinition'
 $dummy.'$Value'.Guid=Get-StableId 'plate/dummy'
 Save-Definition "$assets\PlacardDummy.def" $dummy
 $model=Read-Definition "$folder\S1_SideDevice_ModelComponentDefinition.def"
 $model.'$Value'.Guid=Get-StableId 'plate/model'
 $model.'$Value'.Model='{G}'+(Get-StableId 'Placards.model')
 Save-Definition "$assets\PlacardModel.def" $model
 $composition=Read-Definition "$folder\Assembler500_S1SideDeviceSubpart_Composite.def"
 $c=$composition.'$Value'
 $c.Guid=Get-StableId 'plate/composite'
 $anim=($c.TagSlots|Where-Object {$_.'$Key' -eq 'RigidAnimationComponent'}).'$Value'
 $c.TagSlots=@($c.TagSlots|Where-Object {$_.'$Value' -ne $anim})
 $c.Components=@($c.Components|Where-Object Key -ne $anim)
 ($c.Components|Where-Object {$_.Value.Type -like '*.ModelComponent'}).Value.Definition=$model.'$Value'.Guid
 Save-Definition "$assets\PlacardComposite.def" $composition
 $prefab=Read-Definition "$folder\Assembler500_S1SideDeviceSubpart.def"
 $prefab.'$Value'.Guid=Get-StableId 'plate/prefab'
 $entity=$prefab.'$Value'._entity
 $entity.Definition=$c.Guid
 $entity.ObjectBuilders=@($entity.ObjectBuilders|Where-Object Key -ne $anim)
 Save-Definition "$assets\PlacardPrefab.def" $prefab
 $sub=Read-MachineBase '_ConditionalSubPartsDefinition'
 $sub.'$Value'.Guid=Get-StableId "$unit/block/_ConditionalSubPartsDefinition"
 $sub.'$Value'.MeshPartsToHideWhenActive+=[ordered]@{Key=Get-StableId 'plate/hide';Value='AtlasFont_BarlowCondensed'}
 $sub.'$Value'.SubParts|Add-Member -NotePropertyName $dummy.'$Value'.Guid -NotePropertyValue $prefab.'$Value'.Guid
 Save-Definition "$assets\Disassembler_ConditionalSubPartsDefinition.def" $sub
 $dummies=(Read-MachineBase '_BlockModelDefinition').'$Value'.Dummies
 $entry=($dummies.Changed|Where-Object {$_.Value.Name -eq 'SideDeviceSubpart'}).Value
 $entry.Name='DisassemblerPlacards'
 $entry.HighlightSection.Id=$entry.Name
 $entry.Transform.Transform.Position.Z=0.125
 $entry.Type=$dummy.'$Value'.Guid
 $index=$dummies.Keys.Count
 $dummies.Keys+=Get-StableId 'plate/slot'
 $dummies.Changed=@([ordered]@{Kind='Insert';Index=$index;Value=$entry})
 $dummies.Removed=@()
 Write-Derived '_BlockModelDefinition' @{Dummies=$dummies}
}


