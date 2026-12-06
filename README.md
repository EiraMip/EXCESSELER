<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5cb67913ab00789759b73eb2314e5863e16eef1cb46fb9eaff09c5ade8bfd49c -->

# EXCESSELER

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:bb60d5eb7a6c74974fe6924f8e667205a06566ade81270061ba18511fca638d5 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:4e9007157028ae26d53b983e5ba4811b3674611513144f27271be7a81c838c2a -->

## Godot pre-beta

The playable EXCESSELER **pre-beta** is a first-person exploration and parkour prototype. Open `godot/project.godot` in Godot 4.7.2 and press **F5** to start. See the [Godot guide](godot/README.md) for controls, mechanics, and smoke tests.

The Godot project is the current version. The Unreal section below documents the earlier, unverified prototype.

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

## Unreal Stage 001

<!-- /coderabbit-ai-generated:v1 -->

An initial Unreal Engine 5.4 C++ movement prototype. The repository began empty. The project files and code are present, but **the project has not yet been compiled, opened, or play-tested**: Unreal Engine was unavailable in the development environment.

## Open and run

1. Install Unreal Engine 5.4 and a C++ toolchain supported by that engine on your PC. On Windows, install Visual Studio with the C++ game development workload.
2. Open `EXCESSELER.uproject` and allow Unreal to build the project modules if prompted. If necessary, generate project files and build the `EXCESSELEREditor` target first.
3. Start Play in the editor using the default player start. Click the viewport to capture the mouse if needed.

The project uses the engine's empty `/Engine/Maps/Entry` map. The test arena, lights, and player start are spawned at play time by `PrototypeGameMode`; they will not appear in the editor viewport before Play. In the Play options, use the default player start instead of spawning at the current camera location.

## Controls

| Input | Action |
| --- | --- |
| W / A / S / D | Move |
| Mouse | Look |
| Left Shift, hold | Run |
| Space | Jump |
| E | Push a nearby physics block under the crosshair |

The block is near the starting position, ahead and to the right. Look down at it and press E when close enough. Walls, the floor, platforms, and obstacles use collision; the character movement component supplies gravity and jumping.

## Structure and decisions

- `PrototypeCharacter`: first-person camera, mapped input, walking/running speeds, jumping, and a short visibility trace that pushes physics objects. Movement and interaction values are editable defaults for future Blueprint subclasses.
- `PrototypeGameMode`: assigns the character and crosshair HUD and spawns the test setup before player spawn.
- `PrototypeArena`: engine cube meshes form a 40 m square floor, perimeter walls, different-height platforms, obstacles, and one physics block. No custom art assets are required.
- `PrototypeHUD`: a simple crosshair for aiming at the block.
- `Config/DefaultInput.ini`: native input mappings, selected explicitly rather than requiring input assets. This is a small prototype choice; a later input migration must preserve the controls.

The arena and interaction are deliberately temporary and do not define the future world, interaction framework, or gameplay cycle. The global prototype game mode generates an arena on any map that uses it; replace or override it before adding production levels. The built-in entry map and engine cube are dependencies and should be checked when upgrading Unreal or packaging.

## Validation to perform in Unreal

After opening and building the project:

1. Play from the default player start; confirm the arena and crosshair appear.
2. Test WASD and mouse look. Hold and release Shift to compare run and walk speeds.
3. Jump onto the platforms, walk off an edge, and confirm gravity and landing.
4. Walk into walls and obstacles to confirm collision.
5. Aim at the block from nearby and press E; confirm it moves. Aim beyond reach or at a wall to confirm the block is unaffected.
6. Stop and restart Play to check that the arena resets.

## Limitations and next step

Compilation, opening, runtime movement, interaction, lighting, and packaging are **unverified** until the project is run with Unreal Engine 5.4. The grey-box arena and lighting are placeholders; they do not represent the final charcoal-and-chalk art direction. Movement values need hands-on tuning.

Next, build and play-test Stage 001 in Unreal, fix any issues found, and tune movement until stable. Only then begin Stage 002's expanded traversal.
