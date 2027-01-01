# Places behind the skins

`draw.gd` draws the pictures that skins stand in: one place per skin set (`set` in `data/voyager_skins.json`), the ship's dock for skins without a set, and sunset and night versions of the outdoor places. `visuals/skin_stage.gd` shows the picture and puts the live Voyager in front of it.

It needs a display and a Vulkan driver. In the cloud, install `xvfb` and `mesa-vulkan-drivers` first, because other software renderers overexpose the pictures.

    godot --path . --rendering-method forward_plus res://tools/skin_places/draw.tscn -- plates
    godot --path . --rendering-method forward_plus res://tools/skin_places/draw.tscn -- cards

| Argument | Draws |
| --- | --- |
| `plates` | every place, and `data/skin_places.json` with its light |
| `plates=midway,myths` | only these places |
| `cards` | the small picture of every skin and default look |
| `cards=rivet_lucha,rivet` | only these |
| `part=1/4` | a quarter of the cards, to run four side by side |

**A new skin** in a set needs only its card. **A new set** needs a line in `PLACES`, a `_p_` function that builds it, its plate and its skins' cards. `tests/skin_places_smoke` fails until they are there.
