# Mine, Refine, Assemble

[Subscribe on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3866057017) to play this Space Engineers 2 mod.

Choose between crafting directly from ore and refining it into bars first. Look for the orange rock or silver ingot in the upper-left corner of a recipe. The 5 m Disassembler recovers 80% of the bar cost from 41 components.

| Route | Iron ore for two steel plates | Ore savings |
| --- | ---: | ---: |
| Direct crafting | 70 kg | 0% |
| Smelter | 59.5 kg | 15% |
| Refinery | 49 kg | 30% |

Both refined routes use 34.3 kg of iron bars. The smelter handles nine ores. The refinery adds silver, platinum, titanium and uranium and processes ore twice as fast. See [iron costs](Iron-costs.csv) for more examples.

## Find the Disassembler

Open **Build → Blocks → Production → Components** and select the 5 m Disassembler with the green recycling symbol. Connect it to power and open Production to choose a component. Hover over a recipe to see which bars it returns.

## Build from source

Use Windows, PowerShell 7, Space Engineers 2 and the Space Engineers 2 Mod SDK. The generator reads vanilla definitions and icon artwork from your installations. Generated game files and the published project's Steam identity are excluded from source control.

Run this from the repository root, adjusting both paths to your Steam libraries.

```powershell
./Build.ps1 -ContentRoot 'C:\Program Files (x86)\Steam\steamapps\common\SpaceEngineers2\GameData\Vanilla\Content' -SdkAssets 'E:\SteamLibrary\steamapps\common\Space Engineers 2 - Mod SDK\GameData\Vanilla\Assets'
```

Build the generated `MineRefineAssemble/MineRefineAssemble.vrgproj` with the SDK. To make it discoverable in VRAGE3 Mod HUB, place the generated project folder under the configured Mods directory. Use a separate test world for local builds. Enabling the Workshop version in the same session can cause a duplicate mount error.

## Development

- `Test-Balance.ps1` rebuilds the project and checks yields, production routes, badges and recovery calculations. It also reads the original Space Engineers blueprint data. Adjust the default installation paths in the scripts if necessary.
- `RenderIngots.py` and `Placards.py` generate artwork in Blender. The placard exporter uses [Keen VRAGE Tools](https://github.com/KeenSoftwareHouse/Blender-VRAGE-Tools). The rendered ingots and exported placard are included for normal builds.
- Back up saves before changing mods. Other mods editing the same production definitions may conflict. Multiplayer is unverified.
