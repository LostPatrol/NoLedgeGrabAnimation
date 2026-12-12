<!-- Player guide for the client-side ledge animation Pak. -->
# No Ledge Grab Animation / 取消攀爬动画

![Original first-person ledge grab in Deep Rock Galactic with a red prohibition sign](docs/cover.png)

Keep your weapon or tool in view when you climb a ledge in **Deep Rock Galactic**. The game still decides which ledges you can reach and how high you climb. Teammates see the usual third-person animation.

攀爬时保持手中的武器或工具可见，取消第一人称伸手扒墙和随后的重新装备动作。攀爬判定、高度和队友看到的第三人称动画保持原版。

## Install / 安装

1. Download [NoLedgeGrabAnimation-1.0.0.zip](https://github.com/LostPatrol/NoLedgeGrabAnimation/releases/download/v1.0.0/NoLedgeGrabAnimation-1.0.0.zip) and extract it.
2. Add `NoLedgeGrabAnimation_P.pak` to MINT or MintCat, apply your profile and restart the game.

Only the player who wants the change needs the Pak. No UE4SS, scripts or host installation required. Another mod that replaces `UAS_LedgeClimb` can override this change.

下载并解压上面的 ZIP，将 `NoLedgeGrabAnimation_P.pak` 添加至 MINT 或 MintCat，应用后重启游戏。房主和客机均可独立安装，无需 UE4SS。若同时启用修改 `UAS_LedgeClimb` 的其他 Mod，只有优先加载的配置会生效。

## Build

Use PowerShell 7.4+, UnrealPak from Unreal Engine 4.27.2 and a local Windows Steam installation of Deep Rock Galactic. The script downloads UAssetAPI 1.1.0 on first use.

```powershell
pwsh -File ./scripts/Build-Pak.ps1
```

Use `-StockPak`, `-UnrealPak` or `-UAssetApiDll` for custom paths. The script clears the two first-person montage references in the local ledge settings and writes the Pak and ZIP to `dist/`.

The [MIT license](LICENSE) covers the build script. Deep Rock Galactic and its game content belong to their respective owners.
