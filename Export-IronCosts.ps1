$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$mod="$root\MineRefineAssemble\Content"
function Read-Value($p){(Get-Content -LiteralPath $p -Raw|ConvertFrom-Json).'$Value'}
$vanilla='C:\Program Files (x86)\Steam\steamapps\common\SpaceEngineers2\GameData\Vanilla\Content'
$ore='cb651320-76fb-413d-bdde-c46f35b7180d'
$bar=(Read-Value "$mod\RefinedIron.def").Guid
$smelt=[math]::Round([decimal](Read-Value "$mod\Refine-Iron.def").Outputs[0].Value.Amount,6)
$refine=[math]::Round([decimal]((Read-Value "$mod\Industrial-Iron.def").Outputs.Value|Measure-Object Amount -Sum).Sum,6)
$recipes=@{}
foreach($file in Get-ChildItem "$vanilla\Components","$vanilla\Items","$vanilla\CharacterTools" -Recurse -Filter '*Recipe*.def'){
 $v=Read-Value $file.FullName
 if($v.Outputs.Count -ne 1){continue}
 $alt="$mod\DirectOre-$($v.Guid).def"
 $ov="$mod\Override-$($v.Guid).def"
 $label=$file.Directory.Name
 if($label -in 'Item','Items'){$label=$file.BaseName.Trim() -creplace 'I?temRecipeDefinition$',''}
 $label=$label -creplace '(?<=[a-z])(?=[A-Z])',' ' -replace 'Mk(\d)','Mk $1'
 $inputs=$v.Inputs
 if(Test-Path $ov){$inputs=(Read-Value $ov).Inputs}
 if(Test-Path $alt){$label=(Read-Value $alt).DisplayNameOverride -replace ' \(Ore x\d+\)$',''}
 $recipes[$v.Outputs[0].Value.Item]=@{Name=$label;Bars=$inputs;Ore=$v.Inputs;Qty=$v.Outputs[0].Value.Amount;Available=(!(Test-Path $ov) -or (Test-Path $alt));Id=$v.Guid}
}
function Get-Iron($key,$route,$trail){
 if($key -eq $ore -or $key -eq $bar){return 1d}
 if(!$recipes.ContainsKey($key)){return 0d}
 if($key -in $trail){throw $key}
 $row=$recipes[$key]
 $sum=0d
 foreach($i in $row[$route].Value){$sum+=[decimal]$i.Amount*(Get-Iron $i.Item $route ($trail+@($key)))}
 if($sum -gt 0 -and !$row.Available){$script:unused=$true}
 return $sum/$row.Qty
}
$rows=foreach($k in $recipes.Keys){
 $script:unused=$false
 $r=$recipes[$k]
 $bars=Get-Iron $k Bars @()
 if(!$bars){continue}
 $raw=Get-Iron $k Ore @()
 $recycle="$mod\Flow-Recover-$k.def"
 $ret=if(Test-Path $recycle){((Read-Value $recycle).Outputs.Value|Where-Object Item -eq $bar|Measure-Object Amount -Sum).Sum}
 if($ret -and [math]::Abs($ret-0.8*$bars) -gt .000001){throw $r.Name}
 [pscustomobject]@{Item=$r.Name;DirectOreKg=[math]::Round($raw,6);IronBarsKg=[math]::Round($bars,6);SmelterOreKg=[math]::Round($bars/$smelt,2);RefineryOreKg=[math]::Round($bars/$refine,2);RecycledIronKg=$ret;Note=if($script:unused){'Includes unlisted Power Cell recipe'}else{'Per item, iron only, includes subcomponents'}}
}
$rows|Sort-Object Item|Export-Csv "$root\Iron-costs.csv"
